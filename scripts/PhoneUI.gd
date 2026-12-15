extends Control

# Coordinates live in the expanded canvas. The same geometry drives drawing
# and hit testing, including a simulated notch in the desktop preview.
const Run := preload("res://scripts/ChamberRun.gd")
const SOUL_RADIUS := 64.0
const MAIN_RADIUS := 78.0
const STICK_RADIUS := 86.0
const LOOK_SPEEDS := [1.65, 2.45, 3.35]
const BRASS := Color("efc188")
const PEARL := Color("fff3dc")
const MINT := Color("8af0dc")
const DANGER := Color("ff9171")
const DARK := Color("0d111aeb")

@onready var game = get_node("../..")
@onready var hud = get_node("../Display")
@onready var speed_index: int = get_tree().get_meta("touch_speed", 1)
@onready var haptics: bool = get_tree().get_meta("touch_haptics", true)
var safe_rect := Rect2()
var primary := Vector2.ZERO
var soul := Vector2.ZERO
var stick := Vector2.ZERO
var stick_base := Vector2.ZERO
var stick_home := Vector2.ZERO
var boxes := {}
var pressed := {}


func layout(screen: Rect2) -> void:
	safe_rect = screen
	var mid := screen.get_center()
	primary = screen.end - Vector2(124, 152)
	soul = screen.end - Vector2(308, 123)
	stick_home = Vector2(screen.position.x + 168, screen.end.y - 150)
	stick_base = stick_home
	boxes = {
		"pause": Rect2(screen.end.x - 104, screen.position.y + 6, 96, 96),
		"start": Rect2(mid.x - 189, screen.end.y - 134, 378, 98),
		"resume": Rect2(mid.x - 268, mid.y - 102, 536, 94),
		"sensitivity": Rect2(mid.x - 268, mid.y + 10, 260, 94),
		"vibration": Rect2(mid.x + 8, mid.y + 10, 260, 94),
		"again": Rect2(mid.x - 268, mid.y + 122, 536, 94),
	}


func _label(words: String, center: Vector2, height: int, color: Color, span := 1000.0) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	if w > span:
		height = floori(height * span / w)
		w = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	var base := (center + Vector2(-w / 2, height * 0.35)).round()
	draw_string_outline(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 5, Color("04050ab0"))
	draw_string(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _diamond(p: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2.UP * radius, p + Vector2.RIGHT * radius * 0.7,
		p + Vector2.DOWN * radius, p + Vector2.LEFT * radius * 0.7]), color)


func _button(key: String, caption: String, accent := false) -> void:
	var rect: Rect2 = boxes[key]
	var mid := rect.get_center()
	var tint := BRASS if accent else Color("afa190")
	draw_rect(rect, Color("65472c") if pressed.has(key) else DARK)
	draw_rect(rect, tint, false, 2)
	if accent:
		draw_rect(rect.grow(-6), Color(BRASS, 0.35), false, 1)
		for side in [-1, 1]:
			_diamond(mid + Vector2((rect.size.x / 2 - 25) * side, 0), 9, BRASS)
	_label(caption, mid, 32 if accent else 26, PEARL, rect.size.x - (78 if accent else 20))


func _headline(title: String, p: Vector2) -> void:
	_label(title, p, 46, PEARL)
	p.y += 46
	_diamond(p, 9, BRASS)
	for side in [-1, 1]:
		draw_line(p + Vector2(side * 15, 0), p + Vector2(side * 162, 0), Color(BRASS, 0.72), 2)


