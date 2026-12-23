extends Node
class_name WeatherController

enum Weather { CLEAR, CLOUDY, RAIN }
signal weather_changed(current_weather: Weather)

var current_weather: Weather = Weather.CLEAR

func set_weather(next_weather: Weather) -> void:
	if current_weather == next_weather:
		return
	current_weather = next_weather
	weather_changed.emit(current_weather)

func get_visibility_multiplier() -> float:
	match current_weather:
		Weather.RAIN:
			return 0.72
		Weather.CLOUDY:
			return 0.9
		_:
			return 1.0
