extends Control

const Run := preload("res://scripts/ChamberRun.gd")
const GOLD := Color("f1c17d")
const IVORY := Color("fff1d8")
const INK := Color(0.030, 0.035, 0.055, 0.90)
const SOUL := Color("93e1d7")
const RED := Color("ff8968")

var run: Run
var in_body := false
var danger := 0.0
var suspended := false
var speech := []
var speech_time := 0.0
var guard_hp := 0
var guard_max := 1
var targeted := false
var near_lock := false
var gate_angle := 0.0
var prompt := ""
var message := ""
var remaining := 0.0
var wound := 0
var wound_time := 0.0
var harvesting := false
var pulse := 0.0
var completed := false
var previous := {}
var save_failed := false


func ground(result: String) -> void:
	prompt = "F    Zašeptej" if run.results.is_empty() else "F    Přivolej Miru"
	feedback(result, 4.0)


func drop(harvested: bool) -> void:
	in_body = false
	harvesting = harvested
	wound_time = 0.0
	pulse = 0.67
	speech_time = 0.0
	targeted = false
	danger = 0
	clear_feedback()


func finish() -> void:
	completed = true
	wound_time = 0.0
	in_body = false
	prompt = "F    Zkusit znovu"
	speech_time = 0.0
	clear_feedback()


func say(line: Array, duration: float) -> void:
	speech = line
	speech_time = duration
	remaining = 0


func clear_feedback() -> void:
	remaining = 0


func show_damage(amount: int) -> void:
	wound = amount
	wound_time = 0.68


func feedback(value: String, duration := 0.68) -> void:
	message = value
	remaining = duration


func _process(delta: float) -> void:
	speech_time = maxf(0, speech_time - delta)
	remaining = maxf(0, remaining - delta)
	wound_time = maxf(0, wound_time - delta)
	pulse = maxf(0, pulse - delta)
	queue_redraw()


func _text(value: String, pos: Vector2, height: int, tint: Color) -> void:
	var font := ThemeDB.fallback_font
	var baseline := pos - Vector2(font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x * 0.5, 0)
	draw_string_outline(font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 5, Color(0, 0, 0, 0.78))
	draw_string(font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


func _draw() -> void:
	if not run:
		return
	var center := size * 0.5
	if suspended:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.024, 0.038, 0.72))
		_text("Pauza", center + Vector2.UP * 43, 30, GOLD)
		_text("Esc nebo kliknutí     Pokračovat", center + Vector2.DOWN * 7, 19, IVORY)
		_text("R     Začít znovu", center + Vector2.DOWN * 49, 17, IVORY)
		if not previous.is_empty():
			var path := "zámek" if previous.route == "lock" else "boj"
			var detail := "%s    ·    %d HP    ·    %s    ·    útok %d" % [
				previous.carrier, previous.history.back().hp, path, previous.attack]
			_text("POSLEDNÍ ÚNIK", center + Vector2.DOWN * 129, 14, SOUL)
			_text(detail, center + Vector2.DOWN * 162, 18, IVORY)
		return
	_effects(center)
	var hint := prompt
	if completed:
		_summary(center)
		if save_failed:
			_text("Únik se nepodařilo uložit.", center + Vector2.DOWN * 194, 17, RED)
	elif in_body:
		_status(center)
		hint = _action(center)
		_text("Esc    Pauza", Vector2(center.x, size.y - 17), 14, IVORY)
	elif prompt != "":
		_text("S O U L B O U N D      /      0 2", Vector2(center.x, 48), 16, GOLD)
		_text("Dostaň čepel za mříž", Vector2(center.x, 84), 24, IVORY)
	if remaining > 0 and not message.is_empty():
		_text(message, Vector2(center.x, center.y - 58 if in_body else size.y - 112), 20, GOLD)
	if speech_time > 0:
		_dialog(center.x)
	if hint != "":
		var span := ThemeDB.fallback_font.get_string_size(hint, 0, -1, 18).x + 64
		_panel(Rect2(center.x - span * 0.5, size.y - 81, span, 45), GOLD)
		_text(hint, Vector2(center.x, size.y - 52), 18, IVORY)


func _effects(center: Vector2) -> void:
	if pulse > 0:
		var tint := GOLD if harvesting else Color("8c182a")
		draw_rect(Rect2(Vector2.ZERO, size), Color(tint, pulse * 0.48))
		if harvesting:
			for i in 24:
				var ray := Vector2.RIGHT.rotated(i * TAU / 24)
				var radius := size.y * pulse * (0.45 + 0.24 * sin(i * 19.0))
				draw_line(center + ray * radius, center + ray * (radius + 24), Color(GOLD, pulse), 2.2, true)
	if wound_time > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.68, 0, 0, wound_time * 0.23))
		_text("−%d HP" % wound, Vector2(135, 120), 20, RED)


