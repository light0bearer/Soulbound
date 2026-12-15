extends Node3D

signal chamber_finished(result: Dictionary)

enum State { GROUND, APPROACH, RISING, POSSESSED, FALLING, FINISHED }
const CARRIER_SCENE := preload("res://scenes/HostNPC.tscn")
const GUARD_SCENE := preload("res://scenes/Enemy.tscn")
const Run := preload("res://scripts/ChamberRun.gd")
const ExitRecord := preload("res://scripts/ExitRecord.gd")
const Echo := preload("res://scripts/Echo.gd")
const APPROACH_SPEED := 2.4
const RECOVERY := 0.43
const BUFFER := 0.12

@onready var player := $Player
@onready var host_spawn: Marker3D = $HostSpawn
@onready var hud := $HUD/Display
@onready var voice := $Voice
@onready var gate := $Gate
@onready var pause := $Pause
@onready var touch := $HUD/Touch

var record: ExitRecord
var state := State.GROUND
var run := Run.new()
var enemy
var attack_pending := false
var recovery := 0.0
var restarting := false
var engaged := false


func _ready() -> void:
	player.touch_mode = touch.enabled
	hud.visible = not touch.enabled
	record = ExitRecord.new(get_tree().get_meta("exit_path", ExitRecord.DEFAULT_PATH))
	hud.previous = record.latest()
	enemy = GUARD_SCENE.instantiate()
	add_child(enemy)
	enemy.position = Vector3(0, 0, -1.2)
	enemy.struck_host.connect(damage_host)
	_show_guard(false)
	hud.run = run
	hud.guard_max = Run.GUARD_HP
	hud.guard_hp = enemy.hp
	hud.ground("")
	pause.interrupted.connect(_on_pause)
	pause.resumed.connect(_on_resume)
	pause.restart_requested.connect(restart)


func restart() -> void:
	if restarting:
		return
	restarting = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene.call_deferred()


func _on_pause() -> void:
	touch.clear_contacts()
	if run.action != Run.Action.NONE:
		voice.stop()
		run.interrupt()
	attack_pending = false
	hud.suspended = true
	hud.queue_redraw()


func _on_resume() -> void:
	hud.suspended = false
	hud.queue_redraw()
	if not touch.enabled and state == State.POSSESSED and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	for action in [&"interact", &"attack", &"harvest"]:
		if event.is_action_pressed(action):
			command(action, true)
			return
		if event.is_action_released(action):
			command(action, false)
			return


# The keyboard and all touch contacts use the same rules and timers.
func command(action: StringName, down: bool) -> void:
	if restarting or pause.suspended:
		return
	if down and action == &"interact":
		match state:
			State.GROUND:
				_whisper()
			State.POSSESSED:
				_try_lock()
			State.FINISHED:
				restart()
	elif state == State.POSSESSED:
		if down and action == &"harvest":
			_start_action(Run.Action.HARVEST)
		elif not down and action == &"harvest" and run.action == Run.Action.HARVEST:
			_cancel_action()
		elif not down and action == &"interact" and run.action == Run.Action.PICK:
			_cancel_action()
		elif down and action == &"attack" and recovery <= BUFFER and run.action == Run.Action.NONE:
			attack_pending = true


func _try_lock() -> void:
	if gate.opened or run.action != Run.Action.NONE:
		return
	if not run.can_pick():
		hud.feedback("Mira zámek neotevře. Poraz strážce.")
	elif not gate.nearby(player.global_position):
		hud.feedback("Přistup k mříži")
	elif not player.facing(gate.lock_position()):
		hud.feedback("Otoč se k zámku")
	else:
		_start_action(Run.Action.PICK)


func _start_action(action: Run.Action) -> void:
	if not run.begin(action):
		return
	attack_pending = false
	hud.clear_feedback()
	voice.play_cue("draw_soul" if action == Run.Action.HARVEST else "pin")


func _cancel_action() -> void:
	var picking := run.action == Run.Action.PICK
	run.interrupt(true)
	voice.play_cue("release")
	hud.feedback("Zámek zůstal zavřený" if picking else "Sklizeň přerušena")


func _whisper() -> void:
	state = State.APPROACH
	var first := run.results.is_empty()
	hud.say(Echo.approach(first, run.has_skill()), 3.2)
	hud.prompt = ""
	voice.play_cue("whisper")
	var carrier := CARRIER_SCENE.instantiate()
	carrier.second_host = not first
	add_child(carrier)
	var destination := player.blade.global_position as Vector3
	destination.y = 0.0
	carrier.global_position = host_spawn.global_position
	if carrier.global_position.distance_to(player.position) < 1.8:
		carrier.global_position = Vector3.ZERO
	carrier.look_at(destination)
	var walk := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var duration := maxf(2.35, carrier.position.distance_to(destination) / APPROACH_SPEED)
	walk.tween_property(carrier, "global_position", destination, duration)
	await walk.finished
	state = State.RISING
	carrier.queue_free()
	voice.play_cue("possess")
	var focus: Vector3 = gate.global_position + Vector3.FORWARD * 2
	if _guard_alive() and not gate.opened:
		focus = enemy.global_position
	await player.possess(focus)
	run.possess()
	state = State.POSSESSED
	engaged = false
	_show_guard(true)
	hud.in_body = true
	hud.say(Echo.possession(first, run.has_skill()), 2.8)


