extends Node3D

const MAX_ENGINE_FORCE := 4200.0
const MAX_BRAKE_FORCE := 85.0
const MAX_STEER_ANGLE := 0.38
const FUEL_RATE := 0.00018
const FreightMarketScript = preload("res://scripts/systems/freight_market.gd")
const CargoVisualsScript = preload("res://scripts/systems/cargo_visuals.gd")
const CompanySystemScript = preload("res://scripts/systems/company_system.gd")
const CareerSystemScript = preload("res://scripts/systems/career_system.gd")
const RouteAdvisorScript = preload("res://scripts/systems/route_advisor.gd")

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
var world_map: Node
var company_system = CompanySystemScript.new()
var career_system = CareerSystemScript.new()
var profile_banner: Label
var gps_label: Label
var service_button: Button
var driver_fatigue := 0.0
var _autosave_elapsed := 0.0
var cloud_mission_id := ""
var cloud_delivery_submitted := false
var pending_cloud_economy_action := ""
var cloud_delivery_retry_timer := 0.0

func _ready() -> void:
	CloudBackend.auth_completed.connect(_on_cloud_auth_completed)
	CloudBackend.cloud_operation_completed.connect(_on_cloud_operation_completed)
	_setup_input_actions()
	_load_progress()
	_create_environment()
	_create_road()
	var roadside := preload("res://scripts/systems/roadside_generator.gd").new()
	add_child(roadside)
	_create_freight_markers()
	var traffic := preload("res://scripts/systems/traffic_spawner.gd").new()
	traffic.vehicle_count = 4
	traffic.road_width = 16.0
	traffic.spawn_length = 145.0
	add_child(traffic)
	_create_truck()
	_create_cameras()
	_create_hud()
	_set_camera(0)
	_show_profile_setup_if_needed()
	Engine.max_fps = 60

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
	driver_fatigue = clampf(driver_fatigue + distance_km * 0.35, 0.0, 100.0)
	fuel = maxf(0.0, fuel - throttle * FUEL_RATE * speed_mps * delta)
	GameData.fuel = fuel
	_update_hud()
	_update_freight_progress()
	_update_gps()
	cloud_delivery_retry_timer = maxf(0.0, cloud_delivery_retry_timer - delta)
	_autosave_elapsed += delta
	if _autosave_elapsed >= 60.0:
		_autosave_elapsed = 0.0
		_save_progress()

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
	sun.shadow_enabled = false
	sun.light_energy = 1.1
	add_child(sun)

