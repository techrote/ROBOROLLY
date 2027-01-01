extends RefCounted
## Fictional game tuning only. Native rigid bodies and tyre contact still
## determine the result; no authored path, live robot, or equipment interface.
const RADIUS := 0.58
const CHASSIS_MASS := 7.5
const WHEEL_MASS := 14.0
const DRIVE_RATE := 18.0
const REVERSE_RATE := 10.0
const MOTOR_LIMIT := 42.0
const BRAKE_LIMIT := 95.0
const BALANCE_LIMIT := 190.0
const TURN_LIMIT := 100.0
const HOP_CHARGE_SECONDS := 0.65
const HOP_VERTICAL := 3.2
const HOP_FORWARD := 1.5
const SHORT_HOP := 0.85
