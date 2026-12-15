extends RefCounted

# Small faceted pieces shared by the room, characters and sword.
static func material(color: String, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color(color)
	result.roughness = 0.76 - metal * 0.5
	result.metallic = metal
	if glow > 0.0:
		result.emission_enabled = true
		result.emission = Color(color)
		result.emission_energy_multiplier = glow
	return result


static func part(parent: Node3D, at: Vector3, mesh: Mesh, surface: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = surface
	parent.add_child(piece)
	piece.position = at
	return piece


static func box(parent: Node3D, at: Vector3, size: Vector3, surface: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(parent, at, mesh, surface)


static func taper(parent: Node3D, at: Vector3, bottom: float, top: float, height: float,
		surface: Material, sides := 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	return part(parent, at, mesh, surface)


static func light(parent: Node3D, at: Vector3, tint: String, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position = at
	lamp.light_color = Color(tint)
	lamp.light_energy = energy
	lamp.omni_range = reach
	return lamp


static func sword(parent: Node3D) -> void:
	var steel := material("91a2ae", 0.42)
	var edge := material("e6e5cf", 0.36)
	var bronze := material("a17141", 0.44)
	var hide := material("392326")
	var rune := material("ff942f", 0.0, 1.7)
	# Local -Z points towards the tip. The central ridge catches the lantern.
	var vertices := SurfaceTool.new()
	vertices.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var base := Vector3(0, 0.019, 0)
		var ridge := Vector3(0, 0.016, -0.75)
		var root := Vector3(0.068 * side, 0, 0)
		var shoulder := Vector3(0.044 * side, 0, -0.75)
		var tip := Vector3(0, 0, -0.97)
		var face := [base, root, shoulder, shoulder, ridge, base, ridge, shoulder, tip]
		if side > 0:
			face.reverse()
		for point in face:
			vertices.set_normal(Vector3(side * 0.24, 1, 0).normalized())
			vertices.add_vertex(point)
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(parent, Vector3.ZERO, vertices.commit(), steel)
	for sign_x in [-1, 1]:
		var rim := box(parent, Vector3(0.056 * sign_x, 0.002, -0.375), Vector3(0.006, 0.006, 0.75), edge)
		rim.rotation.y = 0.032 * sign_x
		var guard := box(parent, Vector3(0.115 * sign_x, 0, -0.015), Vector3(0.23, 0.046, 0.055), bronze)
		guard.rotation.y = 0.21 * sign_x
		taper(parent, Vector3(0.218 * sign_x, 0, -0.038), 0.035, 0.028, 0.065, bronze, 6)
		taper(parent, Vector3(0.218 * sign_x, 0.036, -0.038), 0.018, 0.015, 0.009, rune, 4)
	box(parent, Vector3(0, 0.019, -0.33), Vector3(0.005, 0.003, 0.53), rune)
	for z in [-0.16, -0.23]:
		box(parent, Vector3(0, 0.021, z), Vector3(0.028, 0.004, 0.028), rune).rotation.y = PI / 4
	taper(parent, Vector3.ZERO, 0.076, 0.06, 0.068, bronze)
	taper(parent, Vector3(0, 0.039, 0), 0.039, 0.025, 0.02, rune, 4)
	taper(parent, Vector3(0, 0, 0.17), 0.029, 0.032, 0.3, hide).rotation.x = PI / 2
	for i in 9:
		taper(parent, Vector3(0, 0, 0.052 + 0.031 * i), 0.034, 0.034, 0.007, bronze).rotation.x = PI / 2
	taper(parent, Vector3(0, 0, 0.333), 0.052, 0.04, 0.09, bronze).rotation.x = PI / 2


static func contact_shadow(parent: Node3D, radius: float) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * radius * 2
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://scripts/Shadow.gdshader")
	part(parent, Vector3.UP * 0.008, mesh, shade)