func _create_road() -> void:
	world_map = preload("res://scripts/systems/us_world_generator.gd").new()
	world_map.name = "UnitedStatesWorld"
	add_child(world_map)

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
	profile_banner = Label.new()
	profile_banner.position = Vector2(24, 92)
	profile_banner.add_theme_font_size_override("font_size", 18)
	profile_banner.add_theme_color_override("font_color", Color(0.78, 0.9, 1.0))
	layer.add_child(profile_banner)
	_update_profile_banner()
	var hint := Label.new()
	hint.text = "W/↑ acelerar   S/↓ frenar   A-D girar   C cámaras"
	hint.position = Vector2(24, 62)
	hint.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hint)
	freight_label = Label.new()
	freight_label.position = Vector2(24, 128)
	freight_label.add_theme_font_size_override("font_size", 20)
	freight_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66))
	layer.add_child(freight_label)
	freight_status = Label.new()
	freight_status.position = Vector2(24, 160)
	gps_label = Label.new()
	gps_label.position = Vector2(500, 20)
	gps_label.custom_minimum_size = Vector2(460, 90)
	gps_label.add_theme_font_size_override("font_size", 18)
	gps_label.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	layer.add_child(gps_label)
	freight_status.add_theme_font_size_override("font_size", 18)
	freight_status.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(freight_status)
	var next_job := Button.new()
	next_job.text = "OTRA OFERTA"
	next_job.position = Vector2(24, 204)
	next_job.size = Vector2(180, 58)
	next_job.pressed.connect(_on_next_freight)
	layer.add_child(next_job)
	var accept_job := Button.new()
	accept_job.text = "ACEPTAR CONTRATO"
	accept_job.position = Vector2(216, 204)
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
	var company_button := Button.new()
	company_button.text = "EMPRESA"
	company_button.position = Vector2(1050, 92)
	company_button.size = Vector2(180, 54)
	company_button.pressed.connect(_open_company_panel)
	layer.add_child(company_button)
	service_button = Button.new()
	service_button.text = "SERVICIO"
	service_button.position = Vector2(1050, 154)
	service_button.size = Vector2(180, 54)
	service_button.disabled = true
	service_button.pressed.connect(_on_service_stop)
	layer.add_child(service_button)
	var account_button := Button.new()
	account_button.text = "CUENTA / NUBE"
	account_button.position = Vector2(1050, 216)
	account_button.size = Vector2(180, 54)
	account_button.pressed.connect(_open_account_panel)
	layer.add_child(account_button)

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
	if CloudBackend.is_authenticated():
		var offer_keys := ["lumber_seattle_portland", "container_tacoma_olympia", "materials_everett_vancouver"]
		pending_cloud_economy_action = "start_delivery"
		CloudBackend.request_economy_action(str(ProfileManager.get_active_profile().get("id", "")), "start_delivery", {"offer_key": offer_keys[freight.offer_index]}, _make_request_uuid())
		freight_status.text = "VALIDANDO CONTRATO CON EL SERVIDOR..."
	else:
		freight_status.text = "CONTRATO LOCAL: inicia sesión para usar recompensas verificadas en la nube."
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
			if CloudBackend.is_authenticated():
				if cloud_mission_id.is_empty() or cloud_delivery_submitted or cloud_delivery_retry_timer > 0.0:
					return
				cloud_delivery_submitted = true
				pending_cloud_economy_action = "complete_delivery"
				CloudBackend.request_economy_action(str(ProfileManager.get_active_profile().get("id", "")), "complete_delivery", {"mission_id": cloud_mission_id}, _make_request_uuid())
				freight_status.text = "ENTREGA ENVIADA PARA VALIDACIÓN DEL SERVIDOR..."
			else:
				var reward := freight.calculate_reward(0.0)
				GameData.earn(reward)
				var active_profile := ProfileManager.get_active_profile()
				var progressed := career_system.award_delivery(active_profile, float(offer.get("distance_km", 0.0)))
				ProfileManager.update_active_profile({"money": GameData.money, "experience": progressed.get("experience", 0), "level": progressed.get("level", 1), "skill_points": progressed.get("skill_points", 0)})
				_update_profile_banner()
				cargo_visuals.clear_cargo()
				freight.finish()
				freight_status.text = "ENTREGA LOCAL COMPLETADA: recibiste $%d." % reward
				pickup_marker.visible = true
				delivery_marker.visible = false

func _update_hud() -> void:
	if is_instance_valid(telemetry):
		telemetry.text = "ALEXOR TRUCK SIMULATOR   %03d km/h   COMBUSTIBLE %d%%" % [roundi(speed_kmh), roundi(fuel)]

func _update_gps() -> void:
	if not is_instance_valid(gps_label) or truck == null:
		return
	if not freight.active:
		gps_label.text = "GPS  |  SIN DESTINO ACTIVO\nFATIGA DEL CONDUCTOR: %d%%" % roundi(driver_fatigue)
		_update_service_availability()
		return
	var offer: Dictionary = freight.current_offer
	var target_z := float(offer.get("pickup_z", -65.0))
	var target_name := str(offer.get("origin", "PATIO DE CARGA"))
	if freight.cargo_loaded:
		target_z = float(offer.get("delivery_z", -420.0))
		target_name = str(offer.get("destination", "DESTINO"))
	var target := Vector3(0.0, truck.global_position.y, target_z)
	var guidance: Dictionary = RouteAdvisorScript.calculate(truck.global_position, target, speed_kmh)
	gps_label.text = "GPS  |  %s\n%s  |  %.1f km  |  ETA %.0f min\nFATIGA: %d%%" % [
		target_name,
		str(guidance.get("instruction", "CONTINÚA")),
		float(guidance.get("distance_km", 0.0)),
		float(guidance.get("eta_minutes", 0.0)),
		roundi(driver_fatigue)
	]
	_update_service_availability()

func _update_service_availability() -> void:
	if not is_instance_valid(service_button) or truck == null:
		return
	var near_station := false
	for station_z in [-820.0, -1980.0, -3150.0]:
		if absf(truck.global_position.z - station_z) < 22.0 and absf(truck.global_position.x) < 42.0:
			near_station = true
			break
	service_button.disabled = not near_station or speed_kmh > 3.0
	service_button.text = "SERVICIO DISPONIBLE" if not service_button.disabled else "SERVICIO"

