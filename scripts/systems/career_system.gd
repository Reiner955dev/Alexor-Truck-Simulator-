extends RefCounted
class_name CareerSystem

const XP_PER_DELIVERY := 120
const XP_BASE_TO_LEVEL := 250
const MAX_LEVEL := 50
const SKILL_NAMES := ["long_distance", "valuable_cargo", "fragile_cargo", "eco_driving", "heavy_cargo"]

func award_delivery(profile: Dictionary, distance_km: float, damage_ratio: float = 0.0) -> Dictionary:
	var updated := profile.duplicate(true)
	var bonus := clampf(1.0 - damage_ratio, 0.25, 1.0)
	var earned_xp := roundi(XP_PER_DELIVERY * bonus + maxf(0.0, distance_km) * 0.8)
	var experience := int(updated.get("experience", 0)) + earned_xp
	var level := int(updated.get("level", 1))
	var skill_points := int(updated.get("skill_points", 0))
	while level < MAX_LEVEL and experience >= level * XP_BASE_TO_LEVEL:
		experience -= level * XP_BASE_TO_LEVEL
		level += 1
		skill_points += 1
	updated["experience"] = experience
	updated["level"] = level
	updated["skill_points"] = skill_points
	return updated

func improve_skill(profile: Dictionary, skill_name: String) -> Dictionary:
	var updated := profile.duplicate(true)
	if not SKILL_NAMES.has(skill_name):
		return {}
	var points := int(updated.get("skill_points", 0))
	if points <= 0:
		return {}
	var skills: Dictionary = updated.get("skills", {}).duplicate(true)
	skills[skill_name] = mini(10, int(skills.get(skill_name, 0)) + 1)
	updated["skills"] = skills
	updated["skill_points"] = points - 1
	return updated
