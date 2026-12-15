extends SceneTree

# godot --headless --fixed-fps 60 --script res://tests/FirstHarvest.gd
const Run := preload("res://scripts/ChamberRun.gd")
var main
var player
var failures := 0
var slot := "user://test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var checks := 0
var endings: Array[Dictionary] = []


func _initialize() -> void:
	set_meta("exit_path", slot)
	call_deferred("run_all")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code, true)
	key(code, false)


func click() -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func ticks(count: int) -> void:
	for i in count:
		await physics_frame


func walk(code: Key, frames: int) -> void:
	key(code, true)
	await ticks(frames)
	key(code, false)
	await ticks(2)


func attach() -> void:
	main = current_scene
	player = main.player
	endings.clear()
	main.chamber_finished.connect(func(report): endings.append(report))
	await ticks(3)
	check(main.state == main.State.GROUND and main.run.results.is_empty(), "fresh start")
	check(main.enemy.hp == 22 and not main.gate.opened, "world reset")


func replay() -> void:
	tap(KEY_F)
	await scene_changed
	await attach()


func restart() -> void:
	tap(KEY_ESCAPE)
	tap(KEY_R)
	await scene_changed
	await attach()


func summon() -> void:
	tap(KEY_F)
	tap(KEY_F)
	tap(KEY_H)
	check(main.state == main.State.APPROACH, "only one approach")
	check(main.get_node_or_null("Carrier") != null, "carrier approaching")
	for frame in 480:
		if player.possessed:
			break
		await physics_frame
	check(player.possessed and main.run.hp == 35, "new host has full HP")
	check(is_equal_approx(player.camera.position.y, 1.6), "camera at eye level")
	await ticks(2)


func harvest() -> void:
	key(KEY_H, true)
	await ticks(49)
	check(player.possessed, "hold has not finished")
	await ticks(9)
	key(KEY_H, false)
	check(main.state == main.State.FALLING, "completed hold drops the blade")
	await ticks(36)


func lock_route() -> void:
	var start: Vector3 = player.position
	await walk(KEY_W, 12)
	check(player.position == start, "no ground movement")
	await summon()
	tap(KEY_F)
	check(main.run.action == Run.Action.NONE, "no remote lockpick")
	await walk(KEY_D, 30)
	await walk(KEY_W, 117)
	await walk(KEY_A, 30)
	check(main.hud.near_lock and main.run.hp > 0, "walk around guard")
	await walk(KEY_W, 26)
	check(player.position.z > -5.6, "closed barrier is solid")
	key(KEY_F, true)
	await ticks(42)
	tap(KEY_H)
	check(main.run.action == Run.Action.PICK, "cannot harvest while picking")
	key(KEY_F, false)
	check(main.run.action == Run.Action.NONE and not main.gate.opened, "release cancels lock")
	key(KEY_F, true)
	player.rotate_y(PI)
	await ticks(4)
	check(main.run.action == Run.Action.NONE, "turning away cancels lock")
	key(KEY_F, false)
	player.rotate_y(-PI)
	key(KEY_F, true)
	await ticks(94)
	key(KEY_F, false)
	check(main.gate.opened and not main.gate.passable, "barrier stays until lifted")
	await ticks(60)
	check(main.gate.passable and main.gate.collision.disabled, "clear passage")
	await walk(KEY_W, 28)
	check(endings.size() == 1 and endings[0].route == "lock", "one ending for lock")
	check(main.run.escaped() and endings[0].carrier == "Vane", "Vane escaped")
	check(endings[0].guard_hp == 22 and endings[0].attack == 10, "no combat or skill on bypass")
	tap(KEY_H)
	click()
	await ticks(6)
	check(endings.size() == 1, "no duplicate victory")
	await replay()
	check(main.hud.previous.get("carrier") == "Vane", "win survives restart")


