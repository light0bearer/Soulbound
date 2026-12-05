extends Node3D

const VANE_SCENE := preload("res://scenes/HostNPC.tscn")
const APPROACH_SPEED := 2.4

@onready var player := $Player
@onready var host_spawn: Marker3D = $HostSpawn
@onready var hint: Label = $HUD/Hint

var whisper_used := false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("whisper") and not whisper_used:
		get_viewport().set_input_as_handled()
		whisper()


func whisper() -> void:
	whisper_used = true
	hint.text = "Vane zaslechl šepot."
	var vane := VANE_SCENE.instantiate() as Node3D
	add_child(vane)
	vane.global_position = host_spawn.global_position

	# Stop at the blade, in front of the camera at floor level.
	var destination: Vector3 = player.blade.global_position
	destination.y = host_spawn.global_position.y
	var walk := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	walk.tween_property(
		vane, "global_position", destination,
		vane.global_position.distance_to(destination) / APPROACH_SPEED
	)
	await walk.finished

	vane.queue_free()
	hint.text = "Nosič: Vane"
	await player.possess()
	hint.text = "Nosič: Vane  |  WASD pohyb  ·  Myš rozhlížení  ·  Esc uvolní kurzor"
