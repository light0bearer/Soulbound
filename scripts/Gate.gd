extends Node3D

const Forms := preload("res://scripts/Forms.gd")
const REACH := 2.0
const CLEARANCE := 0.46
@onready var grille: Node3D = $Grille
@onready var collision: CollisionShape3D = $Barrier/Collision
var opened := false
var passable := false
var glow: OmniLight3D
var crest := Node3D.new()
var clock := 0.0


func _ready() -> void:
	var iron := Forms.material("322f39", 0.52)
	var brass := Forms.material("ba8146", 0.65)
	var face := Forms.material("38202b", 0.32)
	var amber := Forms.material("ffb456", 0.12, 2.3)
	for i in range(-4, 5):
		var x := i * 0.29
		Forms.taper(grille, Vector3(x, 1.94, 0), 0.045, 0.045, 3.78, iron)
		for y in [0.42, 1.45, 2.49]:
			Forms.box(grille, Vector3(x, y, 0.08), Vector3(0.06, 0.06, 0.04), brass).rotation.z = PI / 4
		Forms.taper(grille, Vector3(x, 0.09, 0), 0.008, 0.088, 0.18, brass, 5)
	for y in [0.42, 1.45, 2.49]:
		Forms.box(grille, Vector3(0, y, 0), Vector3(2.82, 0.135, 0.14), iron)
		Forms.box(grille, Vector3(0, y + 0.066, 0), Vector3(2.82, 0.016, 0.15), brass)
	for side in [-1, 1]:
		for y in [0.91, 2.0]:
			Forms.box(grille, Vector3(side * 0.62, y, 0.108), Vector3(0.047, 1.61, 0.05), brass).rotation.z = side * (0.84 if y < 1 else -0.84)
	grille.add_child(crest)
	crest.position = Vector3(0, 1.45, 0.16)
	for i in 3:
		Forms.box(crest, Vector3(0, 0, i * 0.022), Vector3(0.54 - 0.065 * i, 0.54 - 0.065 * i, 0.03), [brass, amber, face][i]).rotation.z = PI / 4
	Forms.taper(crest, Vector3(0, 0.051, 0.07), 0.073, 0.073, 0.034, amber, 12).rotation.x = PI / 2
	Forms.box(crest, Vector3(0, -0.056, 0.07), Vector3(0.066, 0.15, 0.031), amber)
	glow = Forms.light(grille, Vector3(0, 1.6, 0.54), "ff933d", 1.65, 2.45)
	_passage()


func _passage() -> void:
	# A short stretch of stairs gives the exit depth without deciding where it goes.
	var stone := Forms.material("4c4a4b")
	var edge := Forms.material("8b7557")
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://scripts/Daylight.gdshader")
	for side in [-1, 1]:
		Forms.box(self, Vector3(side * 1.64, 1.95, -3.4), Vector3(0.48, 4.5, 6.8), stone)
		for i in 6:
			Forms.box(self, Vector3(1.37 * side, 1.9, -0.9 - i * 1.1), Vector3(0.27, 4.4, 0.25), edge)
	for i in 10:
		var step := Vector3(0, i * 0.16, -1.32 - i * 0.49)
		Forms.box(self, step, Vector3(2.92, 0.24, 0.5), stone)
		Forms.box(self, step + Vector3(0, 0.12, 0.225), Vector3(2.92, 0.026, 0.06), edge)
	var veil := QuadMesh.new()
	veil.size = Vector2(3.5, 5.2)
	Forms.part(self, Vector3(0, 2.2, -6.53), veil, sky)
	Forms.box(self, Vector3(0, 4.12, -3.4), Vector3(3.2, 0.32, 6.8), stone)
	for i in 13:
		var theta := (i + 0.5) * PI / 13
		var point := Vector3(1.29 * cos(theta), 2.50 + 1.29 * sin(theta), -5.8)
		Forms.box(self, point, Vector3(0.36, 0.36, 0.68), edge).rotation.z = theta
	Forms.light(self, Vector3(0, 2.7, -4.4), "ffce7e", 4.0, 6.0)


func _process(delta: float) -> void:
	if not opened:
		clock += delta
		glow.light_energy = 1.45 + sin(clock * 2.0) * 0.25


func lock_position() -> Vector3:
	return crest.global_position


func nearby(position_in_room: Vector3) -> bool:
	var relative := to_local(position_in_room)
	return not opened and Vector2(relative.x, relative.z).length() < REACH and absf(relative.x) < 1.25


func crossed(position_in_room: Vector3) -> bool:
	var relative := to_local(position_in_room)
	return passable and relative.z < -CLEARANCE and absf(relative.x) < 1.16


func unlock() -> void:
	if opened:
		return
	opened = true
	var lift := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	lift.tween_property(crest, "rotation:z", PI / 4, 0.21)
	lift.tween_property(grille, "position:y", 3.8, 0.88).set_trans(Tween.TRANS_SINE)
	lift.parallel().tween_property(glow, "light_energy", 0.0, 0.9)
	lift.parallel().tween_callback(_open_passage).set_delay(0.56)


func _open_passage() -> void:
	collision.set_deferred("disabled", true)
	passable = true
