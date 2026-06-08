## CameraController — isometric orbit camera for the strategy map.
##
## Controls:
##   Arrow keys / WASD   — pan (moves the focus point, yaw-aware)
##   Mouse wheel         — zoom (orbit distance)
##   Right-mouse drag    — orbit (yaw + pitch around the focus point)
##   Middle-mouse drag   — pan (moves the focus point)
class_name CameraController
extends Camera3D

const MOVE_SPEED: float   = 12.0
const ZOOM_STEP: float    = 2.5
const MIN_DISTANCE: float = 4.0
const MAX_DISTANCE: float = 80.0
const ROTATE_SPEED: float = 0.35   # degrees per pixel
const MIN_PITCH: float    = -80.0
const MAX_PITCH: float    = -15.0

# Orbit state
var _focus: Vector3    = Vector3.ZERO
var _yaw: float        = 0.0     # degrees, rotation around Y
var _pitch: float      = -55.0  # degrees, tilt (negative = looking down)
var _distance: float   = 32.0   # distance from focus point

var _is_orbiting: bool = false
var _is_panning: bool  = false


func _ready() -> void:
	_update_transform()


func _process(delta: float) -> void:
	_handle_keyboard_pan(delta)
	_update_transform()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mbe := event as InputEventMouseButton
		if mbe.pressed:
			match mbe.button_index:
				MOUSE_BUTTON_WHEEL_UP:
					_distance = clampf(_distance - ZOOM_STEP, MIN_DISTANCE, MAX_DISTANCE)
				MOUSE_BUTTON_WHEEL_DOWN:
					_distance = clampf(_distance + ZOOM_STEP, MIN_DISTANCE, MAX_DISTANCE)
				MOUSE_BUTTON_RIGHT:
					_is_orbiting = true
				MOUSE_BUTTON_MIDDLE:
					_is_panning = true
		else:
			if mbe.button_index == MOUSE_BUTTON_RIGHT:
				_is_orbiting = false
			elif mbe.button_index == MOUSE_BUTTON_MIDDLE:
				_is_panning = false

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _is_orbiting:
			# Drag right → yaw increases (orbit clockwise from above)
			_yaw   += motion.relative.x * ROTATE_SPEED
			# Drag down → pitch decreases (steeper top-down view)
			_pitch  = clampf(_pitch - motion.relative.y * ROTATE_SPEED, MIN_PITCH, MAX_PITCH)
		elif _is_panning:
			var pan_scale: float = _distance * 0.002
			_focus -= _right_dir() * motion.relative.x * pan_scale
			_focus -= _forward_dir() * motion.relative.y * pan_scale


# ---------------------------------------------------------------------------
# Private
# ---------------------------------------------------------------------------

## Recompute position and orientation from orbit parameters each frame.
func _update_transform() -> void:
	var yaw_rad: float   = deg_to_rad(_yaw)
	var pitch_rad: float = deg_to_rad(_pitch)
	# Spherical offset: pitch is negative so -sin(pitch) gives positive Y (camera above focus).
	var offset := Vector3(
		sin(yaw_rad) * cos(pitch_rad) * _distance,
		-sin(pitch_rad) * _distance,
		cos(yaw_rad) * cos(pitch_rad) * _distance,
	)
	position = _focus + offset
	look_at(_focus, Vector3.UP)


## Horizontal right direction in world space, respecting current yaw.
func _right_dir() -> Vector3:
	return Vector3(cos(deg_to_rad(_yaw)), 0.0, -sin(deg_to_rad(_yaw)))


## Horizontal forward direction in world space, respecting current yaw.
func _forward_dir() -> Vector3:
	return Vector3(sin(deg_to_rad(_yaw)), 0.0, cos(deg_to_rad(_yaw)))


func _handle_keyboard_pan(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_action_pressed("ui_left")  or Input.is_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		dir.x += 1.0
	if Input.is_action_pressed("ui_up")    or Input.is_key_pressed(KEY_W):
		dir.y -= 1.0
	if Input.is_action_pressed("ui_down")  or Input.is_key_pressed(KEY_S):
		dir.y += 1.0

	if dir != Vector2.ZERO:
		var speed: float = MOVE_SPEED * (_distance / 18.0)  # faster when zoomed out
		_focus += (_right_dir() * dir.x + _forward_dir() * dir.y) * speed * delta
