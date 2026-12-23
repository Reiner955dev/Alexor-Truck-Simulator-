extends RefCounted
class_name FreightMarket

const OFFERS := [
	{"cargo":"Madera aserrada","company":"North Pine Logistics","origin":"Seattle Depot","destination":"Portland","pickup_z":-65.0,"delivery_z":-420.0,"distance_km":280.0,"multiplier":1.25,"color":Color(0.48,0.27,0.12),"units":6},
	{"cargo":"Contenedores","company":"Pacific Freight","origin":"Tacoma Port","destination":"Olympia","pickup_z":-80.0,"delivery_z":-455.0,"distance_km":315.0,"multiplier":1.45,"color":Color(0.12,0.32,0.62),"units":4},
	{"cargo":"Materiales de construcción","company":"BuildWest Supply","origin":"Everett Yard","destination":"Vancouver","pickup_z":-55.0,"delivery_z":-390.0,"distance_km":245.0,"multiplier":1.15,"color":Color(0.72,0.48,0.16),"units":8}
]

var offer_index := 0
var active := false
var cargo_loaded := false
var current_offer: Dictionary = {}

func get_offer() -> Dictionary:
	return OFFERS[offer_index].duplicate(true)

func next_offer() -> Dictionary:
	if active:
		return current_offer.duplicate(true)
	offer_index = (offer_index + 1) % OFFERS.size()
	return get_offer()

func accept_offer() -> bool:
	if active:
		return false
	current_offer = get_offer()
	active = true
	cargo_loaded = false
	return true

func mark_loaded() -> bool:
	if not active or cargo_loaded:
		return false
	cargo_loaded = true
	return true

func calculate_reward(damage_ratio: float = 0.0) -> int:
	if not active or not cargo_loaded:
		return 0
	var base := 650.0 + float(current_offer.distance_km) * 2.1
	var condition := clampf(1.0 - damage_ratio, 0.0, 1.0)
	return roundi(base * float(current_offer.multiplier) * condition)

func finish() -> void:
	active = false
	cargo_loaded = false
	current_offer.clear()
