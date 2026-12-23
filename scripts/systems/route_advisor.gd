extends RefCounted
class_name RouteAdvisor

static func calculate(origin: Vector3, destination: Vector3, speed_kmh: float) -> Dictionary:
	var distance_m := origin.distance_to(destination)
	var distance_km := distance_m / 1000.0
	var estimated_speed := maxf(20.0, speed_kmh)
	var eta_minutes := distance_km / (estimated_speed / 60.0)
	var delta := destination - origin
	var instruction := "CONTINÚA POR LA RUTA"
	if absf(delta.x) > absf(delta.z):
		instruction = "GIRA A LA " + ("DERECHA" if delta.x > 0.0 else "IZQUIERDA")
	elif delta.z > 0.0:
		instruction = "REGRESA POR LA RUTA"
	return {
		"distance_km": distance_km,
		"eta_minutes": eta_minutes,
		"instruction": instruction
	}