func _status(center: Vector2) -> void:
	_panel(Rect2(24, 24, 222, 68), RED)
	_text("%s      %d / %d HP" % [run.host().to_upper(), run.hp, Run.MAX_HP], Vector2(135, 54), 17, IVORY)
	draw_rect(Rect2(42, 67, 186, 6), Color("452e34"))
	draw_rect(Rect2(42, 67, 186.0 * run.hp / Run.MAX_HP, 6), Color("e26049"))
	_panel(Rect2(size.x - 246, 24, 222, 68), SOUL)
	_text("ČEPEL     Útok %d" % run.damage(), Vector2(size.x - 135, 53), 17, IVORY)
	_text("Kritický zásah" if run.has_skill() else "Bez schopnosti", Vector2(size.x - 135, 76), 14, SOUL)
	if guard_hp > 0:
		_text("STRÁŽCE     %d / %d" % [guard_hp, guard_max], Vector2(center.x, 47), 15, IVORY)
		draw_rect(Rect2(center.x - 97, 58, 194, 5), INK)
		draw_rect(Rect2(center.x - 97, 58, 194.0 * guard_hp / guard_max, 5), GOLD)
		if danger > 0:
			_text("Chystá útok", Vector2(center.x, 92), 17, RED)
			draw_rect(Rect2(center.x - 97, 66, 194 * danger, 3), RED)
	var objective := "Projdi otevřenou bránou"
	if absf(gate_angle) > 0.9:
		var direction := signf(gate_angle)
		var point := Vector2(center.x + direction * (center.x - 42), center.y)
		var tip := Vector2(14 * direction, 0)
		draw_polyline([point + Vector2.UP * 12, point + tip, point + Vector2.DOWN * 12], INK, 8, true)
		draw_polyline([point + Vector2.UP * 12, point + tip, point + Vector2.DOWN * 12], GOLD, 3, true)
		_text("Mříž", point + Vector2.DOWN * 40, 15, GOLD)
	if run.route == Run.Route.CLOSED:
		objective = "Vypáč mříž nebo poraz strážce" if run.can_pick() else "Poraz strážce a otevři mříž"
	_text(objective, Vector2(center.x, 124 if guard_hp > 0 else 54), 18, GOLD)


func _action(center: Vector2) -> String:
	draw_circle(center, 3.0, GOLD if targeted else IVORY)
	if targeted:
		draw_arc(center, 9.0, 0, TAU, 28, GOLD, 1.5, true)
	if run.action != Run.Action.NONE:
		var picking := run.action == Run.Action.PICK
		var tint := GOLD if picking else SOUL
		draw_circle(center, 34, Color(INK, 0.75))
		draw_arc(center, 30, 0, TAU, 72, INK, 7, true)
		_text("F" if picking else "H", center + Vector2.DOWN * 7, 21, IVORY)
		draw_arc(center, 30, -PI/2, -PI/2 + TAU * run.progress(), 72, tint, 4, true)
		draw_rect(Rect2(center + Vector2(-85, 41), Vector2(170, 32)), INK)
		_text("Páčení zámku" if picking else "Sklizeň duše", center + Vector2(0, 63), 17, tint)
		if picking:
			return "Drž F a zůstaň u zámku"
		return "Pusť H pro zrušení" if run.results.is_empty() else "Poslední tělo   ·   Pusť H pro zrušení"
	if near_lock:
		return "Podrž F    Vypáčit zámek" if run.can_pick() else "Mira zámek neotevře   ·   Poraz strážce"
	var harvest := "Podrž H   Sklidit duši" if run.results.is_empty() else "Podrž H   Obětovat poslední tělo"
	if guard_hp == 0:
		return "WASD   Pohyb      ·      " + harvest
	return "WASD   Pohyb      ·      Levé tlačítko   Útok      ·      " + harvest


func _dialog(x: float) -> void:
	var y := size.y - 143 if in_body else size.y - 86
	var tint := SOUL if speech[0] == "Ozvěna v čepeli" else GOLD
	var span := ThemeDB.fallback_font.get_string_size(speech[1], 0, -1, 20).x + 68.0
	draw_rect(Rect2(x - span * 0.5, y - 51, span, 65), Color(0.018, 0.014, 0.025, 0.74))
	_text(speech[0].to_upper(), Vector2(x, y - 28), 15, tint)
	_text("„%s“" % speech[1], Vector2(x, y), 20, IVORY)


func _summary(center: Vector2) -> void:
	var accent := SOUL if run.escaped() else RED
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.014, 0.014, 0.033, 0.44))
	_panel(Rect2(center - Vector2(306, 147), Vector2(612, 294)), accent)
	_text("K O B K A     /     0 2", center + Vector2.UP * 105, 15, GOLD)
	var title := "Čepel je venku" if run.escaped() else "Nezbyl žádný nositel"
	_text(title, center + Vector2.UP * 60, 30, IVORY)
	var route := ["Mříž zůstala zavřená", "Vane vypáčil zámek", "Strážce padl a mříž se otevřela"]
	_text(route[run.route], center + Vector2.UP * 24, 18, GOLD)
	for i in run.results.size():
		var row := run.results[i]
		var fate := ["sklizeň", "smrt", "únik"][row.fate] as String
		var line := "%s    ·    %s    ·    %d HP    ·    zásahy %d" % [row.name, fate, row.hp, row.hits]
		_text(line, center + Vector2(0, 21 + i * 31), 17, IVORY)
	var power := "Kritický zásah" if run.has_skill() else "Bez schopnosti"
	_text("%s   ·   Útok %d" % [power, run.damage()], center + Vector2.DOWN * 108, 18, accent)


func _panel(rect: Rect2, tint: Color) -> void:
	draw_rect(rect, INK)
	draw_rect(rect, Color(tint, 0.32), false, 1.0)
	draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), tint, 1.4)
	for x in [rect.position.x, rect.end.x]:
		var point := Vector2(x, rect.position.y)
		var offset := Vector2(0, 4)
		var side := Vector2(4, 0)
		draw_colored_polygon([point - offset, point + side, point + offset, point - side], tint)
