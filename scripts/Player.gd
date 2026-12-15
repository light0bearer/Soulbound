extends CharacterBody3D

const Forms := preload("res://scripts/Forms.gd")
const WALK_SPEED := 3.5
const LOOK_SENSITIVITY := 0.0025
const EYE_HEIGHT := 1.6
const GROUND_HEIGHT := 0.26
const REST_ANGLE := Vector3(0.0, -0.98, 0.0)
const GRIP := Vector3(0.37, -0.34, -0.58)
const READY := Vector3(0.58, -0.12, -0.12)

@export var attack_range := 2.5
@onready var camera: Camera3D = $CameraPivot/Camera
@onready var blade: Node3D = $Blade
@onready var torch: OmniLight3D = $Torch
var possessed := false
var touch_mode := false
var thumb := Vector2.ZERO
var swing: Tween
var lower_blade := false


func _ready() -> void:
	Forms.sword(blade)
	blade.rotation = REST_ANGLE
	collision_mask = 3


func possess(focus: Vector3) -> void:
	blade.hide()
	torch.visible = true
	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var direction := global_position.direction_to(focus)
	var yaw := atan2(-direction.x, -direction.z)
	rise.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, yaw), 0.53)
	rise.tween_property(camera, "position:y", EYE_HEIGHT, 0.53)
	rise.tween_property(camera, "rotation:x", 0.0, 0.53)
	rise.tween_property(torch, "light_energy", 2.1, 0.44)
	await rise.finished
	blade.reparent(camera, false)
	blade.position = GRIP
	blade.rotation = READY
	blade.show()
	possessed = true
	if not touch_mode and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func finish() -> void:
	possessed = false
	lower_blade = false
	velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if swing:
		swing.kill()


func drop(spawn: Vector3) -> void:
	finish()
	blade.hide()
	blade.reparent(self, false)
	blade.position = Vector3(-0.29, 0.065, -0.56)
	blade.rotation = REST_ANGLE
	# Face the next approach and keep the blade on the room side of a wall.
	var target := Vector3(spawn.x, position.y, spawn.z)
	if position.distance_to(target) < 1.8:
		target = Vector3(0, position.y, 0)
	var direction := position.direction_to(target)
	var yaw := atan2(-direction.x, -direction.z)
	var fall := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, yaw), 0.46)
	fall.tween_property(camera, "position:y", GROUND_HEIGHT, 0.46)
	fall.tween_property(camera, "rotation:x", -0.075, 0.46)
	fall.tween_property(torch, "light_energy", 0.0, 0.46)
	await fall.finished
	torch.hide()
	blade.show()


func facing(point: Vector3) -> bool:
	var toward := camera.global_position.direction_to(point)
	return -camera.global_basis.z.dot(toward) > 0.48


func target_in_reach() -> Object:
	var start := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(start, start - camera.global_basis.z * attack_range, 3, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).get("collider")


func slash() -> void:
	swing = create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(blade, "rotation", Vector3(0.13, 0.91, 0.56), 0.13)
	swing.tween_property(blade, "rotation", READY, 0.29)


func _unhandled_input(event: InputEvent) -> void:
	if not possessed:
		return
	if not touch_mode and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.screen_relative * LOOK_SENSITIVITY)


func look(angles: Vector2) -> void:
	if not possessed:
		return
	rotate_y(-angles.x)
	camera.rotation.x = clampf(camera.rotation.x - angles.y, deg_to_rad(-80), deg_to_rad(80))


func _physics_process(delta: float) -> void:
	if not possessed:
		return
	var rest := GRIP + Vector3.DOWN * 0.46 if lower_blade else GRIP
	blade.position = blade.position.lerp(rest, 1.0 - exp(-delta * 9.0))
	var movement := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	movement = (movement + thumb).limit_length()
	var direction := basis * Vector3(movement.x, 0.0, movement.y)
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
