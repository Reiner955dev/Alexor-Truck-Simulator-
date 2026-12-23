extends Node

signal auth_completed(success: bool, message: String)
signal cloud_operation_completed(kind: String, success: bool, data: Dictionary)

const PROJECT_URL := "https://ftqbpbqqqyquyufecvpu.supabase.co"
const PUBLISHABLE_KEY := "sb_publishable__KZhGIglhuO2gCAVfblnxQ_enYssLp4"
const FUNCTION_SAVE := PROJECT_URL + "/functions/v1/game-save"
const FUNCTION_ECONOMY := PROJECT_URL + "/functions/v1/game-economy"

var access_token := ""
var user_id := ""
var cloud_profile_ids: Dictionary = {}
var _http: HTTPRequest
var _busy := false
var _pending_kind := ""

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 25.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)

func is_authenticated() -> bool:
	return not access_token.is_empty() and not user_id.is_empty()

func sign_up(email: String, password: String) -> void:
	if not _valid_credentials(email, password):
		auth_completed.emit(false, "Revisa el correo y usa una contraseña de al menos 10 caracteres.")
		return
	_send("/auth/v1/signup", HTTPClient.METHOD_POST,
		{"email": email.strip_edges(), "password": password}, "auth_signup", false)

func sign_in(email: String, password: String) -> void:
	if not _valid_credentials(email, password):
		auth_completed.emit(false, "Credenciales no válidas.")
		return
	_send("/auth/v1/token?grant_type=password", HTTPClient.METHOD_POST,
		{"email": email.strip_edges(), "password": password}, "auth_signin", false)

func sign_out() -> void:
	access_token = ""
	user_id = ""
	cloud_profile_ids.clear()
	auth_completed.emit(true, "Sesión cerrada en este dispositivo.")

func create_cloud_profile(profile: Dictionary) -> void:
	if not is_authenticated():
		return
	var local_id := str(profile.get("id", ""))
	if local_id.is_empty():
		return
	var gender := str(profile.get("character_gender", "Sin especificar"))
	if not ["Hombre", "Mujer", "Sin especificar"].has(gender):
		gender = "Sin especificar"
	var body := {
		"action": "create_profile",
		"local_profile_id": local_id,
		"driver_name": str(profile.get("driver_name", "Conductor")),
		"gender": gender,
		"company_name": str(profile.get("company_name", "Empresa")),
		"preferred_truck": str(profile.get("truck_id", "alexor_daycab"))
	}
	_send(FUNCTION_SAVE, HTTPClient.METHOD_POST, body, "create_cloud_profile", true, true)

func save_cloud_game(profile: Dictionary, save_data: Dictionary) -> void:
	var local_id := str(profile.get("id", ""))
	var cloud_id := str(cloud_profile_ids.get(local_id, ""))
	if not is_authenticated() or cloud_id.is_empty():
		cloud_operation_completed.emit("save", false, {"error": "cloud_profile_not_ready"})
		return
	_send(FUNCTION_SAVE, HTTPClient.METHOD_POST,
		{"action": "save", "profile_id": cloud_id, "save_data": save_data}, "save", true, true)

func load_cloud_game(local_profile_id: String) -> void:
	var cloud_id := str(cloud_profile_ids.get(local_profile_id, ""))
	if not is_authenticated() or cloud_id.is_empty():
		cloud_operation_completed.emit("load", false, {"error": "cloud_profile_not_ready"})
		return
	_send(FUNCTION_SAVE, HTTPClient.METHOD_POST,
		{"action": "load", "profile_id": cloud_id}, "load", true, true)

func request_economy_action(local_profile_id: String, action: String, payload: Dictionary, request_id: String) -> void:
	var cloud_id := str(cloud_profile_ids.get(local_profile_id, ""))
	if not is_authenticated() or cloud_id.is_empty():
		cloud_operation_completed.emit("economy", false, {"error": "cloud_profile_not_ready"})
		return
	if not ["buy_truck", "hire_driver", "buy_garage", "refuel", "start_delivery", "complete_delivery"].has(action):
		cloud_operation_completed.emit("economy", false, {"error": "unsupported_action"})
		return
	_send(FUNCTION_ECONOMY, HTTPClient.METHOD_POST, {
		"profile_id": cloud_id,
		"request_id": request_id,
		"action": action,
		"payload": payload
	}, "economy", true, true)

func _valid_credentials(email: String, password: String) -> bool:
	return email.strip_edges().contains("@") and password.length() >= 10 and password.length() <= 128

func _send(path_or_url: String, method: int, body: Dictionary, kind: String,
		needs_auth: bool, is_full_url: bool = false) -> void:
	if _busy:
		cloud_operation_completed.emit(kind, false, {"error": "request_in_progress"})
		return
	_busy = true
	_pending_kind = kind
	var url := path_or_url if is_full_url else PROJECT_URL + path_or_url
	var headers := PackedStringArray([
		"apikey: " + PUBLISHABLE_KEY,
		"Content-Type: application/json",
		"Accept: application/json"
	])
	if needs_auth:
		if not is_authenticated():
			_busy = false
			cloud_operation_completed.emit(kind, false, {"error": "authentication_required"})
			return
		headers.append("Authorization: Bearer " + access_token)
	var err := _http.request(url, headers, method, JSON.stringify(body))
	if err != OK:
		_busy = false
		cloud_operation_completed.emit(kind, false, {"error": "request_start_failed", "code": err})

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, response_body: PackedByteArray) -> void:
	var kind := _pending_kind
	_busy = false
	_pending_kind = ""
	var parsed: Variant = JSON.parse_string(response_body.get_string_from_utf8())
	var data: Dictionary = parsed if parsed is Dictionary else {}
	var success := result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300

	if kind == "auth_signup" or kind == "auth_signin":
		if success:
			var session: Dictionary = data.get("session", data)
			access_token = str(session.get("access_token", ""))
			var user: Dictionary = data.get("user", {})
			if user.is_empty():
				user = session.get("user", {})
			user_id = str(user.get("id", ""))
			if not is_authenticated():
				auth_completed.emit(false, "Cuenta creada. Si el proyecto requiere confirmar el correo, revisa tu bandeja y luego inicia sesión.")
				return
			auth_completed.emit(true, "Sesión iniciada correctamente.")
		else:
			auth_completed.emit(false, str(data.get("msg", data.get("error_description", data.get("message", "No se pudo autenticar.")))))
		return

	if kind == "create_cloud_profile" and success:
		var profile: Dictionary = data.get("profile", {})
		var local_id := str(profile.get("local_profile_id", ""))
		var cloud_id := str(profile.get("id", ""))
		if not local_id.is_empty() and not cloud_id.is_empty():
			cloud_profile_ids[local_id] = cloud_id
	cloud_operation_completed.emit(kind, success, data)
