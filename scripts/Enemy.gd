extends StaticBody3D

signal struck_host(damage: int)

const Forms := preload("res://scripts/Forms.gd")
const Run := preload("res://scripts/ChamberRun.gd")
const MAX_HP := Run.GUARD_HP
@export var reach := 3.0
@export var interval := 1.2
@export var damage := 5
@onready var spirit: Node3D = $Spirit
var hp := MAX_HP
var elapsed := 0.0
const WINDUP := 0.7
var cooldown := WINDUP
var warning := 0.0
var cloth := Forms.material("402538")
var heart: OmniLight3D


func _ready() -> void:
	Forms.contact_shadow(self, 0.68)
	var bone := Forms.material("ad927b")
	var void_color := Forms.material("151222")
	var ember := Forms.material("ff431e", 0, 3.8)
	Forms.taper(spirit, Vector3.UP * 1.04, 0.16, 0.385, 1.07, cloth)
	Forms.taper(spirit, Vector3.UP * 1.46, 0.53, 0.25, 0.33, void_color)
	Forms.taper(spirit, Vector3.UP * 1.75, 0.314, 0.165, 0.45, cloth)
	Forms.taper(spirit, Vector3.UP * 2.01, 0.17, 0.03, 0.113, cloth)
	Forms.taper(spirit, Vector3(0, 1.73, -0.196), 0.12, 0.155, 0.236, bone)
	Forms.box(spirit, Vector3(0, 1.765, -0.318), Vector3(0.2, 0.07, 0.05), void_color)
	for side in [-1, 1]:
		Forms.box(spirit, Vector3(0.066 * side, 1.764, -0.35), Vector3(0.066, 0.025, 0.018), ember).rotation.z = 0.23 * side
		Forms.taper(spirit, Vector3(0.27 * side, 1.965, 0), 0.08, 0, 0.54, bone, 5).rotation.z = -0.48 * side
		Forms.taper(spirit, Vector3(0.44 * side, 1.12, -0.1), 0.13, 0.1, 0.59, cloth).rotation.x = 0.42
		for i in 3:
			Forms.taper(spirit, Vector3((0.39 + 0.054 * i) * side, 0.77, -0.259), 0, 0.031, 0.24, bone, 5)
	for i in 11:
		var offset := Vector3(0.19, 0.58, 0).rotated(Vector3.UP, i * TAU / 11)
		Forms.taper(spirit, offset, 0, 0.117, 0.65 + 0.19 * cos(i * 3.0), cloth, 5)
	Forms.box(spirit, Vector3(0, 1.34, -0.43), Vector3(0.096, 0.096, 0.036), ember).rotation.z = PI / 4
	heart = Forms.light(spirit, Vector3(0, 1.33, -0.55), "ff4522", 1.1, 2.3)


func reset_warning() -> void:
	cooldown = WINDUP
	warning = 0.0
	spirit.rotation.x = 0.0


func track_host(target: Vector3, delta: float, engaged: bool) -> void:
	elapsed += delta
	spirit.position.y = sin(elapsed * 2.6) * 0.055
	var flat_target := Vector3(target.x, global_position.y, target.z)
	var distance := global_position.distance_to(flat_target)
	if distance > 0.01:
		look_at(flat_target)
	if not engaged:
		return
	cooldown = maxf(0, cooldown - delta)
	warning = clampf(1.0 - cooldown / WINDUP, 0.0, 1.0) if distance <= reach else 0.0
	spirit.rotation.x = warning * -0.12
	if distance > reach:
		cooldown = maxf(cooldown, WINDUP)
	if distance <= reach and cooldown <= 0:
		cooldown = interval
		warning = 0.0
		var lunge := create_tween()
		lunge.tween_property(spirit, "position:z", -0.23, 0.09)
		lunge.tween_property(spirit, "position:z", 0.0, 0.26)
		struck_host.emit(damage)


func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)
	heart.light_energy = 4
	cloth.albedo_color = Color("d98c73")
	var tween := create_tween().set_parallel()
	tween.tween_property(heart, "light_energy", 1.1, 0.21)
	tween.tween_property(cloth, "albedo_color", Color("402538"), 0.23)
	if hp == 0:
		$Collision.set_deferred("disabled", true)
		tween.tween_property(spirit, "scale", Vector3(0.02, 0.01, 0.02), 0.38)
		tween.chain().tween_callback(queue_free)
