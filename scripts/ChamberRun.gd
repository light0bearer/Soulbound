extends RefCounted

# State for one visit. No references to scene nodes, animation or dialog strings.
enum Action { NONE, HARVEST, PICK }
enum Route { CLOSED, LOCK, COMBAT }
enum Fate { HARVESTED, LOST, ESCAPED }

const HOLD_SECONDS := 0.9
const PICK_SECONDS := 1.5
const BASE := 10
const EMPOWERED := 12
const MAX_HP := 35
const GUARD_HP := 22
const HOSTS := ["Vane", "Mira"]

var route := Route.CLOSED
var action := Action.NONE
var results: Array[Dictionary] = []
var elapsed := 0.0
var hp := 0
var hits := 0
var cancelled := 0


func finished() -> bool:
	return escaped() or results.size() >= HOSTS.size()


func escaped() -> bool:
	return not results.is_empty() and results.back().fate == Fate.ESCAPED


func host() -> String:
	return "" if finished() else HOSTS[results.size()]


func possess() -> void:
	assert(not finished() and hp == 0)
	hp = MAX_HP


func can_pick() -> bool:
	return route == Route.CLOSED and results.is_empty() and hp > 0


func has_skill() -> bool:
	return not results.is_empty() and results[0].fate == Fate.HARVESTED


func damage() -> int:
	return EMPOWERED if has_skill() else BASE


func begin(next: Action) -> bool:
	if action != Action.NONE or hp == 0 or next == Action.NONE:
		return false
	if next == Action.PICK and not can_pick():
		return false
	action = next
	elapsed = 0.0
	return true


func interrupt(manual := false) -> void:
	if manual and action == Action.HARVEST:
		cancelled += 1
	action = Action.NONE
	elapsed = 0.0


func progress() -> float:
	var duration := HOLD_SECONDS if action == Action.HARVEST else PICK_SECONDS
	return clampf(elapsed / duration, 0.0, 1.0)


func advance(delta: float) -> Action:
	if action == Action.NONE:
		return Action.NONE
	elapsed += delta
	if progress() < 0.999999:
		return Action.NONE
	var completed := action
	interrupt()
	return completed


func unlock(path: Route) -> bool:
	if route != Route.CLOSED or path == Route.CLOSED:
		return false
	route = path
	return true


func finish_host(fate: Fate) -> void:
	assert(not finished())
	results.append({"name": host(), "fate": fate, "hp": hp, "hits": hits, "cancelled": cancelled})
	interrupt()
	hp = 0
	cancelled = 0
	hits = 0


# The next scene can consume a snapshot without changing this run or guessing
# what happened from input events. No decisions about the story live here.
func outcome(guard_hp: int) -> Dictionary:
	assert(finished())
	var history: Array[Dictionary] = []
	for row in results:
		history.append({
			"host": row.name, "fate": Fate.keys()[row.fate].to_lower(),
			"hp": row.hp, "hits": row.hits, "cancelled": row.cancelled
		})
	return {
		"escaped": escaped(), "carrier": results.back().name if escaped() else "",
		"route": Route.keys()[route].to_lower(), "guard_hp": guard_hp,
		"attack": damage(), "vane_memory": has_skill(), "history": history
	}
