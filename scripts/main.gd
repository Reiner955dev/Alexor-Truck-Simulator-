extends Node3D

const MAX_ENGINE_FORCE := 4200.0
const MAX_BRAKE_FORCE := 85.0
const MAX_STEER_ANGLE := 0.38
const FUEL_RATE := 0.00018
const FreightMarketScript = preload("res://scripts/systems/freight_market.gd")
const CargoVisualsScript = preload("res://scripts/systems/cargo_visuals.gd")

var truck: VehicleBody3D
var trailer_body: RigidBody3D
var wheels: Array[VehicleWheel3D] = []
var cameras: Array[Camera3D] = []
var camera_mode := 0
var fuel := 100.0
var telemetry: Label
var speed_kmh := 0.0
var freight = FreightMarketScript.new()
var cargo_visuals
var freight_label: Label
var freight_status: Label
var pickup_marker: MeshInstance3D
var delivery_marker: MeshInstance3D

func _ready() -> void:
	_setup_input_actions()
	_load_progress()
	_create_environment()
	_create_road()
	var roadside := preload("res://scripts/systems/roadside_generator.gd").new()
	add_child(roadside)
	_create_freight_markers()
	var traffic := preload("res://scripts/systems/traffic_spawner.gd").new()
	traffic.vehicle_count = 6
	traffic.road_width = 16.0
	traffic.spawn_length = 145.0
	add_child(traffic)
	_create_truck()
	_create_cameras()
	_create_hud()
	_set_camera(0)

func _physics_process(delta: float) -> void:
	if truck == null:
		return
	var throttle := Input.get_action_strength("accelerate")
	var brake_input := Input.get_action_strength("brake")
	var steer_input := Input.get_axis("steer_left", "steer_right")
	var speed_mps := truck.linear_velocity.length()
	speed_kmh = speed_mps * 3.6
	var speed_limit_factor := clampf(1.0 - speed_kmh / 125.0, 0.12, 1.0)
	truck.engine_force = throttle * MAX_ENGINE_FORCE * speed_limit_factor
	truck.brake = brake_input * MAX_BRAKE_FORCE
	for wheel in wheels:
		if wheel.use_as_steering:
			wheel.steering = -steer_input * MAX_STEER_ANGLE
	var distance_km := speed_mps * delta / 1000.0
	GameData.odometer_km += distance_km
	fuel = maxf(0.0, fuel - throttle * FUEL_RATE * speed_mps * delta)
	GameData.fuel = fuel
	_update_hud()
	_update_freight_progress()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		_set_camera((camera_mode + 1) % cameras.size())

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

func _create_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.82)
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	add_child(sun)

func _create_road() -> void:
	var road_body := StaticBody3D.new()
	road_body.position = Vector3(0, -0.35, -200)
	add_child(road_body)
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(18, 0.5, 600)
	var road_visual := MeshInstance3D.new()
	road_visual.mesh = road_mesh
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.12, 0.13, 0.15)
	road_visual.material_override = asphalt
	road_body.add_child(road_visual)
	var road_shape := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = road_mesh.size
	road_shape.shape = shape
	road_body.add_child(road_shape)
	for side in [-1.0, 1.0]:
		var line := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.18, 0.025, 600)
		line.mesh = line_mesh
		line.position = Vector3(side * 8.2, -0.075, -200)
		var line_mat := StandardMaterial3D.new()
		line_mat.albedo_color = Color(0.92, 0.86, 0.55)
		line.material_override = line_mat
		add_child(line)
	for z in range(-490, 100, 12):
		var dash := MeshInstance3D.new()
		var dash_mesh := BoxMesh.new()
		dash_mesh.size = Vector3(0.16, 0.03, 5.0)
		dash.mesh = dash_mesh
		dash.position = Vector3(0, -0.075, z)
		var dash_mat := StandardMaterial3D.new()
		dash_mat.albedo_color = Color(0.92, 0.92, 0.88)
		dash.material_override = dash_mat
		add_child(dash)

func _create_freight_markers() -> void:
	pickup_marker = _make_route_marker(Color(0.2, 0.9, 0.45))
	delivery_marker = _make_route_marker(Color(0.2, 0.65, 1.0))
	add_child(pickup_marker)
	add_child(delivery_marker)
	delivery_marker.visible = false