func _on_service_stop() -> void:
	if truck == null or speed_kmh > 3.0:
		return
	var near_station := false
	for station_z in [-820.0, -1980.0, -3150.0]:
		if absf(truck.global_position.z - station_z) < 22.0 and absf(truck.global_position.x) < 42.0:
			near_station = true
			break
	if not near_station:
		return
	var quantity := 100.0 - fuel
	if quantity > 0.1:
		if CloudBackend.is_authenticated():
			pending_cloud_economy_action = "refuel"
			CloudBackend.request_economy_action(str(ProfileManager.get_active_profile().get("id", "")), "refuel", {"liters": quantity}, _make_request_uuid())
			freight_status.text = "REPOSTAJE ENVIADO AL SERVIDOR..."
		else:
			if not GameData.refuel(quantity, 1.2):
				freight_status.text = "SALDO INSUFICIENTE PARA REPOSTAR."
				return
			fuel = GameData.fuel
	driver_fatigue = 0.0
	ProfileManager.update_active_profile({"fuel": fuel, "money": GameData.money})
	if quantity <= 0.1:
		freight_status.text = "DESCANSO COMPLETADO."
	_update_hud()

func _open_account_panel() -> void:
	if get_node_or_null("AccountLayer") != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "AccountLayer"
	layer.layer = 18
	add_child(layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-220, -150)
	panel.custom_minimum_size = Vector2(440, 300)
	layer.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var title := Label.new()
	title.text = "CUENTA ALEXOR CLOUD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	layout.add_child(title)
	var email := LineEdit.new()
	email.placeholder_text = "Correo electrónico"
	layout.add_child(email)
	var password := LineEdit.new()
	password.placeholder_text = "Contraseña (mínimo 10 caracteres)"
	password.secret = true
	layout.add_child(password)
	var signup := Button.new()
	signup.text = "CREAR CUENTA"
	signup.pressed.connect(func(): CloudBackend.sign_up(email.text, password.text))
	layout.add_child(signup)
	var signin := Button.new()
	signin.text = "INICIAR SESIÓN"
	signin.pressed.connect(func(): CloudBackend.sign_in(email.text, password.text))
	layout.add_child(signin)
	var close := Button.new()
	close.text = "CERRAR"
	close.pressed.connect(layer.queue_free)
	layout.add_child(close)

func _on_cloud_auth_completed(success: bool, message: String) -> void:
	if is_instance_valid(freight_status):
		freight_status.text = message
	if success:
		var profile := ProfileManager.get_active_profile()
		if not profile.is_empty():
			CloudBackend.create_cloud_profile(profile)