func combat_route() -> void:
	await summon()
	key(KEY_H, true)
	await ticks(31)
	click()
	await ticks(3)
	check(main.recovery == 0, "hold blocks attacks")
	key(KEY_H, false)
	check(main.run.cancelled == 1 and main.run.hp == 35, "manual cancellation")
	key(KEY_H, true)
	await ticks(24)
	main.pause.suspend()
	await ticks(64)
	check(paused and main.run.action == Run.Action.NONE, "focus loss interrupts safely")
	key(KEY_H, false)
	click()
	await ticks(3)
	check(not paused and main.recovery == 0 and not main.run.has_skill(), "resume click is harmless")
	await harvest()
	check(main.run.has_skill() and player.blade.visible, "harvest succeeds")
	await summon()
	check(main.run.host() == "Mira" and main.hud.speech[1].contains("krb"), "memory survives")
	check(not main.run.can_pick() and main.run.damage() == 12, "skill belongs to blade, picking to Vane")
	await walk(KEY_W, 18)
	click()
	await ticks(23)
	check(main.enemy.hp == 10, "empowered hit")
	click()
	await ticks(10)
	check(main.gate.opened and main.run.hits == 2, "buffered second strike opens gate")
	await walk(KEY_W, 150)
	check(endings.size() == 1 and endings[0].carrier == "Mira" and endings[0].escaped, "Mira escaped")
	check(endings[0].history[0].cancelled == 1 and endings[0].route == "combat", "report includes inputs")
	endings[0].history[0].hp = -1
	check(main.run.results[0].hp == 35, "report is a snapshot")
	await replay()
	check(main.hud.previous.get("carrier") == "Mira" and main.hud.previous.vane_memory, "later win replaces exit")


func guard_persistence() -> void:
	await summon()
	click()
	await ticks(32)
	check(main.enemy.hp == 22, "out of reach")
	await walk(KEY_W, 19)
	check(main.hud.danger > 0 and main.run.hp == 35, "windup before first hit")
	player.rotate_y(PI)
	click()
	await ticks(33)
	player.rotate_y(-PI)
	check(main.enemy.hp == 22 and main.run.hp == 30, "facing away misses and guard strikes")
	click()
	await ticks(6)
	check(main.enemy.hp == 12, "base attack")
	await walk(KEY_S, 26)
	await ticks(93)
	check(main.run.hp == 30, "retreat interrupts further contact damage")
	main.damage_host(25)
	await walk(KEY_W, 18)
	key(KEY_H, true)
	await ticks(92)
	key(KEY_H, false)
	check(main.state == main.State.GROUND and not main.run.has_skill(), "lethal hit beats hold")
	await summon()
	check(main.hud.speech[0] == "Mira" and not main.hud.speech[1].contains("krb"), "no stolen memory")
	check(main.enemy.hp == 12 and main.run.damage() == 10, "wounds persist, no skill")
	await ticks(95)
	check(main.run.hp == 35, "idle at close range is safe")
	click()
	await ticks(30)
	check(main.enemy.hp == 2, "two base hits leave two")
	click()
	await ticks(48)
	check(main.gate.opened and main.run.hits == 2, "third base hit across two hosts")
	await harvest()
	check(main.run.finished() and not main.run.escaped(), "last harvest strands blade")
	check(endings.size() == 1 and endings[0].carrier == "", "no carrier on failure")
	await replay()
	check(main.hud.previous.get("attack") == 12, "failure preserves last exit")


func gate_persistence() -> void:
	await summon()
	await walk(KEY_W, 18)
	for i in 3:
		click()
		await ticks(30)
	check(main.run.hits == 3 and main.gate.opened, "three base hits in one body")
	await harvest()
	await summon()
	check(main.gate.passable and not is_instance_valid(main.enemy), "no respawn and no relock")
	await walk(KEY_W, 156)
	check(main.run.escaped() and main.run.has_skill(), "exit remains valid after change")
	await replay()


