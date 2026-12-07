class_name TouchControls
extends CanvasLayer

## TouchControls.gd
## Touchscreen HUD containing VirtualJoystick and action buttons.
## Automatically toggles visibility based on touchscreen availability.

@export var target_player: Player
@export var auto_detect_touch: bool = true
@export var force_visible: bool = false

@onready var virtual_joystick: TouchVirtualJoystick = %VirtualJoystick
@onready var dodge_button: Button = %DodgeButton
@onready var interact_button: Button = %InteractButton
@onready var attack_button: Button = get_node_or_null("%AttackButton") as Button
@onready var heavy_button: Button = get_node_or_null("%HeavyButton") as Button
@onready var guard_button: Button = get_node_or_null("%GuardButton") as Button
@onready var skill_button: Button = get_node_or_null("%SkillButton") as Button
@onready var aoe_button: Button = get_node_or_null("%AoeButton") as Button
@onready var inventory_button: Button = get_node_or_null("%InventoryButton") as Button
@onready var quest_button: Button = get_node_or_null("%QuestButton") as Button
@onready var _joystick_margin: MarginContainer = get_node_or_null("Root/JoystickMargin") as MarginContainer
@onready var _action_margin: MarginContainer = get_node_or_null("Root/ActionMargin") as MarginContainer
@onready var _top_right_margin: MarginContainer = get_node_or_null("Root/TopRightMargin") as MarginContainer

var skill_tree_button: Button = null
var skill_slot_3_button: Button = null
var skill_slot_4_button: Button = null


func _ready() -> void:
	layer = 10 # Above gameplay, beneath full-screen transitions
	_check_touch_visibility()
	apply_safe_area_padding()

	if virtual_joystick:
		virtual_joystick.movement_vector_changed.connect(_on_joystick_movement_vector_changed)

	if dodge_button:
		dodge_button.button_down.connect(_on_dodge_button_down)
		dodge_button.button_up.connect(_on_dodge_button_up)

	if interact_button:
		interact_button.button_down.connect(_on_interact_button_down)
		interact_button.button_up.connect(_on_interact_button_up)

	if attack_button:
		attack_button.button_down.connect(_on_attack_button_down)
		attack_button.button_up.connect(_on_attack_button_up)

	if heavy_button:
		heavy_button.button_down.connect(_on_heavy_button_down)
		heavy_button.button_up.connect(_on_heavy_button_up)

	if guard_button:
		guard_button.button_down.connect(_on_guard_button_down)
		guard_button.button_up.connect(_on_guard_button_up)

	if skill_button:
		skill_button.button_down.connect(_on_skill_button_down)
		skill_button.button_up.connect(_on_skill_button_up)

	if aoe_button:
		aoe_button.button_down.connect(_on_aoe_button_down)
		aoe_button.button_up.connect(_on_aoe_button_up)

	if inventory_button:
		inventory_button.pressed.connect(_on_inventory_button_pressed)

	if quest_button:
		quest_button.pressed.connect(_on_quest_button_pressed)

	_setup_skill_tree_button()
	_setup_extra_skill_buttons()


func _setup_extra_skill_buttons() -> void:
	var action_vbox := get_node_or_null("Root/ActionMargin/ActionVBox") as VBoxContainer
	if not action_vbox:
		return
	var extra_row := HBoxContainer.new()
	extra_row.name = "ExtraSkillRow"
	extra_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extra_row.add_theme_constant_override("separation", 6)
	extra_row.alignment = BoxContainer.ALIGNMENT_END
	action_vbox.add_child(extra_row)
	action_vbox.move_child(extra_row, 0)

	for pair in [["SkillSlot3Button", "S3", 3], ["SkillSlot4Button", "S4", 4]]:
		var btn := Button.new()
		btn.name = String(pair[0])
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.custom_minimum_size = Vector2(34.0, 34.0)
		btn.add_theme_font_size_override("font_size", 8)
		btn.text = String(pair[1])
		btn.expand_icon = true
		btn.visible = false
		var slot_idx: int = int(pair[2])
		btn.button_down.connect(func() -> void:
			if target_player and is_instance_valid(target_player):
				target_player.trigger_active_skill_slot(slot_idx)
		)
		extra_row.add_child(btn)
		if slot_idx == 3:
			skill_slot_3_button = btn
		else:
			skill_slot_4_button = btn


