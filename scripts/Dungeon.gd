extends Node3D

const Forms := preload("res://scripts/Forms.gd")
const STONE := preload("res://scripts/Stone.gdshader")
var rng := RandomNumberGenerator.new()
var masonry := SurfaceTool.new()
var flame_lights: Array[OmniLight3D] = []
var clock := 0.0


func _ready() -> void:
	rng.seed = 713
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	noise.fractal_octaves = 5
	var texture := NoiseTexture2D.new()
	texture.seamless = true
	texture.noise = noise
	var tiles := ShaderMaterial.new()
	tiles.shader = STONE
	tiles.set_shader_parameter("grain", texture)
	tiles.set_shader_parameter("floor_tiles", true)
	var wall := tiles.duplicate() as ShaderMaterial
	wall.set_shader_parameter("floor_tiles", false)
	masonry.begin(Mesh.PRIMITIVE_TRIANGLES)
	masonry.set_smooth_group(-1)
	for row in range(-10, 9):
		for col in range(-6, 6):
			var center := Vector3(col * 1.19 + 0.595 * (row % 2), -0.084, row * 0.81)
			_block(center, Vector3(1.18, 0.166, 0.80), 0.018)
	_finish(tiles)
	masonry.begin(Mesh.PRIMITIVE_TRIANGLES)
	masonry.set_smooth_group(-1)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2)
		for row in 9:
			for col in range(-6, 6):
				var x := col * 1.16 + 0.58 * (row % 2)
				if side == 0 and absf(x) < 1.45 and row < 7:
					continue
				_block(turn * Vector3(x, 0.24 + row * 0.48, -6.0), Vector3(1.15, 0.47, 0.38), 0.025, turn)
		for x in [-4.65, -1.7, 1.7, 4.65]:
			for i in 8:
				var width := 0.62 if i in [0, 5, 7] else 0.45
				_block(turn * Vector3(x, 0.26 + 0.52 * i, -5.84), Vector3(width, 0.515, width), 0.034, turn)
		for i in 15:
			var angle := (i + 0.5) * PI / 15
			var arch := turn * Vector3(cos(angle) * 1.7, 1.91 + sin(angle) * 1.7, -5.78)
			_block(arch, Vector3(0.46, 0.38, 0.74), 0.025, turn * Basis(Vector3.BACK, angle))
	# Stone ribs run across the ceiling between the pilasters.
	for z in [-4.65, -1.7, 1.7, 4.65]:
		for i in 25:
			var angle := (i + 0.5) * PI / 25
			var center := Vector3(cos(angle) * 5.86, 2.58 + sin(angle) * 1.52, z)
			var slope := atan2(1.52 * cos(angle), -5.86 * sin(angle))
			var span := Vector2(5.86 * sin(angle), 1.52 * cos(angle)).length() * PI / 25
			_block(center, Vector3(span, 0.35, 0.46), 0.025, Basis(Vector3.BACK, slope))
	for x in range(-5, 6):
		for z in range(-4, 5):
			_block(Vector3(x * 1.15, 4.29, z * 1.46), Vector3(1.14, 0.16, 1.45), 0.02)
	_finish(wall)
	var iron := Forms.material("282431", 0.45)
	var wood := Forms.material("66402c")
	var fire := Forms.material("ff8125", 0.0, 2.2)
	Forms.light(self, Vector3(0, 2.6, -5.35), "549bd9", 4.0, 6.5)
	for sign_x in [-1, 1]:
		for z in [-4.9, 3.7]:
			var pos := Vector3(4.99 * sign_x, 1.95, z)
			Forms.box(self, pos + Vector3(0.43 * sign_x, -0.23, 0), Vector3(0.88, 0.09, 0.095), iron)
			Forms.taper(self, pos, 0.08, 0.21, 0.36, iron)
			Forms.taper(self, pos + Vector3.UP * 0.33, 0.15, 0.012, 0.38, fire, 6)
			flame_lights.append(Forms.light(self, pos + Vector3.UP * 0.46, "ff9947", 3, 5.6))
	for pos in [Vector3(3.1, 0, -5), Vector3(3.9, 0, -4.7), Vector3(-4.9, 0, 2.1)]:
		Forms.taper(self, pos + Vector3.UP * 0.52, 0.37, 0.36, 1.04, wood, 12)
		for h in [0.08, 0.29, 0.78, 0.98]:
			Forms.taper(self, pos + Vector3.UP * h, 0.38, 0.38, 0.064, iron, 12)
		var body := StaticBody3D.new()
		Forms.contact_shadow(body, 0.7)
		add_child(body)
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.height = 1.04
		shape.radius = 0.38
		collision.shape = shape
		body.add_child(collision)
		body.position = pos
		collision.position.y = 0.52


func _process(delta: float) -> void:
	clock += delta
	for i in flame_lights.size():
		flame_lights[i].light_energy = 2.1 + 0.18 * sin(clock * 8 + i) + 0.12 * sin(clock * 17 - i)


func _finish(surface: Material) -> void:
	masonry.generate_normals()
	masonry.index()
	Forms.part(self, Vector3.ZERO, masonry.commit(), surface)


# A recessed perimeter on each face gives the blocks chipped, light-catching edges.
func _block(center: Vector3, size: Vector3, bevel: float, turn := Basis.IDENTITY) -> void:
	var tint := rng.randf_range(0.59, 0.97)
	masonry.set_color(Color(tint, tint, tint))
	var half := size / 2
	var inset := half - Vector3.ONE * bevel
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for axis in 3:
		var u: Vector3 = axes[(axis + 1) % 3]
		var v: Vector3 = axes[(axis + 2) % 3]
		for direction in [-1, 1]:
			var normal: Vector3 = axes[axis] * direction
			var inner: Array[Vector3] = []
			var outer: Array[Vector3] = []
			for corner in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var offset: Vector3 = u * corner.x + v * corner.y * direction
				inner.append(center + turn * (normal * half + offset * inset))
				outer.append(center + turn * (normal * (half - Vector3.ONE * bevel * 0.5) + offset * half))
			_quad(inner[0], inner[1], inner[2], inner[3])
			for i in 4:
				var j := (i + 1) % 4
				_quad(outer[i], outer[j], inner[j], inner[i])


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point in [a, b, c, a, c, d]:
		masonry.add_vertex(point)
