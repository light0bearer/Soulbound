extends Node

# Shares pause handling with touch controls. Pausing also freezes tweens, audio, HUD and
# the approach / pickup transition. A resume click never becomes an attack.
signal interrupted
signal resumed
signal restart_requested
var suspended := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		suspend()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if suspended:
			resume()
		else:
			suspend()


func suspend() -> void:
	if suspended:
		return
	suspended = true
	interrupted.emit()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true


func _input(event: InputEvent) -> void:
	if suspended:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("attack") or event.is_action_pressed("ui_cancel"):
			resume()
		elif event.is_action_pressed("restart"):
			resume()
			restart_requested.emit()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		suspend()


func resume() -> void:
	suspended = false
	get_tree().paused = false
	resumed.emit()
