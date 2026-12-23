extends Node3D
class_name USWorldGenerator

const ROAD_LENGTH := 3600.0
const ROAD_WIDTH := 18.0
const ROAD_START_Z := 120.0
const ROAD_END_Z := ROAD_START_Z - ROAD_LENGTH

var regions: Array[Dictionary] = [
	{"name": "WASHINGTON", "city": "SEATTLE", "start": 120.0, "end": -1050.0, "accent": Color(0.18, 0.42, 0.25)},
	{"name": "OREGON", "city": "PORTLAND", "start": -1050.0, "end": -2250.0, "accent": Color(0.34, 0.42, 0.22)},
	{"name": "CALIFORNIA", "city": "SACRAMENTO", "start": -2250.0, "end": -3480.0, "accent": Color(0.48, 0.39, 0.22)}
]

func _ready() -> void:
	_build_highway()
	_build_roadside()
	_build_cities()
	_build_service_areas()
	_build_signs()

func get_region_at(world_z: float) -> Dictionary:
	for region in regions:
		if world_z <= float(region.start) and world_z > float(region.end):
			return region
	return regions[2] if world_z <= ROAD_END_Z else regions[0]

func _build_highway() -> void:
	var road := StaticBody3D.new()
	road.name = "InterstateHighway"
	road.position = Vector3(0, -0.35, (ROAD_START_Z + ROAD_END_Z) * 0.5)
	add_child(road)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(ROAD_WIDTH, 0.5, ROAD_LENGTH)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.105, 0.115, 0.13)
	visual.material_override = asphalt
	road.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	road.add_child(collision)
	_add_line(Vector3(-8.25, -0.075, (ROAD_START_Z + ROAD_END_Z) * 0.5), Vector3(0.18, 0.03, ROAD_LENGTH), Color(0.95, 0.82, 0.32))
	_add_line(Vector3(8.25, -0.075, (ROAD_START_Z + ROAD_END_Z) * 0.5), Vector3(0.18, 0.03, ROAD_LENGTH), Color(0.95, 0.82, 0.32))
	for z in range(int(ROAD_END_Z), int(ROAD_START_Z), 14):
		_add_line(Vector3(0, -0.07, float(z)), Vector3(0.16, 0.03, 6.0), Color(0.92, 0.92, 0.88))

func _add_line(pos: Vector3, size: Vector3, tint: Color) -> void:
	var line := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	line.mesh = mesh
	line.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	line.material_override = material
	add_child(line)

func _build_roadside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 240126
	for z in range(int(ROAD_END_Z), int(ROAD_START_Z), 24):
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.76:
				var tree := MeshInstance3D.new()
				var trunk := CylinderMesh.new()
				trunk.top_radius = 0.16
				trunk.bottom_radius = 0.24
				trunk.height = rng.randf_range(2.0, 3.4)
				tree.mesh = trunk
				tree.position = Vector3(side * rng.randf_range(15.0, 29.0), trunk.height * 0.5 - 0.1, float(z) + rng.randf_range(-7.0, 7.0))
				var bark := StandardMaterial3D.new()
				bark.albedo_color = Color(0.25, 0.16, 0.09)
				tree.material_override = bark
				add_child(tree)
				var crown := MeshInstance3D.new()
				var crown_mesh := SphereMesh.new()
				crown_mesh.radius = rng.randf_range(1.5, 2.5)
				crown_mesh.height = crown_mesh.radius * 2.0
				crown.mesh = crown_mesh
				crown.position = tree.position + Vector3(0, trunk.height * 0.65, 0)
				var leaves := StandardMaterial3D.new()
				leaves.albedo_color = Color(0.12, 0.32, 0.16) if z > -1100 else Color(0.26, 0.35, 0.15)
				crown.material_override = leaves
				add_child(crown)

func _build_cities() -> void:
	var city_zones := [
		{"name": "SEATTLE METRO", "z": -330.0, "x": 48.0},
		{"name": "PORTLAND METRO", "z": -1500.0, "x": 54.0},
		{"name": "SACRAMENTO METRO", "z": -2700.0, "x": 52.0}
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 88031
	for zone in city_zones:
		for side in [-1.0, 1.0]:
			for i in range(9):
				var building := MeshInstance3D.new()
				var block := BoxMesh.new()
				var height := rng.randf_range(8.0, 34.0)
				block.size = Vector3(rng.randf_range(9.0, 18.0), height, rng.randf_range(12.0, 24.0))
				building.mesh = block
				building.position = Vector3(side * (float(zone.x) + float(i % 3) * 19.0), height * 0.5 - 0.1, float(zone.z) - float(i / 3) * 35.0)
				var material := StandardMaterial3D.new()
				material.albedo_color = [Color(0.42, 0.46, 0.5), Color(0.56, 0.48, 0.38), Color(0.34, 0.4, 0.46)][i % 3]
				building.material_override = material
				add_child(building)
		var label := Label3D.new()
		label.text = str(zone.name)
		label.position = Vector3(0, 18, float(zone.z) - 80.0)
		label.font_size = 64
		label.modulate = Color(1.0, 0.9, 0.58)
		add_child(label)

func _build_service_areas() -> void:
	for stop_z in [-820.0, -1980.0, -3150.0]:
		for side in [-1.0, 1.0]:
			var lot := StaticBody3D.new()
			lot.position = Vector3(side * 27.0, -0.24, stop_z)
			add_child(lot)
			var pad := MeshInstance3D.new()
			var pad_mesh := BoxMesh.new()
			pad_mesh.size = Vector3(26.0, 0.3, 42.0)
			pad.mesh = pad_mesh
			var concrete := StandardMaterial3D.new()
			concrete.albedo_color = Color(0.28, 0.3, 0.31)
			pad.material_override = concrete
			lot.add_child(pad)
			var collision := CollisionShape3D.new()
			var collision_shape := BoxShape3D.new()
			collision_shape.size = pad_mesh.size
			collision.shape = collision_shape
			lot.add_child(collision)
			var sign := Label3D.new()
			sign.text = "FUEL  •  REST AREA"
			sign.position = Vector3(0, 3.0, -17.0)
			sign.font_size = 28
			sign.modulate = Color(0.95, 0.85, 0.45)
			lot.add_child(sign)

func _build_signs() -> void:
	var sign_data := [
		{"z": -40.0, "text": "I-5 NORTH  |  SEATTLE"},
		{"z": -1120.0, "text": "WELCOME TO OREGON"},
		{"z": -2320.0, "text": "WELCOME TO CALIFORNIA"}
	]
	for data in sign_data:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.22, 5.5, 0.22)
		post.mesh = post_mesh
		post.position = Vector3(10.0, 2.75, float(data.z))
		var metal := StandardMaterial3D.new()
		metal.albedo_color = Color(0.38, 0.4, 0.42)
		post.material_override = metal
		add_child(post)
		var board := Label3D.new()
		board.text = str(data.text)
		board.position = Vector3(10.0, 5.8, float(data.z))
		board.font_size = 32
		board.modulate = Color(0.78, 0.94, 0.8)
		add_child(board)