func _on_cloud_operation_completed(kind: String, success: bool, data: Dictionary) -> void:
	if not is_instance_valid(freight_status):
		return
	if not success:
		freight_status.text = "NUBE (%s): %s" % [kind, str(data.get("error", data.get("message", "falló")))]
		if kind == "economy":
			if pending_cloud_economy_action == "start_delivery":
				freight.finish()
				cloud_mission_id = ""
				cloud_delivery_submitted = false
			elif pending_cloud_economy_action == "complete_delivery":
				cloud_delivery_submitted = false
				cloud_delivery_retry_timer = 15.0
				if str(data.get("error", "")) in ["mission_expired", "mission_not_active", "mission_not_found"]:
					freight.finish()
					cloud_mission_id = ""
					cloud_delivery_retry_timer = 0.0
			pending_cloud_economy_action = ""
		return
	if kind == "create_cloud_profile":
		freight_status.text = "PERFIL SINCRONIZADO CON ALEXOR CLOUD."
		var cloud_profile: Dictionary = data.get("profile", {})
		var local_id := str(cloud_profile.get("local_profile_id", ""))
		if not local_id.is_empty():
			GameData.money = int(cloud_profile.get("money", GameData.money))
			GameData.selected_truck = str(cloud_profile.get("preferred_truck", "alexor_daycab"))
			fuel = float(cloud_profile.get("fuel_level", GameData.fuel))
			GameData.fuel = fuel
			ProfileManager.update_active_profile({
				"money": GameData.money,
				"fuel": fuel,
				"xp": int(cloud_profile.get("xp", 0)),
				"experience": int(cloud_profile.get("xp", 0)),
				"level": int(cloud_profile.get("level", 1)),
				"truck_id": GameData.selected_truck
			})
			CloudBackend.load_cloud_game(local_id)
	elif kind == "load":
		if bool(data.get("found", false)):
			var save_data: Dictionary = data.get("save_data", {})
			var truck_state: Dictionary = save_data.get("truck_state", {})
			GameData.selected_truck = str(truck_state.get("truck_id", GameData.selected_truck))
			camera_mode = clampi(int(truck_state.get("camera_mode", camera_mode)), 0, 2)
			_set_camera(camera_mode)
			freight_status.text = "PARTIDA RECUPERADA DE LA NUBE."
		else:
			freight_status.text = "PERFIL CLOUD LISTO. AÚN NO HAY PARTIDA EN LA NUBE."
	elif kind == "save":
		freight_status.text = "PARTIDA RESPALDADA EN ALEXOR CLOUD."
	elif kind == "economy":
		var action := str(data.get("action", pending_cloud_economy_action))
		var changes := {"money": int(data.get("balance", GameData.money))}
		if data.has("company"):
			changes["company"] = data["company"]
		if action == "complete_delivery":
			changes["xp"] = int(data.get("xp", 0))
			changes["experience"] = int(data.get("xp", 0))
			changes["level"] = int(data.get("level", 1))
			cloud_mission_id = ""
			cloud_delivery_submitted = false
			cloud_delivery_retry_timer = 0.0
			cargo_visuals.clear_cargo()
			freight.finish()
			pickup_marker.visible = true
			delivery_marker.visible = false
			freight_status.text = "ENTREGA VALIDADA: +$%d Y EXPERIENCIA." % int(data.get("reward", 0))
		elif action == "start_delivery":
			cloud_mission_id = str(data.get("mission_id", ""))
			cloud_delivery_submitted = false
			freight_status.text = "CONTRATO AUTORIZADO POR ALEXOR CLOUD."
		else:
			freight_status.text = "OPERACIÓN VALIDADA POR EL SERVIDOR."
		if action == "refuel":
			fuel = float(data.get("fuel_level", fuel))
			GameData.fuel = fuel
			changes["fuel"] = fuel
		ProfileManager.update_active_profile(changes)
		GameData.money = int(data.get("balance", GameData.money))
		_update_profile_banner()
		pending_cloud_economy_action = ""

func _make_request_uuid() -> String:
	var hex := Crypto.new().generate_random_bytes(16).hex_encode()
	return "%s-%s-%s-%s-%s" % [hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4), hex.substr(16, 4), hex.substr(20, 12)]

func _open_company_panel() -> void:
	if get_node_or_null("CompanyLayer") != null:
		return
	var profile := ProfileManager.get_active_profile()
	if profile.is_empty():
		return
	var layer := CanvasLayer.new()
	layer.name = "CompanyLayer"
	layer.layer = 15
	add_child(layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-230, -250)
	panel.custom_minimum_size = Vector2(460, 500)
	layer.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)
	var summary := Label.new()
	summary.name = "CompanySummary"
	summary.add_theme_font_size_override("font_size", 19)
	layout.add_child(summary)
	_refresh_company_summary(summary)
	var driver_name := LineEdit.new()
	driver_name.text = "Conductor nuevo"
	driver_name.placeholder_text = "Nombre del conductor"
	layout.add_child(driver_name)
	var hire := Button.new()
	hire.text = "CONTRATAR CONDUCTOR  ($5,000)"
	hire.pressed.connect(_company_hire_driver.bind(driver_name, summary))
	layout.add_child(hire)
	var garage := Button.new()
	garage.text = "COMPRAR GARAJE EN PORTLAND  ($150,000)"
	garage.pressed.connect(_company_buy_garage.bind(summary))
	layout.add_child(garage)
	var truck_buy := Button.new()
	truck_buy.text = "COMPRAR LONG HAUL 6x4  ($78,000)"
	truck_buy.pressed.connect(_company_buy_truck.bind(summary))
	layout.add_child(truck_buy)
	var close := Button.new()
	close.text = "CERRAR"
	close.pressed.connect(layer.queue_free)
	layout.add_child(close)

func _refresh_company_summary(label: Label) -> void:
	var profile := ProfileManager.get_active_profile()
	var summary := company_system.get_summary(profile)
	label.text = "EMPRESA: %s\nSALDO: $%d\nGARAJES: %d   CAMIONES: %d   CONDUCTORES: %d\nNIVEL DE CONDUCTOR: %d   XP: %d" % [
		str(profile.get("company_name", "Empresa")),
		int(profile.get("money", GameData.money)),
		int(summary.get("garages", 1)),
		int(summary.get("trucks", 1)),
		int(summary.get("drivers", 0)),
		int(profile.get("level", 1)),
		int(profile.get("experience", 0))
	]

