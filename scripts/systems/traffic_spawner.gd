extends Node3D
class_name TrafficSpawner

@export var vehicle_count := 8
@export var road_width := 8.0
@export var spawn_length := 150.0
var traffic: Array[Node3D] = []

func _ready() -> void:
	for i in range(vehicle_count):
		var vehicle := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.8, 1.5, 3.8)
		vehicle.mesh = mesh
		vehicle.position = Vector3(randf_range(-road_width * 0.35, road_width * 0.35), 0.8, -randf_range(15.0, spawn_length))
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.from_hsv(randf(), 0.55, 0.8)
		vehicle.material_override = material
		add_child(vehicle)
		traffic.append(vehicle)

func _process(delta: float) -> void:
	for vehicle in traffic:
		vehicle.position.z += delta * randf_range(5.0, 11.0)
		if vehicle.position.z > 18.0:
			vehicle.position.z = -spawn_length