func edge_cases() -> void:
	tap(KEY_F)
	await ticks(16)
	tap(KEY_ESCAPE)
	var frozen: Vector3 = main.get_node("Carrier").position
	await ticks(60)
	check(paused and main.get_node("Carrier").position.is_equal_approx(frozen), "pause freezes approach")
	tap(KEY_ESCAPE)
	await ticks(236)
	check(player.possessed, "resume approach")
	player.position = Vector3(5.36, 0, 5.36)
	main.damage_host(35)
	await ticks(44)
	check(player.blade.global_position.x < 5.8, "blade rests inside room")
	await summon()
	main.damage_host(35)
	await ticks(40)
	check(main.run.finished() and not main.run.has_skill() and not main.run.escaped(), "both deaths")
	await replay()
	await summon()
	key(KEY_H, true)
	await ticks(20)
	await restart()
	key(KEY_H, false)
	await ticks(66)
	check(main.state == main.State.GROUND, "no stale actions after restart")


func timing_and_input() -> void:
	var model := Run.new()
	check(not model.begin(Run.Action.HARVEST), "no harvest without a body")
	model.possess()
	model.begin(Run.Action.HARVEST)
	check(model.advance(0.899) == Run.Action.NONE, "hold below threshold")
	check(not model.begin(Run.Action.HARVEST), "repeated press cannot restart timer")
	check(model.advance(0.001) == Run.Action.HARVEST, "hold threshold")
	check(model.advance(1.0) == Run.Action.NONE, "hold completes only once")
	check(model.unlock(Run.Route.LOCK) and not model.unlock(Run.Route.COMBAT), "first route persists")
	model.finish_host(Run.Fate.HARVESTED)
	model.possess()
	check(model.damage() == 12 and not model.can_pick(), "transfer damage only")
	model.finish_host(Run.Fate.LOST)
	check(model.finished() and model.host().is_empty(), "finished run has no next body")


func choice_at_gate() -> void:
	await summon()
	tap(KEY_F1)
	tap(KEY_F2)
	check(player.possessed and main.run.hp == 35, "legacy mode keys cannot reset a run")
	player.position = Vector3(0, 0, -4.7)
	await ticks(3)
	key(KEY_F, true)
	await ticks(35)
	await walk(KEY_S, 19)
	check(main.run.action == Run.Action.NONE and not main.gate.opened, "moving away drops lock progress")
	key(KEY_F, false)
	await walk(KEY_W, 19)
	key(KEY_F, true)
	await ticks(12)
	tap(KEY_ESCAPE)
	key(KEY_F, false)
	tap(KEY_ESCAPE)
	check(main.run.action == Run.Action.NONE and main.run.cancelled == 0, "lock cancelled by pause")
	await harvest()
	await summon()
	player.rotation.y = 0.0
	await ticks(3)
	key(KEY_F, true)
	await ticks(98)
	key(KEY_F, false)
	check(not main.gate.opened and main.run.action == Run.Action.NONE, "Mira cannot inherit picking")
	await restart()
	await summon()
	player.position = Vector3(0, 0, -4.7)
	await ticks(3)
	key(KEY_F, true)
	await ticks(95)
	key(KEY_F, false)
	await harvest()
	await summon()
	check(main.gate.passable and main.run.has_skill(), "lock route survives harvest")
	await walk(KEY_W, 40)
	check(endings.size() == 1 and endings[0].route == "lock" and endings[0].carrier == "Mira", "Mira carries blade through picked gate")
	await replay()


func record_checks() -> void:
	for bad in ["{", "null", "[]", '{"version": 1, "exit": {"escaped": true}}', '{"version": 99, "exit": {}}']:
		var file := FileAccess.open(slot, FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		check(main.record.latest().is_empty(), "bad record ignored")
	check(main.record.save_exit({"escaped": false}) == ERR_INVALID_DATA, "reject invalid report")
	DirAccess.remove_absolute(slot)


func watchdog() -> void:
	await create_timer(185.0).timeout
	push_error("Chamber test timed out waiting for a transition")
	quit(1)


func run_all() -> void:
	watchdog()
	timing_and_input()
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await attach()
	await lock_route()
	await combat_route()
	await guard_persistence()
	await gate_persistence()
	await choice_at_gate()
	await edge_cases()
	record_checks()
	print("Chamber checks: %d / failures: %d" % [checks, failures])
	quit(1 if failures else 0)
