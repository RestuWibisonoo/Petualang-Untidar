class_name NPC
extends CharacterBody2D

## NPC.gd
## Non-Player Character entity in Petualang Untidar.
## Implements Interactable conversation triggers, quest distribution, and stateful dialogues.

signal talked(player: Player)

@export var npc_id: StringName = &"npc_guide"
@export var npc_name: String = "Prof. Untidar"
@export var sprite_texture: Texture2D
@export var default_dialogue: DialogueData
@export var active_quest_dialogue: DialogueData
@export var completed_quest_dialogue: DialogueData
@export var quest_to_offer: QuestData
@export var additional_quests: Array[QuestData] = []
@export var opens_shop_after_dialogue: bool = false
@export var shop_initial_tab: StringName = &"buy"
@export var opens_forge_after_dialogue: bool = false
@export var opens_bank_after_dialogue: bool = false
@export var interact_radius: float = 24.0

@onready var interactable: Interactable = get_node_or_null("Interactable") as Interactable
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D

var _quest_marker: Sprite2D = null
var _marker_bob_time: float = 0.0
var _tex_quest_available: Texture2D = null
var _tex_quest_turnin: Texture2D = null


func _ready() -> void:
	add_to_group(&"npc")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	y_sort_enabled = true

	# Layer 5 (NPC/Enemy Body: 16), Mask 1 (World) | 2 (Player)
	collision_layer = 16
	collision_mask = 3

	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if sprite_texture:
			sprite.texture = sprite_texture
			if sprite_texture.get_width() < 64 or sprite_texture.get_height() < 64:
				sprite.hframes = 1
				sprite.vframes = 1
				sprite.frame = 0

	_setup_interactable()
	_setup_quest_marker()


func _process(delta: float) -> void:
	if _quest_marker:
		_refresh_quest_marker()
		if _quest_marker.visible:
			_marker_bob_time += delta * 4.0
			_quest_marker.position.y = -24.0 + sin(_marker_bob_time) * 2.0


func _setup_quest_marker() -> void:
	if ResourceLoader.exists("res://assets/effects/quest_marker_available.png"):
		_tex_quest_available = load("res://assets/effects/quest_marker_available.png") as Texture2D
	if ResourceLoader.exists("res://assets/effects/quest_marker_turnin.png"):
		_tex_quest_turnin = load("res://assets/effects/quest_marker_turnin.png") as Texture2D
	if not _tex_quest_available and not _tex_quest_turnin:
		return
	_quest_marker = Sprite2D.new()
	_quest_marker.name = "QuestMarker"
	_quest_marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_quest_marker.position = Vector2(0.0, -24.0)
	_quest_marker.z_index = 8
	_quest_marker.visible = false
	add_child(_quest_marker)
	_refresh_quest_marker()


func _get_all_offered_quests() -> Array[QuestData]:
	var out: Array[QuestData] = []
	if quest_to_offer:
		out.append(quest_to_offer)
	for q in additional_quests:
		if q and not out.has(q):
			out.append(q)
	return out


func get_quest_indicator_status() -> StringName:
	var offered := _get_all_offered_quests()
	if offered.is_empty():
		return &""
	var qm := QuestManager.get_default()
	if not qm:
		return &"available"
	for q in offered:
		if qm.is_quest_completed(q.quest_id) and not qm.is_quest_reward_claimed(q.quest_id):
			return &"turnin"
		if qm.is_quest_active(q.quest_id):
			var st := qm.get_quest_state(q.quest_id)
			if st != null and st.are_all_objectives_completed(q):
				return &"turnin"
	for q in offered:
		if not qm.is_quest_completed(q.quest_id) and not qm.is_quest_active(q.quest_id) and qm.can_accept_quest(q.quest_id):
			return &"available"
	return &""


func _refresh_quest_marker() -> void:
	if not _quest_marker:
		return
	var status: StringName = get_quest_indicator_status()
	if status == &"turnin":
		_quest_marker.texture = _tex_quest_turnin
		_quest_marker.visible = _tex_quest_turnin != null
	elif status == &"available":
		_quest_marker.texture = _tex_quest_available
		_quest_marker.visible = _tex_quest_available != null
	else:
		_quest_marker.visible = false


