extends SceneTree

# Use real input routing through the viewport, including while the tree is paused.
# Run with --headless --fixed-fps 60 --script res://tests/TouchChamber.gd
const Run := preload("res://scripts/ChamberRun.gd")
var main
var ui
var failures := 0
var checks := 0
var slot := "user://touch-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	set_meta("exit_path", slot)
	set_meta("touch_preview", true)
	call_deferred("run_all")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func send(event: InputEvent, id: int, point: Vector2) -> void:
	event.index = id
	event.position = root.get_final_transform() * point
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func touch(id: int, point: Vector2, down: bool, cancelled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = down
	event.canceled = cancelled
	send(event, id, point)


func drag(id: int, point: Vector2) -> void:
	send(InputEventScreenDrag.new(), id, point)


func tap(point: Vector2) -> void:
	touch(1, point, true)
	touch(1, point, false)


func ticks(count: int) -> void:
	for i in count:
		await physics_frame


func walk(direction: Vector2, count: int) -> void:
	var p: Vector2 = ui.stick_home
	touch(2, p, true)
	drag(2, p + direction * 108)
	await ticks(count)
	touch(2, p, false)
	await ticks(2)


func attach() -> void:
	main = current_scene
	ui = main.touch
	await ticks(3)
	check(ui.enabled and main.player.touch_mode and not main.hud.visible, "only mobile controls visible")
	for key in ui.boxes:
		check(ui.safe_rect.encloses(ui.boxes[key]), key + " inside safe area")
	for point in [ui.stick_home, ui.primary, ui.soul]:
		check(ui.safe_rect.grow(-90).has_point(point), "touch disk inside safe area")
	check(ui.primary.distance_to(ui.soul) > ui.MAIN_RADIUS + ui.SOUL_RADIUS + 18, "separate action targets")
	if "--cutout" in OS.get_cmdline_user_args():
		check(ui.safe_rect.position.x == 84 and ui.safe_rect.end.y == ui.size.y - 36, "simulated insets")


func summon() -> void:
	tap(ui.boxes.start.get_center())
	check(main.state == main.State.APPROACH, "touch starts approach")
	for i in 460:
		if main.player.possessed:
			break
		await physics_frame
	await ticks(2)
	check(main.player.possessed, "possession")


func contacts() -> void:
	var edge: Vector2 = ui.safe_rect.position + Vector2(18, ui.safe_rect.size.y - 20)
	touch(0, edge, true)
	drag(0, edge + Vector2(1, 0))
	check(main.player.thumb.is_zero_approx(), "clamped stick art does not move the player")
	touch(0, edge, false)
	touch(0, ui.safe_rect.position - Vector2(1, -390), true)
	check(ui.fingers.is_empty(), "ignore a contact in the cutout")
	var base: Vector2 = ui.stick_home
	var look: Vector2 = ui.size * Vector2(0.66, 0.4)
	var yaw: float = main.player.rotation.y
	touch(4, base, true)
	drag(4, base + Vector2.UP * 8)
	check(main.player.thumb.is_zero_approx(), "ignore small thumb movements")
	touch(7, look, true)
	drag(4, base + Vector2.UP * 100)
	drag(7, ui.primary)
	check(main.player.thumb.y < -0.99 and abs(main.player.rotation.y - yaw) > 0.01, "simultaneous movement and look")
	check(not main.attack_pending, "aim crossing attack button does not attack")
	drag(7, look)
	touch(7, look, false)
	check(main.player.thumb.y < -0.99 and is_equal_approx(main.player.rotation.y, yaw), "independent fingers")
	touch(4, base, false, true)
	check(main.player.thumb.is_zero_approx(), "OS cancellation releases movement")
	touch(3, ui.soul, true)
	await ticks(15)
	drag(3, ui.soul + Vector2.UP * 120)
	drag(3, ui.soul)
	check(main.run.action == Run.Action.NONE and main.run.cancelled == 1, "sliding off cancels permanently")
	touch(3, ui.soul, false)
	touch(2, base, true)
	drag(2, base + Vector2.UP * 100)
	touch(0, ui.soul, true)
	check(main.run.action == Run.Action.HARVEST, "hold and walk")
	main.pause.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await ticks(62)
	check(paused and ui.fingers.is_empty() and not main.run.has_skill(), "backgrounding clears contacts")
	check(main.player.thumb.is_zero_approx() and main.run.action == Run.Action.NONE, "no stuck controls")
	touch(0, ui.soul, false)
	check(paused, "stale release does not resume")
	tap(ui.boxes.sensitivity.get_center())
	tap(ui.boxes.vibration.get_center())
	check(ui.speed_index == 2 and not ui.haptics and paused, "settings while paused")
	tap(ui.boxes.resume.get_center())
	check(not paused and not main.attack_pending, "clean resume")
	main.pause.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(paused, "Android back pauses")
	main.pause.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not paused, "back resumes")


func combat() -> void:
	touch(9, ui.soul, true)
	await ticks(49)
	check(main.player.possessed, "incomplete harvest")
	await ticks(9)
	touch(9, ui.soul, false)
	await ticks(36)
	check(main.run.has_skill() and ui.fingers.is_empty(), "hold transfers memory")
	await summon()
	await walk(Vector2.UP, 18)
	tap(ui.primary)
	await ticks(23)
	check(main.enemy.hp == 10, "Mira hits for 12")
	tap(ui.primary)
	await ticks(10)
	check(main.gate.opened and main.run.hits == 2, "second tap opens gate")
	await walk(Vector2.UP, 150)
	check(main.run.escaped() and main.run.route == Run.Route.COMBAT, "escape by combat")
	tap(ui.boxes.start.get_center())
	await scene_changed
	await attach()
	check(ui.speed_index == 2 and not ui.haptics and main.hud.previous.carrier == "Mira", "settings and outcome across retry")


func bypass() -> void:
	await summon()
	await walk(Vector2.RIGHT, 30)
	await walk(Vector2.UP, 117)
	await walk(Vector2.LEFT, 30)
	check(main.hud.near_lock and ui._role(ui.primary) == "interact", "lock replaces attack")
	touch(0, ui.primary, true)
	await ticks(24)
	touch(0, ui.primary, false)
	check(not main.gate.opened and main.run.action == Run.Action.NONE, "early release cancels lock")
	touch(0, ui.primary, true)
	await ticks(94)
	touch(0, ui.primary, false)
	await ticks(60)
	check(main.gate.passable and main.enemy.hp == Run.GUARD_HP, "touch opens lock without combat")
	await walk(Vector2.UP, 50)
	check(main.run.escaped() and main.run.route == Run.Route.LOCK, "escape by lock")
	tap(ui.boxes.pause.get_center())
	check(paused, "pause button")
	tap(ui.boxes.again.get_center())
	await scene_changed
	await ticks(3)
	check(not paused and current_scene.hud.previous.carrier == "Vane", "retry from menu")


func watchdog() -> void:
	await create_timer(65.0).timeout
	push_error("Touch tests timed out")
	quit(1)


func run_all() -> void:
	watchdog()
	change_scene_to_file("res://scenes/Main.tscn")
	await scene_changed
	await attach()
	await summon()
	await contacts()
	await combat()
	await bypass()
	DirAccess.remove_absolute(slot)
	print("Touch checks: %d / failures: %d" % [checks, failures])
	quit(1 if failures else 0)