func _draw() -> void:
	if boxes.is_empty() or not is_instance_valid(game.pause) or not hud.run:
		return
	var mid := safe_rect.get_center()
	var top := Vector2(mid.x, safe_rect.position.y)
	var bottom := Vector2(mid.x, safe_rect.end.y)
	var cover := Rect2(Vector2.ZERO, size)
	if game.pause.suspended:
		draw_rect(cover, Color("070b13d9"))
		_headline("Pozastaveno", mid - Vector2(0, 196))
		_button("resume", "Pokračovat", true)
		_button("sensitivity", "Pohled  ·  " + ["pomalý", "střední", "rychlý"][speed_index])
		_button("vibration", "Vibrace  ·  " + ("ano" if haptics else "ne"))
		_button("again", "Začít znovu")
		return
	if hud.pulse > 0:
		draw_rect(cover, Color(MINT if hud.harvesting else DANGER, hud.pulse * 0.45))
	if hud.wound_time > 0:
		draw_rect(cover, Color(DANGER, hud.wound_time * 0.16))
		_label("−%d" % hud.wound, size / 2 - Vector2(0, 69), 34, DANGER)
	var pause_center: Vector2 = boxes.pause.get_center()
	draw_circle(pause_center, 37, DARK)
	draw_circle(pause_center, 37, Color(BRASS, 0.75), false, 2, true)
	for x in [-8, 8]:
		draw_line(pause_center + Vector2(x, -13), pause_center + Vector2(x, 13), PEARL, 6)
	match game.state:
		game.State.GROUND:
			var first: bool = game.run.results.is_empty()
			_headline("S O U L B O U N D" if first else "Druhá šance", top + Vector2(0, 72))
			_label("Jsi čepel. Dostaň se za mříž." if first else hud.message, top + Vector2(0, 159), 28, BRASS)
			_button("start", "Zašeptat" if first else "Přivolat Miru", true)
		game.State.FINISHED:
			draw_rect(cover, Color("070b13de"))
			_headline("Za mříží" if game.run.escaped() else "Čepel zůstala v kobce", mid - Vector2(0, 203))
			var path := ["Mříž zůstala zavřená", "Vypáčený zámek", "Strážce padl"]
			_label(path[game.run.route], mid - Vector2(0, 104), 28, BRASS)
			var pos := mid - Vector2(0, 27)
			for row in game.run.results:
				var fate: String = ["sklizená duše", "ztracená duše", "únik"][row.fate]
				_label("%s   ·   %s   ·   %d HP" % [row.name, fate, row.hp], pos, 27, PEARL)
				pos.y += 51
			if hud.save_failed:
				_label("Výsledek se nepodařilo uložit.", pos, 23, DANGER)
			_button("start", "Zkusit znovu", true)
		game.State.POSSESSED:
			_play(top, bottom)
	if hud.speech_time > 0 and hud.remaining <= 0 and game.run.action == Run.Action.NONE:
		var width := minf(920, safe_rect.size.x - (786 if hud.in_body else 120))
		var p := bottom - Vector2(0, 92)
		draw_rect(Rect2(p - Vector2(width / 2, 55), Vector2(width, 110)), DARK)
		_label(hud.speech[0], p - Vector2(0, 23), 22, BRASS)
		_label(hud.speech[1], p + Vector2(0, 16), 27, PEARL, width - 18)


