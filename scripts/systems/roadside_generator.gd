extends Node3D
class_name RoadsideGenerator

@export var prop_pairs := 28
@export var spacing := 18.0
@export var road_edge := 12.0

func _ready() -> void:
	for i in range(prop_pairs):
		var z := -float(i) * spacing - 12.0
		_add_tree(Vector3(-randf_range(road_edge, road_edge + 8.0), 0.0, z))
		_add_tree(Vector3(randf_range(road_edge, road_edge + 8.0), 0.0, z - 7.0))
		if i % 7 == 0:
			_add_sign(Vector3(-road_edge + 1.0, 0.0, z - 4.0))

func _add_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 2.2
	trunk.mesh = trunk_mesh
	trunk.position = pos + Vector3(0, 1.1, 0)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.28, 0.18, 0.1)
	trunk.material_override = bark
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.15
	crown_mesh.height = 2.5
	crown.mesh = crown_mesh
	crown.position = pos + Vector3(0, 3.0, 0)
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.12, 0.32, 0.16)
	crown.material_override = leaves
	add_child(crown)

func _add_sign(pos: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.06
	pole_mesh.bottom_radius = 0.08
	pole_mesh.height = 3.2
	pole.mesh = pole_mesh
	pole.position = pos + Vector3(0, 1.6, 0)
	add_child(pole)
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(2.8, 1.0, 0.14)
	board.mesh = board_mesh
	board.position = pos + Vector3(0, 3.0, 0)
	var sign_material := StandardMaterial3D.new()
	sign_material.albedo_color = Color(0.04, 0.28, 0.16)
	board.material_override = sign_material
	add_child(board)
