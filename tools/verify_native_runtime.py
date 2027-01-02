"""Check the exact approved Windows native bundle before preparing a tiny runtime index.

No download, extraction, global installation, source modification or engine launch.
Arguments are the caller's existing local runtime directory and project directory.
The .godot extension list is ordinary generated Godot project metadata. A different
existing list remains untouched and is reported as a refusal.
"""
import argparse
import hashlib
import json
from pathlib import Path
PINS = {
    "engine/Godot_v4.8-stable_win64.exe": "8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c",
    "engine/Godot_v4.8-stable_win64_console.exe": "ed6b4ff9746751385a42427bc2000307002a220d3672a9aed9c0fea44669527e",
    "addons/godot-rapier3d/bin/editor/libgodot_rapier.windows.x86_64-pc-windows-msvc.dll": "054e2f9376e9f746cdf962ad0fa77ae9268573852470df68fa3d212322a3aee9",
    "addons/godot-rapier3d/bin/libgodot_rapier.windows.x86_64-pc-windows-msvc.dll": "ff4345e9da02f1b96af94322ebb69f6e158afafb3b41c0562c0d9a8d88553135",
    "addons/godot-rapier3d/godot-rapier3d.gdextension": "f3b4df61f4f43fe96f2c93ecbbface6c584f65993761446b92baf8243f6b7c58",
    "addons/godot-rapier3d/plugin.info.cfg": "8cd339e62c3acb0d307351b35dc65f0c065bd1ee7204cf42eab4ea244163a63f",
    "addons/godot-rapier3d/LICENSE": "b876a61b43cc648b56428d56a484784a88d4231809e4d7f4fd8dbdb6772400e8",
    "addons/godot-rapier3d/THIRDPARTY.txt": "63405a03af6a0a85dace7cc08001b34f28e8792dd2b7fb4de09137a6b58392df",
}
INDEX = "res://addons/godot-rapier3d/godot-rapier3d.gdextension\n"
def digest(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while data := f.read(1024 * 1024):
            h.update(data)
    return h.hexdigest()
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runtime", required=True, type=Path)
    ap.add_argument("--project", required=True, type=Path)
    ap.add_argument("--prepare-runtime-index", action="store_true")
    ns = ap.parse_args()
    runtime, project = ns.runtime.resolve(), ns.project.resolve()
    if not (project / "project.godot").is_file():
        ap.error("project.godot missing")
    observed = {}
    for name, expected in PINS.items():
        root = project if name.startswith("addons/") else runtime
        path = (root / name).resolve()
        if not path.is_relative_to(root) or not path.is_file():
            ap.error(f"missing or out-of-root pinned runtime file: {name}")
        actual = digest(path)
        if actual != expected:
            ap.error(f"runtime hash mismatch: {name}")
        observed[name] = actual
    if ns.prepare_runtime_index:
        directory = project / ".godot"
        index = directory / "extension_list.cfg"
        if not index.resolve().is_relative_to(project):
            ap.error("generated metadata outside project")
        if index.exists():
            if index.read_text(encoding="utf-8").strip() != INDEX.strip():
                ap.error("existing differing extension list; not overwritten")
        else:
            directory.mkdir(exist_ok=True)
            with index.open("x", encoding="utf-8", newline="\n") as f:
                f.write(INDEX)
    print(json.dumps({"verified": observed, "runtime_index_prepared": ns.prepare_runtime_index}, sort_keys=True))
if __name__ == "__main__":
    main()
