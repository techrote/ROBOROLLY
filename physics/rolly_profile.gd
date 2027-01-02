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
const HOP_CONTACT_GRACE := 0.15
const HOP_VERTICAL := 3.2
const HOP_FORWARD := 1.5
const SHORT_HOP := 0.85

# Hold-to-slide is opt-in. Actual support and speed determine engagement.
const ROLL_GRIP := .92
const SLIDE_GRIP := .15
const GRIND_GRIP := .055
const SLIDE_ENTER_SPEED := 1.5
const SLIDE_EXIT_SPEED := .85
const GRIND_ALIGNMENT := .85

# Game-only airborne sideways trim: no lift or thrust along the flight.
const AIR_TRIM_ACCEL := 4.8
const AIR_TRIM_MIN_SPEED := .8

# Supported ordinary rolling only: blend toward a broader steering arc
# as momentum rises. Low-speed steering and opt-in slides remain distinct.
const ROLL_TURN_BLEND_START := 4.0
const ROLL_TURN_BLEND_FULL := 7.0
const ROLL_FAST_CURVE_LIMIT := 4.5
