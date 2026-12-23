extends Node
class_name GameState

signal money_changed(value: int)
signal fuel_changed(value: float)

var money: int = 25000
var fuel: float = 100.0
var odometer_km: float = 0.0
var selected_truck: String = "alexor_daycab"

func spend(amount: int) -> bool:
	if amount < 0 or money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	return true

func earn(amount: int) -> void:
	money += maxi(0, amount)
	money_changed.emit(money)

func consume_fuel(amount: float) -> void:
	fuel = clampf(fuel - maxf(0.0, amount), 0.0, 100.0)
	fuel_changed.emit(fuel)

func refuel(amount: float, price_per_unit: float = 1.2) -> bool:
	var quantity := clampf(amount, 0.0, 100.0 - fuel)
	var cost := ceili(quantity * price_per_unit)
	if spend(cost):
		fuel += quantity
		fuel_changed.emit(fuel)
		return true
	return false
