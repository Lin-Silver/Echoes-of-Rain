class_name CombatFeel
extends Node
## Hit weight (R24): a short freeze when a blow lands or Lian is hurt
## (hitstop), and a light camera shake on heavy blows, parries, Boss strikes
## and phase changes. Hitstop is counted in physics frames, not wall time, so
## a fixed-step run (tests, the scripted bot) sees the same frames each time.
## Shake follows the player's setting; hitstop always plays (it moves nothing).

const STOP_LIGHT := 2    # physics frames
const STOP_HIT := 3
const STOP_HEAVY := 5
const STOP_HURT := 6
const HEAVY_DAMAGE := 20
## Game speed during a hitstop: near zero, never zero (nothing divides by it,
## but a zero step would also stop particles from ever resuming mid-burst).
const STOP_SCALE := 0.05
const FRAME := 1.0 / 60.0

var _stop_left := 0
var _shake_amp := 0.0
var _shake_len := 0.0
var _shake_t := 0.0
var _tick := 0
## Read by the World each physics frame and added to the camera offset.
var shake_offset := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # a pause mid-freeze still ends it


func _exit_tree() -> void:
	if _stop_left > 0:
		Engine.time_scale = 1.0


func stopping() -> bool:
	return _stop_left > 0


func hitstop(frames: int) -> void:
	if frames <= 0:
		return
	_stop_left = maxi(_stop_left, frames)
	Engine.time_scale = STOP_SCALE


func shake(amplitude: float, seconds: float) -> void:
	if not bool(Settings.get_value("screen_shake", true)):
		return
	# A stronger shake replaces a weaker one; a weaker one never cuts it short.
	if amplitude >= _shake_amp * (1.0 - _shake_t / maxf(_shake_len, 0.001)):
		_shake_amp = amplitude
		_shake_len = seconds
		_shake_t = 0.0


## An enemy took `amount` from Lian (0 = refused by armour: no reaction).
func enemy_hit(amount: int, killed: bool) -> void:
	if amount <= 0:
		return
	if killed or amount >= HEAVY_DAMAGE:
		hitstop(STOP_HEAVY)
		shake(3.0, 0.18)
	else:
		hitstop(STOP_HIT if amount >= 8 else STOP_LIGHT)


func player_hurt(amount: int, guarded: bool) -> void:
	hitstop(STOP_HIT if guarded else STOP_HURT)
	shake(2.0 if guarded else (5.0 if amount >= HEAVY_DAMAGE else 3.5), 0.22)


func parried() -> void:
	hitstop(STOP_HEAVY)
	shake(3.0, 0.15)


func _physics_process(_delta: float) -> void:
	_tick += 1
	if _stop_left > 0:
		_stop_left -= 1
		if _stop_left == 0:
			Engine.time_scale = 1.0
	if _shake_amp <= 0.0:
		shake_offset = Vector2.ZERO
		return
	_shake_t += FRAME
	if _shake_t >= _shake_len:
		_shake_amp = 0.0
		shake_offset = Vector2.ZERO
		return
	var k := _shake_amp * (1.0 - _shake_t / _shake_len)
	# Deterministic wobble (no RNG): two incommensurate sines per axis.
	shake_offset = Vector2(sin(_tick * 1.9) + 0.5 * sin(_tick * 3.7), cos(_tick * 2.3) + 0.5 * sin(_tick * 5.1)) * k / 1.5
