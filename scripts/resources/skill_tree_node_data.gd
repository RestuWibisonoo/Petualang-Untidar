class_name SkillTreeNodeData
extends Resource

## SkillTreeNodeData.gd
## Represents a single node in a ClassData Skill Tree (3 Tiers x 3 Columns).
## Supports customizable [SWAP] sockets that can be freely replaced with compatible
## skills learned from Collectible Skill Books (Grimoire Tomes).

@export var node_id: StringName = &""
@export_range(1, 3) var tier: int = 1
@export_range(0, 2) var column: int = 0
@export var sp_cost: int = 1
@export var prerequisite_node_ids: Array[StringName] = []
@export var default_skill_id: StringName = &""
@export var is_customizable_socket: bool = false
@export var allowed_category: SkillData.SkillCategory = SkillData.SkillCategory.PASSIVE
@export var socket_label: String = ""


func accepts_skill_category(cat: SkillData.SkillCategory) -> bool:
	if allowed_category == SkillData.SkillCategory.PASSIVE:
		return cat == SkillData.SkillCategory.PASSIVE
	# Active customizable sockets accept Active Primary and Active Ultimate skills,
	# while strictly rejecting Passive skills.
	return cat == SkillData.SkillCategory.ACTIVE_PRIMARY or cat == SkillData.SkillCategory.ACTIVE_ULTIMATE
