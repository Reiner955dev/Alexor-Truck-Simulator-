extends Node
class_name Economy

const DELIVERY_BASE := 850

func calculate_delivery_reward(distance_km: float, cargo_multiplier: float = 1.0, damage_ratio: float = 0.0) -> int:
	var gross := DELIVERY_BASE + maxf(0.0, distance_km) * 18.0
	var condition := clampf(1.0 - damage_ratio, 0.0, 1.0)
	return roundi(gross * maxf(0.1, cargo_multiplier) * condition)

func calculate_fuel_cost(liters: float, price_per_liter: float) -> int:
	return ceili(maxf(0.0, liters) * maxf(0.0, price_per_liter))