func _play(top: Vector2, bottom: Vector2) -> void:
	var run: Run = game.run
	var status := safe_rect.position + Vector2(27, 21)
	draw_rect(Rect2(status, Vector2(292, 92)), DARK)
	_label("%s   ·   %d / %d" % [run.host(), run.hp, Run.MAX_HP], status + Vector2(146, 25), 25, PEARL)
	draw_rect(Rect2(status + Vector2(14, 48), Vector2(264, 7)), Color("552e32"))
	draw_rect(Rect2(status + Vector2(14, 48), Vector2(264 * run.hp / float(Run.MAX_HP), 7)), DANGER)
	_label("Útok   %d" % run.damage(), status + Vector2(146, 72), 21, BRASS)
	var unlocked := run.route != Run.Route.CLOSED
	var objective := "Projdi mříží" if unlocked else "Obejdi strážce nebo bojuj" if run.can_pick() else "Poraz strážce"
	if hud.near_lock and run.can_pick():
		objective = "Podrž zámek"
	if hud.danger > 0:
		objective = "Strážce útočí"
	_label(objective, top + Vector2(0, 43), 28, DANGER if hud.danger > 0 else PEARL, safe_rect.size.x - 666)
	if hud.guard_hp > 0 and not unlocked and not hud.near_lock:
		draw_rect(Rect2(top + Vector2(-130, 73), Vector2(260, 8)), DARK)
		draw_rect(Rect2(top + Vector2(-130, 73), Vector2(260.0 * hud.guard_hp / hud.guard_max, 8)), BRASS)
		if hud.danger > 0:
			draw_rect(Rect2(top + Vector2(-130, 85), Vector2(260 * hud.danger, 5)), DANGER)
	else:
		var arrow := top + Vector2(0, 89)
		var rot: float = hud.gate_angle
		draw_colored_polygon([arrow + Vector2(0,-17).rotated(rot), arrow + Vector2(-11,11).rotated(rot),
			arrow + Vector2(0,6).rotated(rot), arrow + Vector2(11,11).rotated(rot)], BRASS)
	var focus := size / 2
	draw_circle(focus, 4, PEARL)
	if hud.targeted:
		draw_circle(focus, 18, BRASS, false, 3, true)
	if hud.remaining > 0:
		_label(hud.message, focus + Vector2(0, 72), 29, PEARL)
	elif run.action != Run.Action.NONE:
		_label("Páčení zámku" if run.action == Run.Action.PICK else "Sklizeň duše", focus + Vector2(0, 72), 27, MINT)
	elif not game.engaged and hud.speech_time <= 0:
		_label("Tahem vpravo se rozhlédneš", bottom - Vector2(0, 80), 23, PEARL, safe_rect.size.x - 800)
	var base := stick_base if pressed.has("move") else stick_home
	draw_circle(base, STICK_RADIUS, Color("10142080"))
	draw_circle(base, STICK_RADIUS, Color(PEARL, 0.55), false, 2, true)
	for i in 4:
		_diamond(base + Vector2.UP.rotated(i * PI / 2) * STICK_RADIUS, 8, BRASS)
	var knob := base + stick * STICK_RADIUS * 0.76
	draw_circle(knob, 36, Color("e6d3ad55"))
	draw_circle(knob, 36, PEARL, false, 2, true)
	if not game.engaged and not pressed.has("move"):
		_label("Pohyb", base + Vector2(0, 117), 22, PEARL)
	var picking: bool = hud.near_lock and run.can_pick()
	if picking or hud.guard_hp > 0:
		var progress: float = run.progress() if picking else 1.0 - game.recovery / game.RECOVERY
		_orb(primary, MAIN_RADIUS, BRASS, "interact" if picking else "attack", progress)
	_orb(soul, SOUL_RADIUS, MINT, "harvest", run.progress() if run.action == Run.Action.HARVEST else 0)


func _orb(p: Vector2, r: float, tint: Color, role: String, progress: float) -> void:
	draw_circle(p, r, Color(tint.lerp(DARK, 0.72), 0.92) if pressed.has(role) else Color("0b0e18b8"))
	draw_circle(p, r - 7, Color(tint, 0.45), false, 1.8, true)
	draw_circle(p, r, Color(tint, 0.7), false, 2.5, true)
	if progress > 0.0:
		draw_arc(p, r, -PI / 2, TAU * progress - PI / 2, 80, tint, 5.0, true)
	match role:
		"harvest":
			_diamond(p, 34, tint)
			_diamond(p, 24, DARK)
			_diamond(p, 12, tint)
			_label("Držet • Sklizeň", p + Vector2(0, r + 28), 21, tint)
		"interact":
			draw_arc(p - Vector2(0, 7), 16, -PI, 0, 32, tint, 5, true)
			draw_rect(Rect2(p - Vector2(24, 8), Vector2(48, 36)), tint, false, 5)
			_diamond(p + Vector2(0, 10), 8, tint)
			_label("Držet • Zámek", p + Vector2(0, r + 28), 21, tint)
		"attack":
			var points := PackedVector2Array()
			for v in [Vector2(-13, 21), Vector2(-21, 13), Vector2(14, -23), Vector2(35, -35), Vector2(23, -14)]:
				points.append(p + v)
			draw_colored_polygon(points, tint)
			draw_line(p + Vector2(-32, 4), p + Vector2(-4, 32), tint, 5, true)
			draw_line(p + Vector2(-18, 18), p + Vector2(-33, 33), tint, 6, true)
			_label("Útok", p + Vector2(0, r + 29), 23, PEARL)