func _make_route_marker(tint: Color) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	var beacon := CylinderMesh.new()
	beacon.top_radius = 0.65
	beacon.bottom_radius = 0.65
	beacon.height = 5.0
	marker.mesh = beacon
	marker.position = Vector3(0.0, 2.5, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 0.75
	marker.material_override = material
	return marker

func _create_truck() -> void:
	truck = VehicleBody3D.new()
	truck.name = "AlexorTruck"
	truck.mass = 6500.0
	truck.position = Vector3(0, 1.4, 0)
	truck.linear_damp = 0.12
	truck.angular_damp = 1.2
	add_child(truck)

	var chassis_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.45, 1.15, 4.2)
	chassis_shape.shape = box
	chassis_shape.position = Vector3(0, 0.15, 0.2)
	truck.add_child(chassis_shape)

	var chassis_visual := MeshInstance3D.new()
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(2.45, 1.0, 4.2)
	chassis_visual.mesh = chassis_mesh
	chassis_visual.position = Vector3(0, 0.15, 0.2)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.14, 0.17)
	chassis_visual.material_override = dark
	truck.add_child(chassis_visual)

	var cab := MeshInstance3D.new()
	var cab_mesh := BoxMesh.new()
	cab_mesh.size = Vector3(2.35, 2.25, 2.45)
	cab.mesh = cab_mesh
	cab.position = Vector3(0, 1.65, -0.65)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.68, 0.045, 0.035)
	red.metallic = 0.35
	red.roughness = 0.28
	cab.material_override = red
	truck.add_child(cab)

	trailer_body = RigidBody3D.new()
	trailer_body.name = "CargoTrailer"
	trailer_body.mass = 8500.0
	trailer_body.position = Vector3(0, 1.5, 5.4)
	trailer_body.can_sleep = false
	add_child(trailer_body)
	var trailer_collision := CollisionShape3D.new()
	var trailer_shape := BoxShape3D.new()
	trailer_shape.size = Vector3(2.3, 0.6, 6.8)
	trailer_collision.shape = trailer_shape
	trailer_collision.position = Vector3(0, -0.3, 0)
	trailer_body.add_child(trailer_collision)
	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(2.5, 0.25, 7.0)
	deck.mesh = deck_mesh
	deck.position = Vector3(0, -0.45, 0)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.82, 0.84, 0.86)
	white.metallic = 0.22
	deck.material_override = white
	trailer_body.add_child(deck)
	for side in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.12, 0.9, 7.0)
		rail.mesh = rail_mesh
		rail.position = Vector3(side * 1.2, 0.1, 0)
		rail.material_override = white
		trailer_body.add_child(rail)
	var headboard := MeshInstance3D.new()
	var headboard_mesh := BoxMesh.new()
	headboard_mesh.size = Vector3(2.5, 1.1, 0.14)
	headboard.mesh = headboard_mesh
	headboard.position = Vector3(0, 0.15, -3.42)
	headboard.material_override = white
	trailer_body.add_child(headboard)
	cargo_visuals = CargoVisualsScript.new()
	trailer_body.add_child(cargo_visuals)
	_add_trailer_wheel(trailer_body, -1.18, 2.1)
	_add_trailer_wheel(trailer_body, 1.18, 2.1)
	_add_trailer_wheel(trailer_body, -1.18, 2.85)
	_add_trailer_wheel(trailer_body, 1.18, 2.85)
	var hitch := HingeJoint3D.new()
	hitch.name = "TrailerHitch"
	hitch.position = Vector3(0, 1.45, 2.8)
	hitch.exclude_nodes_from_collision = true
	add_child(hitch)
	hitch.node_a = hitch.get_path_to(truck)
	hitch.node_b = hitch.get_path_to(trailer_body)
	_add_front_lights()
	_add_mirrors()

	_add_wheel(Vector3(-1.18, -0.76, -1.35), true, false)
	_add_wheel(Vector3(1.18, -0.76, -1.35), true, false)
	_add_wheel(Vector3(-1.18, -0.76, 0.85), false, true)
	_add_wheel(Vector3(1.18, -0.76, 0.85), false, true)
	_add_wheel(Vector3(-1.18, -0.76, 1.95), false, true)
	_add_wheel(Vector3(1.18, -0.76, 1.95), false, true)

func _add_trailer_wheel(parent: Node3D, side: float, z_offset: float) -> void:
	var tire := MeshInstance3D.new()
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.48
	tire_mesh.bottom_radius = 0.48
	tire_mesh.height = 0.3
	tire.mesh = tire_mesh
	tire.rotation_degrees.z = 90.0
	tire.position = Vector3(side, -1.0, z_offset)
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.025, 0.03, 0.035)
	rubber.roughness = 0.96
	tire.material_override = rubber
	parent.add_child(tire)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.2
	hub_mesh.bottom_radius = 0.2
	hub_mesh.height = 0.32
	hub.mesh = hub_mesh
	hub.rotation_degrees.z = 90.0
	hub.position = tire.position
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.62, 0.65, 0.68)
	metal.metallic = 0.8
	hub.material_override = metal
	parent.add_child(hub)

