extends Node
class_name ProfileManager

signal active_profile_changed(profile: Dictionary)

const PROFILE_PATH := "user://alexor_profiles.json"
var profiles: Array[Dictionary] = []
var active_profile_id := ""

func _ready() -> void:
	load_profiles()

func load_profiles() -> void:
	profiles.clear()
	if not FileAccess.file_exists(PROFILE_PATH):
		return
	var file := FileAccess.open(PROFILE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary and parsed.get("profiles", []) is Array:
		for item in parsed["profiles"]:
			if item is Dictionary:
				profiles.append(item.duplicate(true))
	active_profile_id = str(parsed.get("active_profile_id", ""))

func save_profiles() -> bool:
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo guardar la lista de perfiles.")
		return false
	file.store_string(JSON.stringify({
		"profiles": profiles,
		"active_profile_id": active_profile_id
	}, "\t"))
	file.close()
	return true

func create_profile(driver_name: String, character_gender: String, avatar_id: int, company_name: String, company_logo: String, truck_id: String) -> Dictionary:
	var clean_name := driver_name.strip_edges()
	var clean_company := company_name.strip_edges()
	if clean_name.is_empty() or clean_company.is_empty():
		return {}
	var profile_id := str(Time.get_unix_time_from_system()) + "_" + str(profiles.size())
	var profile := {
		"id": profile_id,
		"driver_name": clean_name,
		"character_gender": character_gender,
		"avatar_id": clampi(avatar_id, 0, 5),
		"company_name": clean_company,
		"company_logo": company_logo,
		"truck_id": truck_id,
		"created_at": Time.get_unix_time_from_system(),
		"level": 1,
		"experience": 0,
		"money": 25000,
		"odometer_km": 0.0,
		"fuel": 100.0
	}
	profiles.append(profile)
	active_profile_id = profile_id
	save_profiles()
	active_profile_changed.emit(profile.duplicate(true))
	return profile.duplicate(true)

func set_active_profile(profile_id: String) -> bool:
	for profile in profiles:
		if str(profile.get("id", "")) == profile_id:
			active_profile_id = profile_id
			save_profiles()
			active_profile_changed.emit(profile.duplicate(true))
			return true
	return false

func get_active_profile() -> Dictionary:
	for profile in profiles:
		if str(profile.get("id", "")) == active_profile_id:
			return profile.duplicate(true)
	return {}

func update_active_profile(changes: Dictionary) -> void:
	for index in range(profiles.size()):
		if str(profiles[index].get("id", "")) == active_profile_id:
			for key in changes:
				profiles[index][key] = changes[key]
			save_profiles()
			active_profile_changed.emit(profiles[index].duplicate(true))
			return

func has_profiles() -> bool:
	return not profiles.is_empty()
