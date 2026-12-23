extends Node3D

var truck: Node3D
var speed_kmh := 0.0
var fuel := 100.0
var steering := 0.0
var camera_mode := 0
var cameras: Array[Camera3D] = []
var telemetry: Label

func _ready() -> void:
	_setup_input_actions()
	_create_test_world()
	var traffic := TrafficSpawner.new()
	traffic.name = "Traffic"
	add_child(traffic)
	truck = _create_truck()
	_create_cameras()
	_create_hud()
	_set_camera(0)

func _physics_process(delta: float) -> void:
	var throttle := Input.get_action_strength("accelerate")
	var brake := Input.get_action_strength("brake")
	var steer_input := Input.get_axis("steer_left", "steer_right")
	speed_kmh = move_toward(speed_kmh, throttle * 90.0, 24.0 * delta)
	speed_kmh = move_toward(speed_kmh, 0.0, brake * 55.0 * delta)
	steering = move_toward(steering, steer_input, 3.0 * delta)
	truck.position.z -= (speed_kmh / 3.6) * delta
	truck.rotation.y = lerp_angle(truck.rotation.y, -steering * 0.28, 3.0 * delta)
	fuel = maxf(0.0, fuel - throttle * 0.025 * delta)
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		_set_camera((camera_mode + 1) % cameras.size())

func _create_test_world() -> void:
	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(12, 0.3, 500)
	road.mesh = road_mesh
	road.position = Vector3(0, -0.2, -180)
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.12, 0.13, 0.15)
	road.material_override = road_mat
	add_child(road)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	env.environment = environment
	add_child(env)

func _create_truck() -> Node3D:
	var root := Node3D.new()
	root.name = "Truck"
	add_child(root)
	var cab := MeshInstance3D.new()
	var cab_mesh := BoxMesh.new()
	cab_mesh.size = Vector3(2.4, 2.6, 3.0)
	cab.mesh = cab_mesh
	cab.position.y = 1.65
	var cab_mat := StandardMaterial3D.new()
	cab_mat.albedo_color = Color(0.72, 0.08, 0.06)
	cab.material_override = cab_mat
	root.add_child(cab)
	var trailer := MeshInstance3D.new()
	var trailer_mesh := BoxMesh.new()
	trailer_mesh.size = Vector3(2.5, 3.2, 7.0)
	trailer.mesh = trailer_mesh
	trailer.position = Vector3(0, 1.8, 5.0)
	var trailer_mat := StandardMaterial3D.new()
	trailer_mat.albedo_color = Color(0.78, 0.8, 0.82)
	trailer.material_override = trailer_mat
	root.add_child(trailer)
	return root

func _create_cameras() -> void:
	var exterior := Camera3D.new()
	exterior.position = Vector3(0, 5, 11)
	exterior.look_at(Vector3(0, 1.5, 0))
	truck.add_child(exterior)
	cameras.append(exterior)
	var interior := Camera3D.new()
	interior.position = Vector3(0, 2.1, -0.25)
	interior.rotation_degrees = Vector3(-5, 0, 0)
	truck.add_child(interior)
	cameras.append(interior)
	var cinematic := Camera3D.new()
	cinematic.position = Vector3(7, 4, 8)
	cinematic.look_at(Vector3(0, 1, -2))
	truck.add_child(cinematic)
	cameras.append(cinematic)

func _set_camera(index: int) -> void:
	if cameras.is_empty():
		return
	camera_mode = index
	for i in range(cameras.size()):
		cameras[i].current = i == index

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	telemetry = Label.new()
	telemetry.position = Vector2(24, 20)
	telemetry.add_theme_font_size_override("font_size", 26)
	telemetry.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(telemetry)
	var hint := Label.new()
	hint.text = "W / flecha arriba: acelerar | S / abajo: frenar | A-D: girar | C: cámara"
	hint.position = Vector2(24, 62)
	hint.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hint)

	_make_drive_button(layer, "ACELERAR", "accelerate", Vector2(760, 520), Vector2(190, 100))
	_make_drive_button(layer, "FRENAR", "brake", Vector2(550, 520), Vector2(170, 100))
	_make_drive_button(layer, "◀", "steer_left", Vector2(40, 520), Vector2(120, 100))
	_make_drive_button(layer, "▶", "steer_right", Vector2(175, 520), Vector2(120, 100))
	var camera_button := Button.new()
	camera_button.text = "CÁMARA"
	camera_button.position = Vector2(1020, 24)
	camera_button.size = Vector2(180, 64)
	camera_button.pressed.connect(func(): _set_camera((camera_mode + 1) % cameras.size()))
	layer.add_child(camera_button)

func _make_drive_button(layer: CanvasLayer, caption: String, action_name: String, pos: Vector2, button_size: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.size = button_size
	button.add_theme_font_size_override("font_size", 24)
	button.button_down.connect(func(): Input.action_press(action_name))
	button.button_up.connect(func(): Input.action_release(action_name))
	layer.add_child(button)

func _update_hud() -> void:
	if is_instance_valid(telemetry):
		telemetry.text = "ALEXOR TRUCK SIMULATOR     %03d km/h     COMBUSTIBLE %d%%" % [roundi(speed_kmh), roundi(fuel)]

func _setup_input_actions() -> void:
	_add_key_action("accelerate", KEY_W)
	_add_key_action("accelerate", KEY_UP)
	_add_key_action("brake", KEY_S)
	_add_key_action("brake", KEY_DOWN)
	_add_key_action("steer_left", KEY_A)
	_add_key_action("steer_left", KEY_LEFT)
	_add_key_action("steer_right", KEY_D)
	_add_key_action("steer_right", KEY_RIGHT)

func _add_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action_name, event)
