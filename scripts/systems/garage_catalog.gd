extends RefCounted
class_name GarageCatalog

const TRUCKS := {
	"alexor_daycab": {"name": "Alexor Day Cab", "price": 0, "power": 420, "max_speed": 105},
	"long_haul": {"name": "Long Haul 6x4", "price": 78000, "power": 500, "max_speed": 115},
	"heavy_duty": {"name": "Heavy Duty", "price": 112000, "power": 600, "max_speed": 95}
}

static func get_truck(truck_id: String) -> Dictionary:
	return TRUCKS.get(truck_id, TRUCKS["alexor_daycab"]).duplicate(true)

static func can_purchase(truck_id: String, balance: int) -> bool:
	if not TRUCKS.has(truck_id):
		return false
	return balance >= int(TRUCKS[truck_id]["price"])
