class_name DialogueData
extends Resource

## DialogueData.gd
## Immutable dialogue script resource for NPCs and narrative events.
## Kept read-only at runtime; dynamic quest triggers are passed via DialogueUI runtime context.
## - quest_to_give: Optional quest offered once when dialogue closes (if prerequisites are met).
## - quest_to_complete: Optional active quest finalized when dialogue closes, only if all objectives are met.

@export var dialogue_id: StringName = &""
@export var speaker_name: String = "NPC"
@export var lines: Array[String] = []
@export var quest_to_give: QuestData = null
@export var quest_to_complete: QuestData = null


func _init(
	p_id: StringName = &"",
	p_speaker: String = "NPC",
	p_lines: Array[String] = [],
	p_quest: QuestData = null
) -> void:
	dialogue_id = p_id
	speaker_name = p_speaker
	lines = p_lines
	quest_to_give = p_quest


func get_line_count() -> int:
	return lines.size()


func get_line(index: int) -> String:
	if index >= 0 and index < lines.size():
		return lines[index]
	return ""

