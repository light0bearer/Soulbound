extends Node3D

const Forms := preload("res://scripts/Forms.gd")
var feet: Array[Node3D] = []
var lantern := Node3D.new()
var clock := 0.0
@export var second_host := false


func _ready() -> void:
	Forms.contact_shadow(self, 0.68)
	var cloth := Forms.material("863843" if second_host else "36414a")
	var leather := Forms.material("503531")
	var boots := Forms.material("251e26")
	var brass := Forms.material("bb8040", 0.42)
	var glass := Forms.material("83e8ff" if second_host else "ffb54d", 0, 4)
	Forms.taper(self, Vector3(0, 0.99, 0), 0.26, 0.21, 0.62, leather)
	Forms.taper(self, Vector3(0, 1.28, 0), 0.355, 0.19, 0.28, cloth)
	Forms.taper(self, Vector3(0, 0.93, 0.14), 0.36, 0.21, 0.76, cloth).scale.z = 0.52
	Forms.taper(self, Vector3(0, 0.93, 0), 0.255, 0.25, 0.096, boots)
	Forms.box(self, Vector3(0, 0.93, -0.247), Vector3(0.103, 0.08, 0.03), brass)
	Forms.taper(self, Vector3(0, 1.52, 0), 0.225, 0.159, 0.325, cloth)
	Forms.taper(self, Vector3(0, 1.72, 0), 0.164, 0.04, 0.1, cloth)
	Forms.taper(self, Vector3(0, 1.5, -0.142), 0.113, 0.147, 0.231, boots)
	for side in [-1, 1]:
		Forms.box(self, Vector3(0.052 * side, 1.515, -0.269), Vector3(0.044, 0.012, 0.015), Forms.material("d89352", 0, 0.6))
		var leg := Node3D.new()
		add_child(leg)
		leg.position = Vector3(0.126 * side, 0.76, 0)
		feet.append(leg)
		Forms.taper(leg, Vector3(0, -0.22, 0), 0.085, 0.125, 0.45, leather)
		Forms.taper(leg, Vector3(0, -0.55, 0), 0.075, 0.109, 0.37, boots)
		Forms.box(leg, Vector3(0, -0.69, -0.045), Vector3(0.17, 0.14, 0.28), boots)
		Forms.taper(self, Vector3(0.308 * side, 1.089, -0.085), 0.074, 0.106, 0.48, leather).rotation.x = 0.45
		Forms.box(self, Vector3(0.31 * side, 0.89, -0.196), Vector3(0.136, 0.14, 0.14), boots)
	add_child(lantern)
	lantern.position = Vector3(-0.31, 0.88, -0.22)
	Forms.taper(lantern, Vector3(0, -0.258, 0), 0.092, 0.093, 0.202, glass, 6)
	for i in 6:
		var offset := Vector3(0.094, -0.26, 0).rotated(Vector3.UP, i * TAU / 6)
		Forms.taper(lantern, offset, 0.009, 0.009, 0.24, brass)
	Forms.taper(lantern, Vector3(0, -0.38, 0), 0.115, 0.11, 0.05, brass)
	Forms.taper(lantern, Vector3(0, -0.129, 0), 0.117, 0.045, 0.068, brass)
	Forms.taper(lantern, Vector3(0, -0.061, 0), 0.017, 0.017, 0.125, brass)
	Forms.light(lantern, Vector3(0, -0.25, -0.14), "76c4ff" if second_host else "ffac55", 1.65, 4.2)


func _process(delta: float) -> void:
	clock += delta
	feet[0].rotation.x = sin(clock * 10) * 0.445
	feet[1].rotation.x = -feet[0].rotation.x
	lantern.rotation.x = sin(clock * 10) * 0.19
	lantern.rotation.z = 0.16 + cos(clock * 5) * 0.08
