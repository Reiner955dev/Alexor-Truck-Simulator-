extends Node3D
class_name CargoVisuals

var cargo_nodes: Array[Node3D] = []

func load_cargo(offer: Dictionary) -> void:
	clear_cargo()
	var units := int(offer.get("units", 4))
	var tint: Color = offer.get("color", Color(0.55, 0.35, 0.18))
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.82
	for i in range(units):
		var crate := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.82, 0.72, 0.95)
		crate.mesh = mesh
		crate.material_override = material
		var column := i % 2
		var row := (i / 2) % 2
		var level := i / 4
		crate.position = Vector3(-0.52 + float(column) * 1.04, -0.08 + float(level) * 0.74, -1.6 + float(row) * 1.7)
		add_child(crate)
		cargo_nodes.append(crate)

func clear_cargo() -> void:
	for item in cargo_nodes:
		if is_instance_valid(item):
			item.queue_free()
	cargo_nodes.clear()