func _guard_alive() -> bool:
	return is_instance_valid(enemy) and enemy.hp > 0


func _show_guard(active: bool) -> void:
	if not _guard_alive():
		return
	enemy.visible = active
	enemy.get_node("Collision").set_deferred("disabled", not active)
	enemy.reset_warning()
	if active:
		enemy.track_host(player.global_position, 0.0, false)


func _physics_process(delta: float) -> void:
	if state != State.POSSESSED or restarting:
		return
	if gate.crossed(player.global_position):
		_escape()
		return
	hud.near_lock = gate.nearby(player.global_position) and player.facing(gate.lock_position())
	if run.action == Run.Action.PICK and not hud.near_lock:
		_cancel_action()
	recovery = maxf(0.0, recovery - delta)
	hud.targeted = _guard_alive() and player.target_in_reach() == enemy
	player.lower_blade = hud.near_lock or run.action == Run.Action.PICK
	var bearing: Vector3 = player.to_local(gate.global_position + Vector3.FORWARD * 0.8)
	hud.gate_angle = atan2(bearing.x, -bearing.z)
	if attack_pending or run.action != Run.Action.NONE or player.velocity.length_squared() > 0.01:
		engaged = true
	if attack_pending and recovery <= 0.0:
		_strike()
	hud.danger = 0.0
	if _guard_alive():
		enemy.track_host(player.global_position, delta, engaged)
		hud.danger = enemy.warning
	# A lethal hit wins a tie with completion of a hold.
	if state != State.POSSESSED:
		return
	var before := run.progress()
	match run.advance(delta):
		Run.Action.HARVEST:
			_end_host(Run.Fate.HARVESTED)
		Run.Action.PICK:
			_unlock(Run.Route.LOCK)
		_:
			if run.action == Run.Action.PICK and int(before * 3) < int(run.progress() * 3):
				voice.play_cue("pin")


func _strike() -> void:
	attack_pending = false
	recovery = RECOVERY
	player.slash()
	if not hud.targeted:
		voice.play_cue("miss")
		hud.feedback("Minul jsi")
		return
	var dealt := mini(enemy.hp, run.damage())
	run.hits += 1
	enemy.take_damage(dealt)
	hud.guard_hp = enemy.hp
	touch.pulse(22)
	voice.play_cue("hit")
	if enemy.hp == 0:
		hud.targeted = false
		if not gate.opened:
			_unlock(Run.Route.COMBAT)
		else:
			hud.feedback("Strážce padl")
	else:
		hud.feedback("−%d" % dealt)


func _unlock(route: Run.Route) -> void:
	if not run.unlock(route):
		return
	gate.unlock()
	touch.pulse(48)
	voice.play_cue("gate")
	hud.feedback("Zámek povolil" if route == Run.Route.LOCK else "Strážce padl • Mříž se zvedá", 1.35)


func damage_host(amount: int) -> void:
	if state != State.POSSESSED or amount <= 0:
		return
	hud.show_damage(mini(amount, run.hp))
	run.hp = maxi(0, run.hp - amount)
	voice.play_cue("hurt")
	if run.hp == 0:
		_end_host(Run.Fate.LOST)


func _end_host(fate: Run.Fate) -> void:
	touch.clear_contacts()
	state = State.FALLING
	attack_pending = false
	recovery = 0.0
	run.finish_host(fate)
	_show_guard(false)
	var harvested := fate == Run.Fate.HARVESTED
	hud.drop(harvested)
	touch.pulse(85 if harvested else 55)
	voice.play_cue("harvest" if harvested else "death")
	await player.drop(host_spawn.global_position)
	if run.finished():
		_finish()
	else:
		state = State.GROUND
		var message := "Vane zemřel. Duše unikla."
		if harvested:
			message = "Kritický zásah   ·   Útok %d → %d" % [Run.BASE, Run.EMPOWERED]
		hud.ground(message)


func _escape() -> void:
	run.finish_host(Run.Fate.ESCAPED)
	player.finish()
	voice.play_cue("leave")
	_finish()


func _finish() -> void:
	touch.clear_contacts()
	state = State.FINISHED
	attack_pending = false
	var report := run.outcome(enemy.hp if _guard_alive() else 0)
	if report.escaped:
		if record.save_exit(report) == OK:
			hud.previous = report.duplicate(true)
		else:
			hud.save_failed = true
	hud.finish()
	chamber_finished.emit(report)
