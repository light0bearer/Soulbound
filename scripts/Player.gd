extends CharacterBody3D

const WALK_SPEED := 3.5
const LOOK_SENSITIVITY := 0.0025
const EYE_HEIGHT := 1.6

@onready var camera: Camera3D = $CameraPivot/Camera
@onready var blade: MeshInstance3D = $Blade

var possessed := false


func possess() -> void:
	blade.hide()
	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	rise.tween_property(camera, "position:y", EYE_HEIGHT, 0.45)
	rise.tween_property(camera, "rotation:x", 0.0, 0.45)
	await rise.finished
	possessed = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not possessed:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.screen_relative.x * LOOK_SENSITIVITY)
		camera.rotation.x = clampf(
			camera.rotation.x - event.screen_relative.y * LOOK_SENSITIVITY,
			deg_to_rad(-80.0), deg_to_rad(80.0)
		)


func _physics_process(delta: float) -> void:
	if not possessed:
		return
	var movement := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := basis * Vector3(movement.x, 0.0, movement.y)
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