func _setup_skill_tree_button() -> void:
	if not _top_right_margin:
		return
	var hbox := _top_right_margin.get_node_or_null("HBoxTopRight") as HBoxContainer
	if not hbox:
		return
	_top_right_margin.offset_left = -282.0
	skill_tree_button = Button.new()
	skill_tree_button.name = "SkillTreeButton"
	skill_tree_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skill_tree_button.custom_minimum_size = Vector2(52.0, 24.0)
	skill_tree_button.add_theme_font_size_override("font_size", 8)
	skill_tree_button.text = "SKILL"
	skill_tree_button.expand_icon = true
	if ResourceLoader.exists("res://assets/ui/class_swordsman.png"):
		skill_tree_button.icon = load("res://assets/ui/class_swordsman.png") as Texture2D
	skill_tree_button.pressed.connect(_on_skill_tree_button_pressed)
	hbox.add_child(skill_tree_button)
	hbox.move_child(skill_tree_button, 0)


func _process(_delta: float) -> void:
	if not visible or not target_player or not is_instance_valid(target_player):
		return
	if aoe_button:
		var unlocked: bool = target_player.is_whirlwind_unlocked()
		var aoe_ready: bool = target_player.can_whirlwind_skill()
		if not unlocked:
			aoe_button.modulate = Color(0.65, 0.72, 0.80, 0.34)
		elif not aoe_ready:
			aoe_button.modulate = Color(0.85, 0.90, 0.96, 0.54)
		else:
			aoe_button.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if skill_button:
		skill_button.modulate.a = 1.0 if target_player.can_ranged_skill() else 0.54
	var csm: ClassSkillManager = target_player.class_skill_manager if target_player.class_skill_manager else ClassSkillManager.get_default()
	if skill_slot_3_button:
		var s3: SkillData = csm.get_equipped_active_skill(3) if csm else null
		skill_slot_3_button.visible = (s3 != null)
		if s3:
			if s3.icon and skill_slot_3_button.icon != s3.icon:
				skill_slot_3_button.icon = s3.icon
				skill_slot_3_button.text = ""
			skill_slot_3_button.modulate.a = 1.0 if target_player.can_active_skill_slot(3) else 0.50
	if skill_slot_4_button:
		var s4: SkillData = csm.get_equipped_active_skill(4) if csm else null
		skill_slot_4_button.visible = (s4 != null)
		if s4:
			if s4.icon and skill_slot_4_button.icon != s4.icon:
				skill_slot_4_button.icon = s4.icon
				skill_slot_4_button.text = ""
			skill_slot_4_button.modulate.a = 1.0 if target_player.can_active_skill_slot(4) else 0.50
	if heavy_button:
		heavy_button.modulate.a = 1.0 if target_player.can_heavy_attack() else 0.54
	if dodge_button:
		dodge_button.modulate.a = 1.0 if target_player.can_dodge() else 0.54
	if guard_button:
		if target_player.is_guarding:
			guard_button.modulate = Color(1.0, 0.94, 0.54, 1.0) if target_player.parry_window_timer > 0.0 else Color(0.72, 0.96, 1.0, 1.0)
		else:
			guard_button.modulate = Color(1.0, 1.0, 1.0, 1.0)


