extends RefCounted
class_name CompanySystem

const DRIVER_HIRE_COST := 5000
const GARAGE_COST := 150000

func ensure_company(profile: Dictionary) -> Dictionary:
	var company: Dictionary = profile.get("company", {}).duplicate(true)
	if company.is_empty():
		company = {
			"garages": [{"city": "Seattle", "slots": 3}],
			"owned_trucks": [str(profile.get("truck_id", "alexor_daycab"))],
			"drivers": [],
			"company_level": 1
		}
	return company

func hire_driver(profile: Dictionary, driver_name: String) -> Dictionary:
	var result := profile.duplicate(true)
	var name := driver_name.strip_edges()
	if name.is_empty():
		return {"ok": false, "message": "Escribe un nombre para el conductor."}
	var company := ensure_company(result)
	if int(result.get("money", 0)) < DRIVER_HIRE_COST:
		return {"ok": false, "message": "No hay suficiente saldo para contratar."}
	var drivers: Array = company.get("drivers", [])
	drivers.append({
		"id": "driver_%d" % Time.get_unix_time_from_system(),
		"name": name,
		"level": 1,
		"experience": 0,
		"assigned_truck": "",
		"status": "Disponible"
	})
	company["drivers"] = drivers
	result["company"] = company
	result["money"] = int(result.get("money", 0)) - DRIVER_HIRE_COST
	return {"ok": true, "message": "Conductor contratado.", "profile": result}

func buy_garage(profile: Dictionary, city: String) -> Dictionary:
	var result := profile.duplicate(true)
	var company := ensure_company(result)
	if int(result.get("money", 0)) < GARAGE_COST:
		return {"ok": false, "message": "No hay saldo suficiente para comprar un garaje."}
	var garages: Array = company.get("garages", [])
	for garage in garages:
		if str(garage.get("city", "")).to_lower() == city.strip_edges().to_lower():
			return {"ok": false, "message": "Ya tienes un garaje en esa ciudad."}
	garages.append({"city": city.strip_edges(), "slots": 3})
	company["garages"] = garages
	result["company"] = company
	result["money"] = int(result.get("money", 0)) - GARAGE_COST
	return {"ok": true, "message": "Nuevo garaje adquirido.", "profile": result}

func buy_truck(profile: Dictionary, truck_id: String) -> Dictionary:
	var result := profile.duplicate(true)
	var catalog := preload("res://scripts/systems/garage_catalog.gd")
	var truck_data: Dictionary = catalog.get_truck(truck_id)
	var price := int(truck_data.get("price", 0))
	if price <= 0:
		return {"ok": false, "message": "Ese camión ya es el vehículo inicial."}
	if int(result.get("money", 0)) < price:
		return {"ok": false, "message": "No hay saldo suficiente para comprar ese camión."}
	var company := ensure_company(result)
	var trucks: Array = company.get("owned_trucks", [])
	trucks.append(truck_id)
	company["owned_trucks"] = trucks
	result["company"] = company
	result["money"] = int(result.get("money", 0)) - price
	return {"ok": true, "message": "Camión añadido a la flota.", "profile": result}

func get_summary(profile: Dictionary) -> Dictionary:
	var company := ensure_company(profile)
	return {
		"garages": (company.get("garages", []) as Array).size(),
		"trucks": (company.get("owned_trucks", []) as Array).size(),
		"drivers": (company.get("drivers", []) as Array).size(),
		"company_level": int(company.get("company_level", 1))
	}
