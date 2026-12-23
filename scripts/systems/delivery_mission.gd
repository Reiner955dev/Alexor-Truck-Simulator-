extends Node
class_name DeliveryMission

signal mission_started(origin: String, destination: String)
signal mission_completed(reward: int)

var active := false
var origin := ""
var destination := ""
var distance_km := 0.0
var cargo_multiplier := 1.0

func start(from_city: String, to_city: String, distance: float, multiplier: float = 1.0) -> bool:
	if active or distance <= 0.0 or from_city.is_empty() or to_city.is_empty():
		return false
	origin = from_city
	destination = to_city
	distance_km = distance
	cargo_multiplier = maxf(0.1, multiplier)
	active = true
	mission_started.emit(origin, destination)
	return true

func complete(damage_ratio: float = 0.0) -> int:
	if not active:
		return 0
	var economy := Economy.new()
	var reward := economy.calculate_delivery_reward(distance_km, cargo_multiplier, damage_ratio)
	active = false
	mission_completed.emit(reward)
	return reward

func cancel() -> void:
	active = false