func _add_wheel(pos: Vector3, steering: bool, traction: bool) -> void:
	var wheel := VehicleWheel3D.new()
	wheel.position = pos
	wheel.use_as_steering = steering
	wheel.use_as_traction = traction
	wheel.wheel_radius = 0.52
	wheel.wheel_rest_length = 0.22
	wheel.suspension_travel = 0.18
	wheel.suspension_stiffness = 28.0
	wheel.damping_compression = 0.45
	wheel.damping_relaxation = 0.55
	wheel.wheel_friction_slip = 3.2
	truck.add_child(wheel)
	var tire := MeshInstance3D.new()
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.52
	tire_mesh.bottom_radius = 0.52
	tire_mesh.height = 0.34
	tire.mesh = tire_mesh
	tire.rotation_degrees.z = 90.0
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.035, 0.04, 0.045)
	tire_mat.roughness = 0.95
	tire.material_override = tire_mat
	wheel.add_child(tire)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.19
	hub_mesh.bottom_radius = 0.19
	hub_mesh.height = 0.36
	hub.mesh = hub_mesh
	hub.rotation_degrees.z = 90.0
	var hub_mat := StandardMaterial3D.new()
	hub_mat.albedo_color = Color(0.55, 0.58, 0.62)
	hub_mat.metallic = 0.75
	hub.material_override = hub_mat
	wheel.add_child(hub)
	wheels.append(wheel)

func _add_front_lights() -> void:
	for side in [-1.0, 1.0]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.42, 0.28, 0.08)
		lamp.mesh = lamp_mesh
		lamp.position = Vector3(side * 0.82, 1.35, -1.9)
		var lamp_mat := StandardMaterial3D.new()
		lamp_mat.albedo_color = Color(1.0, 0.91, 0.62)
		lamp_mat.emission_enabled = true
		lamp_mat.emission = Color(0.8, 0.68, 0.35)
		lamp.material_override = lamp_mat
		truck.add_child(lamp)

func _add_mirrors() -> void:
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.07, 0.07, 0.72)
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 1.28, 2.05, -1.05)
		var metal := StandardMaterial3D.new()
		metal.albedo_color = Color(0.12, 0.13, 0.15)
		arm.material_override = metal
		truck.add_child(arm)
		var mirror := MeshInstance3D.new()
		var mirror_mesh := BoxMesh.new()
		mirror_mesh.size = Vector3(0.16, 0.42, 0.32)
		mirror.mesh = mirror_mesh
		mirror.position = Vector3(side * 1.38, 2.12, -1.36)
		mirror.material_override = metal
		truck.add_child(mirror)

func _create_cameras() -> void:
	var exterior := Camera3D.new()
	exterior.position = Vector3(0, 5.2, 10.5)
	exterior.current = true
	truck.add_child(exterior)
	exterior.look_at(Vector3(0, 1.2, 0))
	cameras.append(exterior)
	var interior := Camera3D.new()
	interior.position = Vector3(0, 2.05, -0.95)
	interior.rotation_degrees = Vector3(-4, 0, 0)
	truck.add_child(interior)
	cameras.append(interior)
	var cinematic := Camera3D.new()
	cinematic.position = Vector3(7, 4.2, 7)
	truck.add_child(cinematic)
	cinematic.look_at(Vector3(0, 1.2, 0))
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
	telemetry.add_theme_font_size_override("font_size", 25)
	telemetry.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(telemetry)
	var hint := Label.new()
	hint.text = "W/↑ acelerar   S/↓ frenar   A-D girar   C cámaras"
	hint.position = Vector2(24, 62)
	hint.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hint)
	freight_label = Label.new()
	freight_label.position = Vector2(24, 104)
	freight_label.add_theme_font_size_override("font_size", 20)
	freight_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66))
	layer.add_child(freight_label)
	freight_status = Label.new()
	freight_status.position = Vector2(24, 136)
	freight_status.add_theme_font_size_override("font_size", 18)
	freight_status.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(freight_status)
	var next_job := Button.new()
	next_job.text = "OTRA OFERTA"
	next_job.position = Vector2(24, 180)
	next_job.size = Vector2(180, 58)
	next_job.pressed.connect(_on_next_freight)
	layer.add_child(next_job)
	var accept_job := Button.new()
	accept_job.text = "ACEPTAR CONTRATO"
	accept_job.position = Vector2(216, 180)
	accept_job.size = Vector2(220, 58)
	accept_job.pressed.connect(_on_accept_freight)
	layer.add_child(accept_job)
	_refresh_freight_ui()
	_make_drive_button(layer, "◀", "steer_left", Vector2(30, 520), Vector2(115, 95))
	_make_drive_button(layer, "▶", "steer_right", Vector2(155, 520), Vector2(115, 95))
	_make_drive_button(layer, "FRENAR", "brake", Vector2(680, 520), Vector2(150, 95))
	_make_drive_button(layer, "ACELERAR", "accelerate", Vector2(845, 520), Vector2(180, 95))
	var camera_button := Button.new()
	camera_button.text = "CÁMARA"
	camera_button.position = Vector2(1050, 22)
	camera_button.size = Vector2(180, 60)
	camera_button.pressed.connect(func(): _set_camera((camera_mode + 1) % cameras.size()))
	layer.add_child(camera_button)