func _apply_company_result(result: Dictionary, summary: Label) -> void:
	if not bool(result.get("ok", false)):
		summary.text = str(result.get("message", "No se pudo completar la operación."))
		return
	var updated: Dictionary = result.get("profile", {})
	if not updated.is_empty():
		ProfileManager.update_active_profile(updated)
		GameData.money = int(updated.get("money", GameData.money))
	_refresh_company_summary(summary)
	freight_status.text = str(result.get("message", "Operación completada."))

func _company_hire_driver(driver_name: LineEdit, summary: Label) -> void:
	var profile := ProfileManager.get_active_profile()
	if CloudBackend.is_authenticated():
		CloudBackend.request_economy_action(str(profile.get("id", "")), "hire_driver", {"driver_name": driver_name.text}, _make_request_uuid())
		summary.text = "SOLICITUD ENVIADA AL SERVIDOR..."
	else:
		_apply_company_result(company_system.hire_driver(profile, driver_name.text), summary)

func _company_buy_garage(summary: Label) -> void:
	var profile := ProfileManager.get_active_profile()
	if CloudBackend.is_authenticated():
		CloudBackend.request_economy_action(str(profile.get("id", "")), "buy_garage", {"city": "Portland"}, _make_request_uuid())
		summary.text = "SOLICITUD ENVIADA AL SERVIDOR..."
	else:
		_apply_company_result(company_system.buy_garage(profile, "Portland"), summary)

func _company_buy_truck(summary: Label) -> void:
	var profile := ProfileManager.get_active_profile()
	if CloudBackend.is_authenticated():
		CloudBackend.request_economy_action(str(profile.get("id", "")), "buy_truck", {"truck_id": "long_haul"}, _make_request_uuid())
		summary.text = "SOLICITUD ENVIADA AL SERVIDOR..."
	else:
		_apply_company_result(company_system.buy_truck(profile, "long_haul"), summary)

func _show_profile_setup_if_needed() -> void:
	if ProfileManager.has_profiles():
		var active := ProfileManager.get_active_profile()
		if active.is_empty():
			var first_id := str(ProfileManager.profiles[0].get("id", ""))
			ProfileManager.set_active_profile(first_id)
		_apply_active_profile()
		return
	_create_profile_setup()

func _create_profile_setup() -> void:
	if get_node_or_null("ProfileSetupLayer") != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "ProfileSetupLayer"
	layer.layer = 20
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.04, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-235, -300)
	panel.custom_minimum_size = Vector2(470, 600)
	layer.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "ALEXOR  |  NUEVA CARRERA"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	layout.add_child(heading)
	var intro := Label.new()
	intro.text = "Crea el perfil de tu conductor y tu empresa."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(intro)
	var existing := OptionButton.new()
	existing.name = "ExistingProfiles"
	existing.add_item("Crear un perfil nuevo")
	for profile in ProfileManager.profiles:
		existing.add_item("%s — %s" % [str(profile.get("driver_name", "Conductor")), str(profile.get("company_name", "Empresa"))])
		existing.set_item_metadata(existing.item_count - 1, str(profile.get("id", "")))
	layout.add_child(existing)
	var driver_name := LineEdit.new()
	driver_name.placeholder_text = "Nombre del conductor"
	driver_name.text = "Alexor Driver"
	layout.add_child(driver_name)
	var gender := OptionButton.new()
	gender.add_item("Hombre")
	gender.add_item("Mujer")
	gender.add_item("Sin especificar")
	layout.add_child(_labeled_control("Personaje", gender))
	var avatar := OptionButton.new()
	for avatar_name in ["Clásico", "Ruta", "Urbano", "Montaña", "Profesional", "Aventura"]:
		avatar.add_item(avatar_name)
	layout.add_child(_labeled_control("Avatar", avatar))
	var company := LineEdit.new()
	company.placeholder_text = "Nombre de la empresa"
	company.text = "Alexor Transport"
	layout.add_child(company)
	var logo := OptionButton.new()
	for logo_name in ["ALEXOR", "Águila", "Estrella", "Montaña", "Rayo"]:
		logo.add_item(logo_name)
	layout.add_child(_labeled_control("Logotipo", logo))
	var truck_choice := OptionButton.new()
	truck_choice.add_item("Alexor Day Cab (camión inicial)")

	layout.add_child(_labeled_control("Camión preferido", truck_choice))
	var enter := Button.new()
	enter.text = "ENTRAR CON PERFIL SELECCIONADO"
	enter.custom_minimum_size = Vector2(0, 48)
	enter.pressed.connect(_on_profile_selected.bind(existing, layer))
	layout.add_child(enter)
	var create := Button.new()
	create.text = "CREAR NUEVO PERFIL"
	create.custom_minimum_size = Vector2(0, 48)
	create.pressed.connect(_on_profile_create.bind(driver_name, gender, avatar, company, logo, truck_choice, layer))
	layout.add_child(create)
	if truck != null:
		truck.freeze = true

