class_name ClassData
extends Resource

## ClassData.gd
## Data-driven Class (Job) definition for Petualang Untidar.
## Defines base class bonuses, weapon affinity, default [R]/[V] active skills,
## and the customizable Skill Tree layout.

@export var class_id: StringName = &"novice"
@export var display_name: String = "Novice"
@export var role_tag: String = "All-Rounder"
@export_multiline var description: String = ""
@export var accent_color: Color = Color(0.84, 0.88, 0.96, 1.0)
@export var badge_icon: Texture2D = null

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
