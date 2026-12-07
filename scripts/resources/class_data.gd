class_name ClassData
extends Resource

## ClassData.gd
## Data-driven Skill Tree Domain (Base Tree or Alternate Secret Tree Tome) for Petualang Untidar's
## Toram-style Classless Free-Build system.
## Preserves backwards-compatible property names while powering 8 Base Trees + 4 Alternate Tomes.

@export var class_id: StringName = &"attack"
@export var display_name: String = "Attack Arts"
@export var short_tag: String = "ATK"
@export var role_tag: String = "Physical Damage"
@export var single_build_title: String = "Blade Master"
@export_multiline var description: String = ""
@export var accent_color: Color = Color(0.84, 0.88, 0.96, 1.0)
@export var badge_icon: Texture2D = null

@export var is_alternate_tome: bool = false
@export var replaceable_slots: Array[StringName] = []

# Legacy/optional flat bonuses (kept at 0 for Classless Toram trees so SP nodes drive progression)
@export var bonus_hp: int = 0
@export var bonus_atk: int = 0
@export var bonus_def: int = 0
@export var bonus_speed: float = 0.0
@export var bonus_crit_chance: float = 0.0
@export var bonus_stamina: float = 0.0
@export var stamina_regen_mult: float = 1.0
@export var attack_speed_mult: float = 1.0
@export var bonus_skill_power: int = 0

@export var preferred_weapon_style: StringName = &"sword"
@export var default_skill_slot_1: StringName = &"arcane_bolt"
@export var default_skill_slot_2: StringName = &"whirlwind_slash"
@export var tree_nodes: Array[SkillTreeNodeData] = []


func get_node_by_id(node_id: StringName) -> SkillTreeNodeData:
	for nd in tree_nodes:
		if nd and nd.node_id == node_id:
			return nd
	return null


func can_replace_slot(slot_id: StringName) -> bool:
	if not is_alternate_tome:
		return slot_id == class_id
	if replaceable_slots.is_empty():
		return true
	return replaceable_slots.has(slot_id)