func apply_safe_area_padding() -> void:
	var pad_left: int = 14
	var pad_right: int = 12
	var pad_bottom: int = 12
	var pad_top: int = 6

	if OS.has_feature("mobile"):
		var safe_area: Rect2i = DisplayServer.get_display_safe_area()
		var screen_size: Vector2i = DisplayServer.screen_get_size()
		if safe_area.size.x > 0 and safe_area.size.y > 0 and screen_size.x > 0 and screen_size.y > 0:
			var sx: float = 640.0 / float(screen_size.x)
			var sy: float = 360.0 / float(screen_size.y)
			pad_left = mini(36, maxi(pad_left, int(ceil(float(safe_area.position.x) * sx)) + 8))
			pad_top = mini(24, maxi(pad_top, int(ceil(float(safe_area.position.y) * sy)) + 4))
			var right_inset: int = maxi(0, screen_size.x - (safe_area.position.x + safe_area.size.x))
			var bottom_inset: int = maxi(0, screen_size.y - (safe_area.position.y + safe_area.size.y))
			pad_right = mini(36, maxi(pad_right, int(ceil(float(right_inset) * sx)) + 8))
			pad_bottom = mini(24, maxi(pad_bottom, int(ceil(float(bottom_inset) * sy)) + 8))

	if _joystick_margin:
		_joystick_margin.add_theme_constant_override("margin_left", pad_left)
		_joystick_margin.add_theme_constant_override("margin_bottom", pad_bottom)
	if _action_margin:
		_action_margin.add_theme_constant_override("margin_right", pad_right)
		_action_margin.add_theme_constant_override("margin_bottom", pad_bottom)
	if _top_right_margin:
		_top_right_margin.add_theme_constant_override("margin_top", pad_top)
		_top_right_margin.add_theme_constant_override("margin_right", 104 + pad_right)


func _check_touch_visibility() -> void:
	if force_visible:
		visible = true
		return

	if auto_detect_touch:
		var has_touch: bool = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
		visible = has_touch
	else:
		visible = true


func set_target_player(player: Player) -> void:
	target_player = player


func _on_joystick_movement_vector_changed(vector: Vector2) -> void:
	if target_player:
		target_player.set_touch_input(vector)


func _on_dodge_button_down() -> void:
	Input.action_press("dodge")
	if target_player:
		target_player.trigger_dodge()


func _on_dodge_button_up() -> void:
	Input.action_release("dodge")


func _on_interact_button_down() -> void:
	Input.action_press("interact")
	if target_player:
		target_player.trigger_interact()


func _on_interact_button_up() -> void:
	Input.action_release("interact")


func _on_attack_button_down() -> void:
	Input.action_press("attack")
	if target_player:
		target_player.trigger_attack()


func _on_attack_button_up() -> void:
	Input.action_release("attack")


func _on_heavy_button_down() -> void:
	Input.action_press("skill_secondary")
	if target_player:
		target_player.trigger_heavy_attack()


func _on_heavy_button_up() -> void:
	Input.action_release("skill_secondary")


func _on_guard_button_down() -> void:
	Input.action_press("guard")
	if target_player:
		target_player.set_touch_guard(true)


func _on_guard_button_up() -> void:
	Input.action_release("guard")
	if target_player:
		target_player.set_touch_guard(false)


func _on_skill_button_down() -> void:
	Input.action_press("skill_ranged")
	if target_player:
		target_player.trigger_ranged_skill()


func _on_skill_button_up() -> void:
	Input.action_release("skill_ranged")


func _on_aoe_button_down() -> void:
	Input.action_press("skill_aoe")
	if target_player:
		target_player.trigger_whirlwind_skill()


func _on_aoe_button_up() -> void:
	Input.action_release("skill_aoe")


func _on_inventory_button_pressed() -> void:
	var ev := InputEventAction.new()
	ev.action = &"inventory"
	ev.pressed = true
	Input.parse_input_event(ev)


func _on_quest_button_pressed() -> void:
	var ev := InputEventAction.new()
	ev.action = &"quest_log"
	ev.pressed = true
	Input.parse_input_event(ev)


func _on_skill_tree_button_pressed() -> void:
	if is_inside_tree():
		var nodes := get_tree().get_nodes_in_group(&"skill_tree_ui")
		if not nodes.is_empty() and nodes[0].has_method("toggle_ui"):
			nodes[0].toggle_ui()
			return
	if InputMap.has_action("skill_tree"):
		var ev := InputEventAction.new()
		ev.action = &"skill_tree"
		ev.pressed = true
		Input.parse_input_event(ev)
