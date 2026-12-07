class_name SkillTreeNodeData
extends Resource

## SkillTreeNodeData.gd
## Represents a single investable node (Lv.0 -> Lv.5) inside a Toram-style Skill Tree.
## Supports Point-Threshold Unlock per tree (Tier 1 = 0 SP, Tier 2 = 3 SP, Tier 3 = 6 SP)
## and customizable [SWAP] sockets replaceable with learned Collectible Skill Books.

@export var node_id: StringName = &""
@export_range(1, 3) var tier: int = 1
@export_range(0, 2) var column: int = 0
@export var sp_cost: int = 1
@export_range(1, 10) var max_level: int = 5
@export var required_tree_sp: int = 0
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
