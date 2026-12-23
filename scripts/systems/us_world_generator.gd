extends Node3D
class_name USWorldGenerator

const ROAD_LENGTH := 3600.0
const ROAD_WIDTH := 18.0
const ROAD_START_Z := 120.0
const ROAD_END_Z := ROAD_START_Z - ROAD_LENGTH

var regions: Array[Dictionary] = [
	{"name": "WASHINGTON", "city": "SEATTLE", "start": 120.0, "end": -1050.0},
	{"name": "OREGON", "city": "PORTLAND", "start": -1050.0, "end": -2250.0},
	{"name": "CALIFORNIA", "city": "SACRAMENTO", "start": -2250.0, "end": -3480.0}
]

func _ready() -> void:
	_build_highway()
	_build_roadside_batched()
	_build_cities_batched()
	_build_service_areas()
	_build_signs()

func get_region_at(world_z: float) -> Dictionary:
	for region in regions:
		if world_z <= float(region.start) and world_z > float(region.end):
			return region
	return regions[2] if world_z <= ROAD_END_Z else regions[0]

func _make_material(tint: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness
	return material

func _add_multimesh(mesh: Mesh, material: Material, transforms: Array, node_name: String) -> void:
	if transforms.is_empty():
		return
	# The headless CI renderer has no GPU-backed MultiMesh path. Use equivalent
	# MeshInstance3D nodes for validation; Android keeps the optimized MultiMesh path.
	if OS.get_environment("ALEXOR_HEADLESS_TEST") == "1" or OS.get_cmdline_args().has("--headless") or DisplayServer.get_name() == "headless":
		for index in range(transforms.size()):
			var fallback_instance := MeshInstance3D.new()
			fallback_instance.name = "%s_%d" % [node_name, index]
			fallback_instance.mesh = mesh
			var fallback_transform: Transform3D = transforms[index]
			fallback_instance.transform = fallback_transform
			fallback_instance.material_override = material
			add_child(fallback_instance)
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for index in range(transforms.size()):
		var instance_transform: Transform3D = transforms[index]
		batch.set_instance_transform(index, instance_transform)
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = batch
	instance.material_override = material
	add_child(instance)

func _build_highway() -> void:
	var road := StaticBody3D.new()
	road.name = "InterstateHighway"
	road.position = Vector3(0, -0.35, (ROAD_START_Z + ROAD_END_Z) * 0.5)
	add_child(road)
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(ROAD_WIDTH, 0.5, ROAD_LENGTH)
	var visual := MeshInstance3D.new()
	visual.mesh = road_mesh
	visual.material_override = _make_material(Color(0.105, 0.115, 0.13))
	road.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = road_mesh.size
	collision.shape = shape
	road.add_child(collision)
	_add_line(Vector3(-8.25, -0.075, (ROAD_START_Z + ROAD_END_Z) * 0.5), Vector3(0.18, 0.03, ROAD_LENGTH), Color(0.95, 0.82, 0.32))
	_add_line(Vector3(8.25, -0.075, (ROAD_START_Z + ROAD_END_Z) * 0.5), Vector3(0.18, 0.03, ROAD_LENGTH), Color(0.95, 0.82, 0.32))
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(0.16, 0.03, 6.0)
	var dashes: Array[Transform3D] = []
	for z in range(int(ROAD_END_Z), int(ROAD_START_Z), 14):
		dashes.append(Transform3D(Basis.IDENTITY, Vector3(0, -0.07, float(z))))
	_add_multimesh(dash_mesh, _make_material(Color(0.92, 0.92, 0.88)), dashes, "LaneMarkingsBatch")

func _add_line(pos: Vector3, size: Vector3, tint: Color) -> void:
	var line := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	line.mesh = mesh
	line.position = pos
	line.material_override = _make_material(tint)
	add_child(line)

func _build_roadside_batched() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 240126
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 1.0
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 2.0
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	for z in range(int(ROAD_END_Z), int(ROAD_START_Z), 24):
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.76:
				var height := rng.randf_range(2.0, 3.4)
				var x: float = float(side) * rng.randf_range(15.0, 29.0)
				var tree_z := float(z) + rng.randf_range(-7.0, 7.0)
				var trunk_scale := Vector3(1.0, height, 1.0)
				trunks.append(Transform3D(Basis.IDENTITY.scaled(trunk_scale), Vector3(x, height * 0.5 - 0.1, tree_z)))
				var radius := rng.randf_range(1.5, 2.5)
				var crown_scale := Vector3(radius, radius, radius)
				crowns.append(Transform3D(Basis.IDENTITY.scaled(crown_scale), Vector3(x, height * 1.15, tree_z)))
	_add_multimesh(trunk_mesh, _make_material(Color(0.25, 0.16, 0.09)), trunks, "TreeTrunksBatch")
	_add_multimesh(crown_mesh, _make_material(Color(0.16, 0.34, 0.17)), crowns, "TreeCanopiesBatch")

func _build_cities_batched() -> void:
	var city_zones := [
		{"name": "SEATTLE METRO", "z": -330.0, "x": 48.0},
		{"name": "PORTLAND METRO", "z": -1500.0, "x": 54.0},
		{"name": "SACRAMENTO METRO", "z": -2700.0, "x": 52.0}
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 88031
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var palettes := [Color(0.42, 0.46, 0.5), Color(0.56, 0.48, 0.38), Color(0.34, 0.4, 0.46)]
	var batches: Array[Array] = [[], [], []]
	for zone in city_zones:
		for side in [-1.0, 1.0]:
			for i in range(9):
				var height := rng.randf_range(8.0, 34.0)
				var size := Vector3(rng.randf_range(9.0, 18.0), height, rng.randf_range(12.0, 24.0))
				var position := Vector3(side * (float(zone.x) + float(i % 3) * 19.0), height * 0.5 - 0.1, float(zone.z) - float(i / 3) * 35.0)
				var palette_index := i % 3
				batches[palette_index].append(Transform3D(Basis.IDENTITY.scaled(size), position))
		var label := Label3D.new()
		label.text = str(zone.name)
		label.position = Vector3(0, 18, float(zone.z) - 80.0)
		label.font_size = 48
		label.modulate = Color(1.0, 0.9, 0.58)
		add_child(label)
	for palette_index in range(3):
		_add_multimesh(box, _make_material(palettes[palette_index]), batches[palette_index], "CityBuildingsBatch%d" % palette_index)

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
			pad.material_override = _make_material(Color(0.28, 0.3, 0.31))
			lot.add_child(pad)
			var collision := CollisionShape3D.new()
			var collision_shape := BoxShape3D.new()
			collision_shape.size = pad_mesh.size
			collision.shape = collision_shape
			lot.add_child(collision)
			var sign := Label3D.new()
			sign.text = "FUEL  •  REST AREA"
			sign.position = Vector3(0, 3.0, -17.0)
			sign.font_size = 24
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
		post.material_override = _make_material(Color(0.38, 0.4, 0.42))
		add_child(post)
		var board := Label3D.new()
		board.text = str(data.text)
		board.position = Vector3(10.0, 5.8, float(data.z))
		board.font_size = 28
		board.modulate = Color(0.78, 0.94, 0.8)
		add_child(board)