func _labeled_control(caption: String, control: Control) -> Control:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size.x = 125
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row

func _on_profile_selected(existing: OptionButton, layer: CanvasLayer) -> void:
	var index := existing.selected
	if index <= 0:
		return
	var profile_id := str(existing.get_item_metadata(index))
	if ProfileManager.set_active_profile(profile_id):
		_apply_active_profile()
		layer.queue_free()
		if truck != null:
			truck.freeze = false

func _on_profile_create(driver_name: LineEdit, gender: OptionButton, avatar: OptionButton, company: LineEdit, logo: OptionButton, truck_choice: OptionButton, layer: CanvasLayer) -> void:
	var truck_ids := ["alexor_daycab", "long_haul", "heavy_duty"]
	var gender_values := ["Hombre", "Mujer", "Sin especificar"]
	var profile := ProfileManager.create_profile(
		driver_name.text,
		gender_values[gender.selected],
		avatar.selected,
		company.text,
		logo.get_item_text(logo.selected),
		truck_ids[truck_choice.selected]
	)
	if profile.is_empty():
		driver_name.placeholder_text = "Escribe un nombre válido"
		company.placeholder_text = "Escribe el nombre de la empresa"
		return
	_apply_active_profile()
	if CloudBackend.is_authenticated():
		CloudBackend.create_cloud_profile(profile)
	layer.queue_free()
	if truck != null:
		truck.freeze = false

func _apply_active_profile() -> void:
	var profile := ProfileManager.get_active_profile()
	if profile.is_empty():
		return
	GameData.money = int(profile.get("money", GameData.money))
	GameData.fuel = float(profile.get("fuel", GameData.fuel))
	GameData.odometer_km = float(profile.get("odometer_km", GameData.odometer_km))
	GameData.selected_truck = str(profile.get("truck_id", GameData.selected_truck))
	fuel = GameData.fuel
	_update_profile_banner()

func _update_profile_banner() -> void:
	if not is_instance_valid(profile_banner):
		return
	var profile := ProfileManager.get_active_profile()
	if profile.is_empty():
		profile_banner.text = "PERFIL: sin seleccionar"
	else:
		profile_banner.text = "%s  |  %s  |  NIVEL %d" % [str(profile.get("driver_name", "Conductor")), str(profile.get("company_name", "Empresa")), int(profile.get("level", 1))]

func _load_progress() -> void:
	var saved := SaveManager.load_game()
	if not saved.is_empty():
		GameData.money = int(saved.get("money", GameData.money))
		GameData.fuel = float(saved.get("fuel", GameData.fuel))
		GameData.odometer_km = float(saved.get("odometer_km", 0.0))
	fuel = GameData.fuel

func _save_progress() -> void:
	GameData.fuel = fuel
	ProfileManager.update_active_profile({
		"money": GameData.money,
		"fuel": GameData.fuel,
		"odometer_km": GameData.odometer_km,
		"truck_id": GameData.selected_truck
	})
	SaveManager.save_game({
		"money": GameData.money,
		"fuel": GameData.fuel,
		"odometer_km": GameData.odometer_km,
		"selected_truck": GameData.selected_truck
	})
	if CloudBackend.is_authenticated():
		var active := ProfileManager.get_active_profile()
		CloudBackend.save_cloud_game(active, {
			"truck_state": {"truck_id": GameData.selected_truck, "camera_mode": camera_mode},
			"route_state": {"route_id": "starter_route", "checkpoint": 0},
			"playtime_seconds": 0,
			"ui_preferences": {"language": "es"}
		})

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_progress()