func _setup_interactable() -> void:
	if not interactable:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 24.0
		shape.shape = circle
		interactable.add_child(shape)
		add_child(interactable)

	if interactable and interact_radius > 0.0:
		var shape_node := interactable.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node and shape_node.shape is CircleShape2D:
			var dup_circle := (shape_node.shape as CircleShape2D).duplicate() as CircleShape2D
			dup_circle.radius = interact_radius
			shape_node.shape = dup_circle

	interactable.collision_layer = 128
	interactable.collision_mask = 0
	if opens_shop_after_dialogue:
		interactable.interaction_text = "Belanja di %s" % npc_name
	elif opens_bank_after_dialogue:
		interactable.interaction_text = "Buka Brankas Bank (%s)" % npc_name
	else:
		interactable.interaction_text = "Bicara dengan %s" % npc_name
	if not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _on_interacted(actor: Node) -> void:
	# Prevent duplicate NPC interaction / quest talk triggers while dialogue is already active
	var diag_ui := DialogueUI.get_default()
	if not diag_ui and is_inside_tree():
		diag_ui = get_tree().root.find_child("DialogueUI", true, false) as DialogueUI
	if diag_ui and diag_ui.is_dialogue_open():
		return
	if ShopUI.is_any_open():
		return
	if is_inside_tree():
		for grp in [&"forge_ui", &"bank_storage_ui"]:
			for mn in get_tree().get_nodes_in_group(grp):
				if mn is CanvasLayer and (mn as CanvasLayer).visible:
					return

	var player := actor as Player
	_face_actor(actor)
	var qm := QuestManager.get_default()

	# Sync any active COLLECT_ITEM objectives on this NPC's offered quests with Player's current bag!
	var offered_pre := _get_all_offered_quests()
	if qm and player and player.inventory_manager and not offered_pre.is_empty():
		for q_pre in offered_pre:
			if not qm.is_quest_active(q_pre.quest_id):
				continue
			for obj in q_pre.objectives:
				if obj and obj.objective_type == QuestObjectiveData.ObjectiveType.COLLECT_ITEM:
					var have_qty: int = player.inventory_manager.get_item_count(obj.target_id)
					var cur_prog: int = qm.get_objective_progress(q_pre.quest_id, obj.objective_id)
					if have_qty > cur_prog:
						qm.set_objective_progress(q_pre.quest_id, obj.objective_id, mini(have_qty, obj.required_amount))
			# Also advance TALK_TO_NPC delivery objective if all non-talk objectives are already complete!
			var st_pre := qm.get_quest_state(q_pre.quest_id)
			if st_pre and st_pre.is_active():
				var non_talk_ok := true
				var talk_obj: QuestObjectiveData = null
				for obj in q_pre.objectives:
					if not obj:
						continue
					if obj.objective_type == QuestObjectiveData.ObjectiveType.TALK_TO_NPC and obj.target_id == npc_id:
						talk_obj = obj
					elif st_pre.get_progress(obj.objective_id) < obj.required_amount:
						non_talk_ok = false
				if talk_obj and non_talk_ok and st_pre.get_progress(talk_obj.objective_id) < talk_obj.required_amount:
					qm.set_objective_progress(q_pre.quest_id, talk_obj.objective_id, talk_obj.required_amount)

	# Select the active, claimable, or next available quest from this NPC's quest list
	var selected_dialogue: DialogueData = default_dialogue
	var runtime_quest_to_give: QuestData = null
	var offered := _get_all_offered_quests()

	if not offered.is_empty() and qm:
		var claimable_q: QuestData = null
		var active_q: QuestData = null
		var next_q: QuestData = null
		for q in offered:
			if qm.is_quest_completed(q.quest_id) and not qm.is_quest_reward_claimed(q.quest_id):
				claimable_q = q
				break
		if claimable_q:
			# Auto-claim completed quest reward right when talking to the quest giver!
			var claimed: bool = qm.claim_reward(claimable_q.quest_id, player.character_stats if player else null, player.inventory_manager if player else null)
			if claimed:
				var turnin_diag := DialogueData.new()
				turnin_diag.dialogue_id = StringName("%s_turnin_%s" % [npc_id, claimable_q.quest_id])
				turnin_diag.speaker_name = npc_name
				var reward_line := "Kerja bagus! Misi '%s' berhasil diselesaikan!" % claimable_q.title
				if claimable_q.reward_gold > 0:
					reward_line += " (+%d EXP, +%d Koin)" % [claimable_q.reward_exp, claimable_q.reward_gold]
				elif claimable_q.reward_exp > 0:
					reward_line += " (+%d EXP)" % claimable_q.reward_exp
				turnin_diag.lines = [reward_line, "Hadiahmu sudah kuserahkan. Terus tingkatkan Guild Rank-mu, Petualang!"]
				selected_dialogue = turnin_diag
		else:
			for q in offered:
				if qm.is_quest_active(q.quest_id):
					active_q = q
					break
			for q in offered:
				if not qm.is_quest_completed(q.quest_id) and not qm.is_quest_active(q.quest_id) and qm.can_accept_quest(q.quest_id):
					next_q = q
					break
			if next_q:
				runtime_quest_to_give = next_q
				if next_q == quest_to_offer and default_dialogue:
					selected_dialogue = default_dialogue
				else:
					var offer_diag := DialogueData.new()
					offer_diag.dialogue_id = StringName("%s_offer_%s" % [npc_id, next_q.quest_id])
					offer_diag.speaker_name = npc_name
					offer_diag.lines = [
						"Misi baru tersedia untukmu: %s!" % next_q.title,
						next_q.description
					]
					selected_dialogue = offer_diag
			elif active_q:
				if active_q == quest_to_offer and active_quest_dialogue:
					selected_dialogue = active_quest_dialogue
				else:
					var prog_diag := DialogueData.new()
					prog_diag.dialogue_id = StringName("%s_active_%s" % [npc_id, active_q.quest_id])
					prog_diag.speaker_name = npc_name
					prog_diag.lines = [
						"Misi '%s' masih berlangsung! Cek daftar objektif di kanan atas atau buka [Q]." % active_q.title
					]
					selected_dialogue = prog_diag
			elif completed_quest_dialogue:
				selected_dialogue = completed_quest_dialogue
	elif quest_to_offer and not qm:
		runtime_quest_to_give = quest_to_offer

	# Never mutate shared DialogueData resources; construct ephemeral fallback only when none assigned.
	if not selected_dialogue:
		selected_dialogue = DialogueData.new()
		selected_dialogue.dialogue_id = StringName("%s_default" % npc_id)
		selected_dialogue.speaker_name = npc_name
		selected_dialogue.lines = [
			"Halo, Petualang! Selamat datang di Universitas Tidar.",
			"Ada tugas penting untukmu. Bisakah kamu membantu membersihkan monster di sekitar sini?"
		]

	# Preserve any static quest_to_give authored on the DialogueData itself without mutating the resource.
	if runtime_quest_to_give == null and selected_dialogue.quest_to_give != null:
		if not qm or qm.can_accept_quest(selected_dialogue.quest_to_give.quest_id):
			runtime_quest_to_give = selected_dialogue.quest_to_give

	# Open DialogueUI with decoupled runtime quest context
	if diag_ui and selected_dialogue:
		if opens_shop_after_dialogue:
			var pl_ref: Player = player
			var tab_ref: StringName = shop_initial_tab
			var cb := func(_did: StringName) -> void:
				ShopUI.open_default(pl_ref, tab_ref)
			diag_ui.closed.connect(cb, CONNECT_ONE_SHOT)
		elif opens_forge_after_dialogue:
			var pl_ref_f: Player = player
			var cb_f := func(_did: StringName) -> void:
				ForgeUI.open_default(pl_ref_f)
			diag_ui.closed.connect(cb_f, CONNECT_ONE_SHOT)
		elif opens_bank_after_dialogue:
			var pl_ref_b: Player = player
			var cb_b := func(_did: StringName) -> void:
				_open_bank_ui(pl_ref_b)
			diag_ui.closed.connect(cb_b, CONNECT_ONE_SHOT)
		diag_ui.open_dialogue(selected_dialogue, player, runtime_quest_to_give, selected_dialogue.quest_to_complete)
	elif opens_shop_after_dialogue:
		ShopUI.open_default(player, shop_initial_tab)
	elif opens_forge_after_dialogue:
		ForgeUI.open_default(player)
	elif opens_bank_after_dialogue:
		_open_bank_ui(player)

	# Emit events
	talked.emit(player)

	var event_bus := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if event_bus and event_bus.has_signal("npc_interacted"):
		event_bus.npc_interacted.emit(npc_id)


func _open_bank_ui(player: Player) -> void:
	if not is_inside_tree():
		return
	for bn in get_tree().get_nodes_in_group(&"bank_storage_ui"):
		if bn and bn.has_method("open_bank"):
			bn.open_bank(player)
			return


func _face_actor(actor: Node) -> void:
	if not sprite or not (actor is Node2D):
		return
	var delta: Vector2 = (actor as Node2D).global_position - global_position
	if delta.length_squared() < 1.0:
		return
	# 4x4 NPC spritesheet rows: 0=down, 1=up, 2=right, 3=left
	if absf(delta.x) > absf(delta.y):
		sprite.frame = 8 if delta.x > 0.0 else 12
	else:
		sprite.frame = 0 if delta.y >= 0.0 else 4