func _make_drive_button(layer: CanvasLayer, caption: String, action_name: String, pos: Vector2, button_size: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.size = button_size
	button.add_theme_font_size_override("font_size", 22)
	button.button_down.connect(func(): Input.action_press(action_name))
	button.button_up.connect(func(): Input.action_release(action_name))
	layer.add_child(button)

func _on_next_freight() -> void:
	if freight.active:
		freight_status.text = "Termina el contrato actual antes de elegir otro."
		return
	freight.next_offer()
	_refresh_freight_ui()

func _on_accept_freight() -> void:
	if not freight.accept_offer():
		return
	freight_status.text = "CONTRATO ACEPTADO: conduce al patio de recogida."
	_refresh_freight_ui()

func _refresh_freight_ui() -> void:
	if not is_instance_valid(freight_label):
		return
	var offer: Dictionary = freight.current_offer if freight.active else freight.get_offer()
	var reward := roundi((650.0 + float(offer.get("distance_km", 0.0)) * 2.1) * float(offer.get("multiplier", 1.0)))
	freight_label.text = "%s | %s -> %s | PAGO: $%d" % [str(offer.get("cargo", "Carga")), str(offer.get("origin", "")), str(offer.get("destination", "")), reward]
	if is_instance_valid(pickup_marker):
		pickup_marker.visible = not freight.active or not freight.cargo_loaded
		pickup_marker.position.z = float(offer.get("pickup_z", -65.0))
	if is_instance_valid(delivery_marker):
		delivery_marker.visible = freight.active and freight.cargo_loaded
		delivery_marker.position.z = float(offer.get("delivery_z", -420.0))
	if freight.active:
		freight_status.text = "ESTADO: CARGA A BORDO" if freight.cargo_loaded else "ESTADO: DIRÍGETE A RECOGER LA CARGA"
	else:
		freight_status.text = "MERCADO DE CARGAS: acepta un contrato para comenzar."

func _update_freight_progress() -> void:
	if not freight.active or truck == null:
		return
	var offer: Dictionary = freight.current_offer
	var truck_xz := Vector2(truck.global_position.x, truck.global_position.z)
	if not freight.cargo_loaded:
		var pickup := Vector2(0.0, float(offer.get("pickup_z", -65.0)))
		if truck_xz.distance_to(pickup) < 13.0 and speed_kmh < 5.0:
			if freight.mark_loaded():
				cargo_visuals.load_cargo(offer)
				freight_status.text = "CARGA RECOGIDA: continúa hasta el destino."
				_refresh_freight_ui()
	else:
		var destination := Vector2(0.0, float(offer.get("delivery_z", -420.0)))
		if truck_xz.distance_to(destination) < 16.0 and speed_kmh < 8.0:
			var reward := freight.calculate_reward(0.0)
			GameData.earn(reward)
			cargo_visuals.clear_cargo()
			freight.finish()
			freight_status.text = "ENTREGA COMPLETADA: recibiste $%d." % reward
			pickup_marker.visible = true
			delivery_marker.visible = false

func _update_hud() -> void:
	if is_instance_valid(telemetry):
		telemetry.text = "ALEXOR TRUCK SIMULATOR   %03d km/h   COMBUSTIBLE %d%%" % [roundi(speed_kmh), roundi(fuel)]

func _load_progress() -> void:
	var saved := SaveManager.load_game()
	if not saved.is_empty():
		GameData.money = int(saved.get("money", GameData.money))
		GameData.fuel = float(saved.get("fuel", GameData.fuel))
		GameData.odometer_km = float(saved.get("odometer_km", 0.0))
	fuel = GameData.fuel

func _save_progress() -> void:
	GameData.fuel = fuel
	SaveManager.save_game({
		"money": GameData.money,
		"fuel": GameData.fuel,
		"odometer_km": GameData.odometer_km,
		"selected_truck": GameData.selected_truck
	})

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_progress()
