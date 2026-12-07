class_name SkillData
extends Resource

## SkillData.gd
## Data-driven Skill definition for Petualang Untidar Class & Grimoire Skill Book system.
## Covers Active Primary ([R]), Active Ultimate ([V]), and Passive Tree/Socket skills.

enum SkillCategory {
	ACTIVE_PRIMARY = 0,
	ACTIVE_ULTIMATE = 1,
	PASSIVE = 2,
}

@export var skill_id: StringName = &""
@export var skill_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D = null
@export var skill_category: SkillCategory = SkillCategory.ACTIVE_PRIMARY
@export var compatible_classes: Array[StringName] = [&"any"]

# Active execution parameters
@export var stamina_cost: float = 18.0
@export var cooldown: float = 1.4
@export var damage_multiplier: float = 1.25
@export var knockback: float = 140.0
@export var range_or_radius: float = 180.0
@export var effect_id: StringName = &""
@export var accent_color: Color = Color(0.46, 0.88, 1.0, 1.0)

# Passive stat & combat modifier dictionary:
# Supported keys: hp, atk, def, speed, crit_chance, crit_damage_mult, attack_speed_mult,
# stamina, stamina_regen_mult, dash_cd_mult, skill_cd_mult, skill_damage_mult,
# skill_cost_mult, guard_stamina_mult, guard_damage_reduction_bonus, heavy_damage_mult,
# heavy_radius_bonus, aoe_radius_bonus, parry_crit_bonus, parry_heal, ambush_crit_bonus,
# arcane_hit_stamina_restore, twin_cast_bonus, lifesteal_on_crit_or_kill, gold_mult, exp_mult,
# drop_rate_bonus
@export var passive_bonuses: Dictionary = {}
@export var is_book_skill: bool = false


func is_active_skill() -> bool:
	return skill_category == SkillCategory.ACTIVE_PRIMARY or skill_category == SkillCategory.ACTIVE_ULTIMATE


func is_passive_skill() -> bool:
	return skill_category == SkillCategory.PASSIVE


func is_compatible_with(class_id: StringName) -> bool:
	if compatible_classes.is_empty():
		return true
	if compatible_classes.has(&"any"):
		return true
	return compatible_classes.has(class_id)


func get_category_label() -> String:
	match skill_category:
		SkillCategory.ACTIVE_PRIMARY:
			return "Aktif (Utama)"
		SkillCategory.ACTIVE_ULTIMATE:
			return "Aktif (Ultimate)"
		SkillCategory.PASSIVE:
			return "Pasif"
		_:
			return "Skill"


func get_compatibility_label() -> String:
	if compatible_classes.is_empty() or compatible_classes.has(&"any"):
		return "Semua Class"
	var names: PackedStringArray = PackedStringArray()
	for cid in compatible_classes:
		names.append(String(cid).capitalize())
	return ", ".join(names)


func get_compatible_classes_label() -> String:
	return get_compatibility_label()
