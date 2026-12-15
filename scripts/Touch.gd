extends "res://scripts/PhoneUI.gd"

# A finger keeps its job until release. Crossing onto a button while aiming
# never presses it and a cancelled hold never re-arms without a new contact.
var enabled := false
var fingers := {}
var last_size := Vector2.ZERO
var last_safe := Rect2()
var preview := false
var mobile_device := false


func _ready() -> void:
	mobile_device = OS.has_feature("mobile") or OS.get_name() in ["iOS", "Android"]
	preview = "--touch" in OS.get_cmdline_user_args() or get_tree().get_meta("touch_preview", false)
	enabled = mobile_device or preview or OS.has_feature("web")
	visible = enabled
	if not enabled:
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_refresh_layout()
	resized.connect(_refresh_layout)


func _refresh_layout() -> void:
	if not enabled or size.x < 1 or size.y < 1:
		return
	var screen := Rect2(Vector2.ZERO, size)
	if mobile_device:
		var physical := Vector2(DisplayServer.screen_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if physical.x > 0 and physical.y > 0 and safe.has_area():
			var ratio := size / physical
			screen = screen.intersection(Rect2(safe.position * ratio, safe.size * ratio))
	if preview and "--cutout" in OS.get_cmdline_user_args():
		screen = Rect2(84, 0, size.x - 168, size.y - 36)
	if screen.size.x < size.x * 0.65 or screen.size.y < size.y * 0.65:
		screen = Rect2(Vector2.ZERO, size)
	if last_size == size and last_safe == screen:
		return
	last_size = size
	last_safe = screen
	if not fingers.is_empty():
		clear_contacts(true)
	layout(screen)
	queue_redraw()


func _process(_delta: float) -> void:
	# Rotation between landscape sides may change insets without resizing.
	if mobile_device and Engine.get_process_frames() % 15 == 0:
		_refresh_layout()
	queue_redraw()


func pulse(ms: int) -> void:
	if mobile_device and haptics:
		Input.vibrate_handheld(ms)


func clear_contacts(cancel_action := false) -> void:
	fingers.clear()
	pressed.clear()
	stick = Vector2.ZERO
	if is_instance_valid(game.player):
		game.player.thumb = Vector2.ZERO
	if cancel_action and game.run.action != Run.Action.NONE:
		game.run.interrupt()
		game.voice.stop()


func _notification(what: int) -> void:
	if enabled and is_node_ready() and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		clear_contacts(true)


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			_release(event.index, event.position, true)
		elif event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index, event.position, false)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif preview and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(-1, event.position)
		else:
			_release(-1, event.position, false)
	elif preview and event is InputEventMouseMotion:
		_drag(-1, event.position)
	elif event is InputEventMouse:
		# Suppress synthetic mouse events from mobile display drivers.
		pass
	else:
		return
	get_viewport().set_input_as_handled()


func _role(pos: Vector2) -> String:
	if not safe_rect.has_point(pos):
		return ""
	if game.pause.suspended:
		for item in ["resume", "again", "sensitivity", "vibration"]:
			if boxes[item].has_point(pos):
				return item
		return ""
	if boxes.pause.has_point(pos):
		return "pause"
	if game.state in [game.State.GROUND, game.State.FINISHED]:
		return "start" if boxes.start.has_point(pos) else ""
	if not hud.in_body:
		return ""
	if pos.distance_to(soul) <= SOUL_RADIUS + 9:
		return "harvest"
	if pos.distance_to(primary) <= MAIN_RADIUS + 9:
		if hud.near_lock and game.run.can_pick():
			return "interact"
		if hud.guard_hp > 0:
			return "attack"
	if pos.x < size.x * 0.46 and pos.y >= size.y * 0.32:
		return "move"
	if pos.x >= size.x * 0.46:
		return "look"
	return ""


func _press(id: int, pos: Vector2) -> void:
	if fingers.has(id):
		_release(id, pos, true)
	var role := _role(pos)
	if role == "" or pressed.has(role):
		return
	if role in ["interact", "harvest", "attack"] and game.run.action != Run.Action.NONE:
		return
	fingers[id] = {"role": role, "last": pos, "origin": pos}
	pressed[role] = true
	match role:
		"move":
			stick_base = pos.clamp(safe_rect.position + Vector2.ONE * 104, safe_rect.end - Vector2.ONE * 104)
			stick = Vector2.ZERO
		"interact", "harvest", "attack":
			game.command(role, true)


func _drag(id: int, pos: Vector2) -> void:
	if not fingers.has(id):
		return
	var contact: Dictionary = fingers[id]
	var previous: Vector2 = contact.last
	contact.last = pos
	match contact.role:
		"move":
			stick = ((pos - Vector2(contact.origin)) / STICK_RADIUS).limit_length()
			var strength := clampf((stick.length() - 0.13) / 0.87, 0, 1)
			game.player.thumb = stick.normalized() * strength
		"look":
			var angular: Vector2 = (pos - previous) / size.y * LOOK_SPEEDS[speed_index]
			game.player.look(angular)
		"interact", "harvest":
			var center := primary if contact.role == "interact" else soul
			var radius := MAIN_RADIUS if contact.role == "interact" else SOUL_RADIUS
			if pos.distance_to(center) > radius + 24:
				_release(id, pos, true)
		_:
			if boxes.has(contact.role) and not boxes[contact.role].grow(10).has_point(pos):
				_release(id, pos, true)


func _release(id: int, pos: Vector2, cancelled: bool) -> void:
	if not fingers.has(id):
		return
	var role: String = fingers[id].role
	fingers.erase(id)
	pressed.erase(role)
	match role:
		"move":
			stick = Vector2.ZERO
			game.player.thumb = Vector2.ZERO
		"interact", "harvest":
			game.command(role, false)
		_:
			if cancelled or not boxes.has(role) or not boxes[role].has_point(pos):
				return
			match role:
				"pause":
					game.pause.suspend()
				"resume":
					clear_contacts()
					game.pause.resume()
				"again":
					clear_contacts()
					game.pause.resume()
					game.restart()
				"start":
					game.command(&"interact", true)
				"sensitivity":
					speed_index = (speed_index + 1) % LOOK_SPEEDS.size()
					get_tree().set_meta("touch_speed", speed_index)
				"vibration":
					haptics = not haptics
					get_tree().set_meta("touch_haptics", haptics)
					pulse(28)
