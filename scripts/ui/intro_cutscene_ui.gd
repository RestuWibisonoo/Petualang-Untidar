class_name IntroCutsceneUI
extends CanvasLayer

## IntroCutsceneUI.gd
## 5-Act Cinematic Pixel-Art Intro Cutscene Engine ("Dari Mahasiswa Beban Menjadi Pahlawan Kampus").
## Viewport: 640x360 pixel-crisp (TEXTURE_FILTER_NEAREST) with letterbox framing,
## multi-frame animated pixel-art spritesheets, camera pan/zoom/shake, procedural pixel particles,
## RPG typewriter narration, holographic [SYSTEM] popup, dynamic {hero_name} injection,
## Auto-Advance toggle, instant [ESC] Skip, and AudioManager BGM/SFX choreography.

signal intro_started
signal act_changed(act_index: int)
signal intro_finished(was_skipped: bool)

const VIEWPORT_SIZE: Vector2 = Vector2(640.0, 360.0)
const TOP_BAR_H: float = 26.0
const BOTTOM_BAR_H: float = 84.0
const STAGE_H: float = 250.0 # 360 - 26 - 84
const TYPEWRITER_CPS: float = 42.0
const AUTO_ADVANCE_PAUSE: float = 1.9
const TITLE_CARD_HOLD: float = 1.6
const ACT_COUNT: int = 5

const INTRO_ASSETS: Dictionary = {
	"act1_bg": "res://assets/ui/intro/intro_act1_kos.png",
	"act2_bg": "res://assets/ui/intro/intro_act2_rift.png",
	"act3_bg": "res://assets/ui/intro/intro_act3_deadpan.png",
	"act4_bg": "res://assets/ui/intro/intro_act4_system.png",
	"act5_bg": "res://assets/ui/intro/intro_act5_campus_dawn.png",
	"act1_sheet": "res://assets/ui/intro/intro_act1_char_sheet.png",
	"act2_sheet": "res://assets/ui/intro/intro_act2_rift_fx_sheet.png",
	"act3_sheet": "res://assets/ui/intro/intro_act3_noodle_sheet.png",
	"act4_sheet": "res://assets/ui/intro/intro_act4_hero_shock_sheet.png",
	"act5_sheet": "res://assets/ui/intro/intro_act5_hero_cape_sheet.png",
	"system_frame": "res://assets/ui/intro/intro_system_frame.png",
}

static var instance: IntroCutsceneUI = null

var _target_player: Player = null
var _is_replay: bool = false
var _player_was_locked_before: bool = false
var _saved_bgm_id: StringName = &""
var _hero_name: String = "Petualang"

var _is_playing: bool = false
var _current_act: int = 0 # 1..5 = Acts, 6 = Title Card
var _current_beat: int = 0
var _auto_advance: bool = true
var _auto_timer: float = 0.0
var _title_card_timer: float = 0.0
var _is_closing_fade: bool = false

# Typewriter state
var _full_text: String = ""
var _revealed_chars: float = 0.0
var _typing_done: bool = false
var _type_sfx_cooldown: float = 0.0
var _blink_time: float = 0.0

# Animated spritesheet overlay state
var _sheet_atlas: AtlasTexture = null
var _sheet_frame_size: Vector2i = Vector2i(96, 96)
var _sheet_frame_count: int = 4
var _sheet_frame_idx: int = 0
var _sheet_fps: float = 5.0
var _sheet_timer: float = 0.0

# Camera shake state
var _shake_strength: float = 0.0
var _shake_timer: float = 0.0
var _stage_base_pos: Vector2 = Vector2.ZERO

# Lightweight procedural pixel particles
var _particles: Array[Dictionary] = []
var _particle_mode: StringName = &"none"
var _particle_rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Act 4 progressive hologram lines
var _hologram_lines_full: Array[String] = []
var _hologram_reveal_count: int = 0
var _hologram_timer: float = 0.0

# Active tweens tracked for leak-free cleanup
var _active_tweens: Array[Tween] = []

# Fonts & UI nodes
var _font_bold: Font = null
var _font_reg: Font = null
var _font_cmp: Font = null

var _root_bg: ColorRect = null
var _stage_clip: Control = null
var _stage_camera: Control = null
var _backdrop_rect: TextureRect = null
var _sprite_rect: TextureRect = null
var _particle_layer: Control = null
var _comedy_tag_panel: PanelContainer = null
var _comedy_tag_label: Label = null
var _speech_bubble_panel: PanelContainer = null
var _speech_bubble_label: Label = null
var _hologram_panel: PanelContainer = null
var _hologram_text_label: Label = null
var _glitch_container: Control = null
var _flash_overlay: ColorRect = null
var _act_fade_overlay: ColorRect = null

var _top_bar: ColorRect = null
var _act_badge_label: Label = null
var _progress_dots: Array[ColorRect] = []
var _auto_btn: Button = null
var _skip_btn: Button = null

var _bottom_bar: PanelContainer = null
var _speaker_label: Label = null
var _narration_label: Label = null
var _prompt_label: Label = null

var _title_card_root: ColorRect = null
var _title_card_main: Label = null
var _title_card_sub: Label = null
var _title_card_hint: Label = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


static func get_default() -> IntroCutsceneUI:
	return instance


func _enter_tree() -> void:
	instance = self
	add_to_group(&"intro_cutscene_ui")


func _exit_tree() -> void:
	_kill_all_tweens()
	_clear_particles()
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_particle_rng.randomize()

	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_reg = load("res://assets/fonts/untidar_pixel.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	_build_ui()


func is_open() -> bool:
	return visible


func get_current_act() -> int:
	return _current_act


func get_current_narration_text() -> String:
	return _full_text


func get_system_hologram_text() -> String:
	return "\n".join(_hologram_lines_full)


func set_auto_advance(enabled: bool) -> void:
	_auto_advance = enabled
	_refresh_auto_button()


# ==============================================================================
# UI CONSTRUCTION (640x360 CINEMATIC LETTERBOX)
# ==============================================================================

func _build_ui() -> void:
	_root_bg = ColorRect.new()
	_root_bg.name = "CutsceneRoot"
	_root_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_bg.color = Color(0.01, 0.01, 0.02, 1.0)
	_root_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_bg.gui_input.connect(_on_stage_gui_input)
	add_child(_root_bg)

	# 1. Cinematic Stage Viewport (640x250 between top/bottom letterbox bars)
	_stage_clip = Control.new()
	_stage_clip.name = "StageClip"
	_stage_clip.position = Vector2(0.0, TOP_BAR_H)
	_stage_clip.size = Vector2(VIEWPORT_SIZE.x, STAGE_H)
	_stage_clip.clip_contents = true
	_stage_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_bg.add_child(_stage_clip)

	_stage_camera = Control.new()
	_stage_camera.name = "StageCamera"
	_stage_camera.position = Vector2.ZERO
	_stage_camera.size = Vector2(VIEWPORT_SIZE.x, STAGE_H)
	_stage_camera.pivot_offset = Vector2(VIEWPORT_SIZE.x * 0.5, STAGE_H * 0.5)
	_stage_camera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.add_child(_stage_camera)

	_backdrop_rect = TextureRect.new()
	_backdrop_rect.name = "BackdropImage"
	_backdrop_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop_rect.position = Vector2(0.0, -55.0)
	_backdrop_rect.size = VIEWPORT_SIZE
	_backdrop_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_camera.add_child(_backdrop_rect)

	_sprite_rect = TextureRect.new()
	_sprite_rect.name = "AnimatedOverlay"
	_sprite_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_camera.add_child(_sprite_rect)

	_particle_layer = Control.new()
	_particle_layer.name = "ParticleLayer"
	_particle_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_particle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_camera.add_child(_particle_layer)

	# Act 1 blinking comedy status tag ("[IPK: KRITIS | REVISI: 99x]")
	_comedy_tag_panel = PanelContainer.new()
	_comedy_tag_panel.name = "ComedyStatusTag"
	_comedy_tag_panel.position = Vector2(14.0, 10.0)
	_comedy_tag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comedy_tag_panel.visible = false
	var ctag_sb := StyleBoxFlat.new()
	ctag_sb.bg_color = Color(0.14, 0.05, 0.08, 0.90)
	ctag_sb.border_color = Color(0.96, 0.34, 0.38, 0.96)
	ctag_sb.set_border_width_all(1)
	ctag_sb.content_margin_left = 6.0
	ctag_sb.content_margin_right = 6.0
	ctag_sb.content_margin_top = 3.0
	ctag_sb.content_margin_bottom = 3.0
	_comedy_tag_panel.add_theme_stylebox_override("panel", ctag_sb)
	_comedy_tag_label = _make_label("[IPK: KRITIS | REVISI: 99x]", _font_bold, 8, Color(1.0, 0.84, 0.36))
	_comedy_tag_panel.add_child(_comedy_tag_label)
	_stage_camera.add_child(_comedy_tag_panel)

	# Act 3 deadpan comic speech bubble
	_speech_bubble_panel = PanelContainer.new()
	_speech_bubble_panel.name = "DeadpanSpeechBubble"
	_speech_bubble_panel.position = Vector2(394.0, 26.0)
	_speech_bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech_bubble_panel.visible = false
	var sb_bub := StyleBoxFlat.new()
	sb_bub.bg_color = Color(0.97, 0.96, 0.92, 0.96)
	sb_bub.border_color = Color(0.10, 0.08, 0.14, 1.0)
	sb_bub.set_border_width_all(2)
	sb_bub.set_corner_radius_all(3)
	sb_bub.content_margin_left = 8.0
	sb_bub.content_margin_right = 8.0
	sb_bub.content_margin_top = 4.0
	sb_bub.content_margin_bottom = 4.0
	_speech_bubble_panel.add_theme_stylebox_override("panel", sb_bub)
	_speech_bubble_label = _make_label("...", _font_bold, 8, Color(0.12, 0.10, 0.18))
	_speech_bubble_panel.add_child(_speech_bubble_label)
	_stage_camera.add_child(_speech_bubble_panel)

	# Act 4 Hologram [!] SYSTEM NOTIFICATION Box (using 9-slice intro_system_frame.png!)
	_hologram_panel = PanelContainer.new()
	_hologram_panel.name = "SystemHologramPanel"
	_hologram_panel.position = Vector2(272.0, 22.0)
	_hologram_panel.custom_minimum_size = Vector2(344.0, 198.0)
	_hologram_panel.size = Vector2(344.0, 198.0)
	_hologram_panel.pivot_offset = Vector2(172.0, 99.0)
	_hologram_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hologram_panel.visible = false
	var sys_tex: Texture2D = load(String(INTRO_ASSETS["system_frame"])) as Texture2D if ResourceLoader.exists(String(INTRO_ASSETS["system_frame"])) else null
	if sys_tex:
		var sys_sb := StyleBoxTexture.new()
		sys_sb.texture = sys_tex
		sys_sb.texture_margin_left = 12.0
		sys_sb.texture_margin_top = 12.0
		sys_sb.texture_margin_right = 12.0
		sys_sb.texture_margin_bottom = 12.0
		sys_sb.content_margin_left = 14.0
		sys_sb.content_margin_right = 14.0
		sys_sb.content_margin_top = 12.0
		sys_sb.content_margin_bottom = 12.0
		_hologram_panel.add_theme_stylebox_override("panel", sys_sb)
	else:
		var fb_sb := StyleBoxFlat.new()
		fb_sb.bg_color = Color(0.03, 0.10, 0.20, 0.92)
		fb_sb.border_color = Color(0.24, 0.88, 1.0, 0.98)
		fb_sb.set_border_width_all(2)
		fb_sb.content_margin_left = 14.0
		fb_sb.content_margin_right = 14.0
		fb_sb.content_margin_top = 12.0
		fb_sb.content_margin_bottom = 12.0
		_hologram_panel.add_theme_stylebox_override("panel", fb_sb)

	_hologram_text_label = _make_label("", _font_cmp, 8, Color(0.76, 0.96, 1.0))
	_hologram_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hologram_text_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.16, 0.28, 0.95))
	_hologram_text_label.add_theme_constant_override("shadow_offset_x", 1)
	_hologram_text_label.add_theme_constant_override("shadow_offset_y", 1)
	_hologram_text_label.add_theme_constant_override("line_spacing", 4)
	_hologram_panel.add_child(_hologram_text_label)
	_stage_camera.add_child(_hologram_panel)

	# Glitch horizontal scanline bars (Act 4 neon glitch burst)
	_glitch_container = Control.new()
	_glitch_container.name = "GlitchBars"
	_glitch_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glitch_container.visible = false
	for gy in [38.0, 96.0, 152.0, 206.0]:
		var bar := ColorRect.new()
		bar.position = Vector2(0.0, gy)
		bar.size = Vector2(VIEWPORT_SIZE.x, 8.0 if int(gy) % 4 == 0 else 4.0)
		bar.color = Color(0.32, 0.95, 1.0, 0.82)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glitch_container.add_child(bar)
	_stage_clip.add_child(_glitch_container)

	_flash_overlay = ColorRect.new()
	_flash_overlay.name = "FlashOverlay"
	_flash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.add_child(_flash_overlay)

	_act_fade_overlay = ColorRect.new()
	_act_fade_overlay.name = "ActFadeOverlay"
	_act_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_act_fade_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_act_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.add_child(_act_fade_overlay)

	# 2. Top Letterbox Bar (26px)
	_top_bar = ColorRect.new()
	_top_bar.name = "TopLetterboxBar"
	_top_bar.position = Vector2.ZERO
	_top_bar.size = Vector2(VIEWPORT_SIZE.x, TOP_BAR_H)
	_top_bar.color = Color(0.02, 0.02, 0.04, 1.0)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_bg.add_child(_top_bar)

	var top_line := ColorRect.new()
	top_line.position = Vector2(0.0, TOP_BAR_H - 1.0)
	top_line.size = Vector2(VIEWPORT_SIZE.x, 1.0)
	top_line.color = Color(0.86, 0.72, 0.34, 0.55)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(top_line)

	var top_hb := HBoxContainer.new()
	top_hb.position = Vector2(10.0, 3.0)
	top_hb.size = Vector2(VIEWPORT_SIZE.x - 20.0, TOP_BAR_H - 6.0)
	top_hb.add_theme_constant_override("separation", 6)
	_top_bar.add_child(top_hb)

	_act_badge_label = _make_label("ACT 1/5 — SEMESTER 14: STATUS BEBAN", _font_bold, 8, Color(1.0, 0.88, 0.42))
	_act_badge_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_hb.add_child(_act_badge_label)

	var dots_hb := HBoxContainer.new()
	dots_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dots_hb.add_theme_constant_override("separation", 3)
	top_hb.add_child(dots_hb)
	_progress_dots.clear()
	for _i in range(ACT_COUNT):
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(7.0, 4.0)
		dot.color = Color(0.24, 0.28, 0.38, 1.0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dots_hb.add_child(dot)
		_progress_dots.append(dot)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(spacer)

	_auto_btn = _make_bar_button("Auto: ON", Color(0.46, 0.86, 1.0))
	_auto_btn.name = "AutoToggleButton"
	_auto_btn.pressed.connect(_on_auto_btn_pressed)
	top_hb.add_child(_auto_btn)

	_skip_btn = _make_bar_button("Lewati [ESC]", Color(1.0, 0.82, 0.42))
	_skip_btn.name = "SkipIntroButton"
	_skip_btn.pressed.connect(_on_skip_btn_pressed)
	top_hb.add_child(_skip_btn)

	# 3. Bottom Letterbox Narration Box (84px)
	_bottom_bar = PanelContainer.new()
	_bottom_bar.name = "BottomNarrationBar"
	_bottom_bar.position = Vector2(0.0, TOP_BAR_H + STAGE_H)
	_bottom_bar.size = Vector2(VIEWPORT_SIZE.x, BOTTOM_BAR_H)
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bottom_bar.gui_input.connect(_on_stage_gui_input)
	var bot_sb := StyleBoxFlat.new()
	bot_sb.bg_color = Color(0.03, 0.04, 0.08, 0.98)
	bot_sb.border_color = Color(0.90, 0.74, 0.34, 0.90)
	bot_sb.border_width_top = 2
	bot_sb.content_margin_left = 14.0
	bot_sb.content_margin_right = 14.0
	bot_sb.content_margin_top = 7.0
	bot_sb.content_margin_bottom = 6.0
	_bottom_bar.add_theme_stylebox_override("panel", bot_sb)
	_root_bg.add_child(_bottom_bar)

	var bot_vb := VBoxContainer.new()
	bot_vb.add_theme_constant_override("separation", 4)
	bot_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.add_child(bot_vb)

	_speaker_label = _make_label("NARATOR", _font_bold, 8, Color(1.0, 0.86, 0.38))
	_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_vb.add_child(_speaker_label)

	_narration_label = _make_label("", _font_reg, 9, Color(0.96, 0.97, 1.0))
	_narration_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_narration_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narration_label.add_theme_constant_override("line_spacing", 3)
	bot_vb.add_child(_narration_label)

	_prompt_label = _make_label("▼ [Spasi / Klik]", _font_cmp, 8, Color(0.96, 0.86, 0.44))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_vb.add_child(_prompt_label)

	# 4. Closing Title Card Overlay (1.6s dramatic finale!)
	_title_card_root = ColorRect.new()
	_title_card_root.name = "ClosingTitleCard"
	_title_card_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_card_root.color = Color(0.02, 0.03, 0.07, 1.0)
	_title_card_root.visible = false
	_title_card_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_title_card_root.gui_input.connect(_on_stage_gui_input)
	_root_bg.add_child(_title_card_root)

	var tc_center := CenterContainer.new()
	tc_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	tc_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_root.add_child(tc_center)

	var tc_vb := VBoxContainer.new()
	tc_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	tc_vb.add_theme_constant_override("separation", 8)
	tc_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc_center.add_child(tc_vb)

	var gold_bar_top := ColorRect.new()
	gold_bar_top.custom_minimum_size = Vector2(280.0, 2.0)
	gold_bar_top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gold_bar_top.color = Color(1.0, 0.86, 0.34, 0.92)
	tc_vb.add_child(gold_bar_top)

	_title_card_main = _make_label("PETUALANG UNTIDAR", _font_bold, 18, Color(1.0, 0.91, 0.42))
	_title_card_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card_main.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.18, 1.0))
	_title_card_main.add_theme_constant_override("outline_size", 4)
	tc_vb.add_child(_title_card_main)

	_title_card_sub = _make_label("\"Dari Mahasiswa Beban Menjadi Pahlawan Kampus\"", _font_reg, 9, Color(0.84, 0.94, 1.0))
	_title_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc_vb.add_child(_title_card_sub)

	var gold_bar_bot := ColorRect.new()
	gold_bar_bot.custom_minimum_size = Vector2(280.0, 2.0)
	gold_bar_bot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gold_bar_bot.color = Color(0.46, 0.88, 1.0, 0.88)
	tc_vb.add_child(gold_bar_bot)

	_title_card_hint = _make_label("Klik / [Spasi] untuk masuk ke Kampus Tuguran", _font_cmp, 8, Color(0.70, 0.78, 0.92, 0.85))
	_title_card_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc_vb.add_child(_title_card_hint)


func _make_label(txt: String, font_res: Font, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_res:
		l.add_theme_font_override("font", font_res)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func _make_bar_button(txt: String, border_col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.custom_minimum_size = Vector2(68.0, 18.0)
	if _font_cmp:
		b.add_theme_font_override("font", _font_cmp)
	b.add_theme_font_size_override("font_size", 8)
	b.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.18, 0.96)
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.content_margin_left = 5.0
	sb.content_margin_right = 5.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	b.add_theme_stylebox_override("normal", sb)

	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.14, 0.20, 0.34, 1.0)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b


# ==============================================================================
# PLAYBACK LIFECYCLE
# ==============================================================================

func play_intro(player: Player = null, is_replay: bool = false) -> void:
	_kill_all_tweens()
	_clear_particles()

	_target_player = player if player else _find_player()
	_is_replay = is_replay
	_is_closing_fade = false
	_hero_name = _resolve_hero_name()

	if _target_player and is_instance_valid(_target_player):
		_player_was_locked_before = _target_player.is_input_locked
		_target_player.lock_gameplay_input(true)
	else:
		_player_was_locked_before = false

	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("get_current_bgm_id"):
		_saved_bgm_id = am.get_current_bgm_id() as StringName

	_hologram_lines_full = _build_system_hologram_lines(_hero_name)
	_is_playing = true
	visible = true
	_root_bg.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_title_card_root.visible = false
	_title_card_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_top_bar.visible = true
	_bottom_bar.visible = true
	_refresh_auto_button()

	intro_started.emit()
	_enter_act(1)


func skip_intro() -> void:
	if not _is_playing and not visible:
		return
	_play_sfx(&"ui_click", 0.04)
	_complete_intro(true)


func advance_step() -> void:
	if not _is_playing or _is_closing_fade:
		return

	# Closing Title Card -> finish immediately on click/Space!
	if _current_act > ACT_COUNT:
		_play_sfx(&"ui_click", 0.04)
		_complete_intro(false)
		return

	# If typewriter is still mid-sentence, snap to full sentence instantly!
	if not _typing_done:
		_revealed_chars = float(_full_text.length())
		_typing_done = true
		_narration_label.visible_characters = -1
		_auto_timer = 0.0
		if _current_act == 4:
			_reveal_all_hologram_lines()
		return

	_play_sfx(&"ui_click", 0.06)
	var beats := _get_act_beats(_current_act)
	if _current_beat + 1 < beats.size():
		_current_beat += 1
		_apply_beat(_current_act, _current_beat)
	elif _current_act < ACT_COUNT:
		_enter_act(_current_act + 1)
	else:
		_enter_title_card()


func _complete_intro(was_skipped: bool) -> void:
	_kill_all_tweens()
	_clear_particles()
	_is_playing = false
	_is_closing_fade = false
	visible = false
	_title_card_root.visible = false

	# Restore appropriate BGM cleanly
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_bgm_by_id"):
		if _is_replay and _saved_bgm_id != &"":
			am.play_bgm_by_id(_saved_bgm_id, 0.35)
		else:
			am.play_bgm_by_id(&"campus", 0.40)

	# Unlock player gameplay input unless caller had player locked (e.g., Main Menu / Pause Menu replay)
	if _target_player and is_instance_valid(_target_player):
		if not _player_was_locked_before and not _target_player.is_dead:
			_target_player.unlock_gameplay_input(0.08)

	intro_finished.emit(was_skipped)


# ==============================================================================
# 5-ACT CHOREOGRAPHY & NARRATIVE SCRIPT
# ==============================================================================

func _resolve_hero_name() -> String:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("get_character_appearance"):
		var app: Dictionary = dm.get_character_appearance()
		var raw_name: String = str(app.get("player_name", "")).strip_edges()
		if not raw_name.is_empty():
			return raw_name
	return "Petualang"


func _build_system_hologram_lines(hero: String) -> Array[String]:
	return [
		"[!] SYSTEM NOTIFICATION",
		"MODE    : RANDOM AWAKENING",
		"TARGET  : %s" % hero,
		"STATUS  : MAHASISWA ABADI (BEBAN)",
		"SKILL   : 8 FREE SKILL TREES UNLOCKED",
		"SKRIPSI : ERROR 404 (PENDING)",
		">> SELAMAT! ANDA TERPILIH! <<",
	]


func _get_act_meta(act_idx: int) -> Dictionary:
	match act_idx:
		1:
			return {
				"badge": "ACT 1/5 — SEMESTER 14: STATUS BEBAN",
				"speaker": "BABAK 1 • KAMAR KOS TENGAH MALAM",
				"color": Color(1.0, 0.86, 0.42),
				"bg": INTRO_ASSETS["act1_bg"],
				"sheet": INTRO_ASSETS["act1_sheet"],
				"frame_size": Vector2i(96, 96),
				"sprite_pos": Vector2(216.0, 56.0),
				"sprite_size": Vector2(192.0, 192.0),
				"fps": 4.2,
				"particles": &"dust_steam",
				"bgm": &"main_menu",
			}
		2:
			return {
				"badge": "ACT 2/5 — KRISIS DUNIA: LANGIT TERBELAH",
				"speaker": "BABAK 2 • THE GREAT RIFT",
				"color": Color(1.0, 0.44, 0.56),
				"bg": INTRO_ASSETS["act2_bg"],
				"sheet": INTRO_ASSETS["act2_sheet"],
				"frame_size": Vector2i(160, 120),
				"sprite_pos": Vector2(160.0, 4.0),
				"sprite_size": Vector2(320.0, 240.0),
				"fps": 7.5,
				"particles": &"rift_embers",
				"bgm": &"dungeon_boss",
			}
		3:
			return {
				"badge": "ACT 3/5 — REAKSI SI BEBAN",
				"speaker": "BABAK 3 • POKER FACE & MI INSTAN",
				"color": Color(1.0, 0.90, 0.46),
				"bg": INTRO_ASSETS["act3_bg"],
				"sheet": INTRO_ASSETS["act3_sheet"],
				"frame_size": Vector2i(128, 96),
				"sprite_pos": Vector2(192.0, 58.0),
				"sprite_size": Vector2(256.0, 192.0),
				"fps": 5.0,
				"particles": &"window_sparks",
				"bgm": &"dungeon_boss",
			}
		4:
			return {
				"badge": "ACT 4/5 — [DING!] SISTEM MEMILIH SI BEBAN?!",
				"speaker": "BABAK 4 • RANDOM SYSTEM AWAKENING",
				"color": Color(0.46, 0.94, 1.0),
				"bg": INTRO_ASSETS["act4_bg"],
				"sheet": INTRO_ASSETS["act4_sheet"],
				"frame_size": Vector2i(96, 96),
				"sprite_pos": Vector2(46.0, 50.0),
				"sprite_size": Vector2(192.0, 192.0),
				"fps": 6.5,
				"particles": &"cyan_data",
				"bgm": &"dungeon_boss",
			}
		_:
			return {
				"badge": "ACT 5/5 — DEMI KAMPUS YANG TAK PERNAH NGE-DO AKU",
				"speaker": "BABAK 5 • FAJAR DI GERBANG UNTIDAR",
				"color": Color(1.0, 0.90, 0.36),
				"bg": INTRO_ASSETS["act5_bg"],
				"sheet": INTRO_ASSETS["act5_sheet"],
				"frame_size": Vector2i(112, 112),
				"sprite_pos": Vector2(212.0, 34.0),
				"sprite_size": Vector2(224.0, 224.0),
				"fps": 6.0,
				"particles": &"dawn_leaves",
				"bgm": &"campus",
			}


func _get_act_beats(act_idx: int) -> Array[String]:
	var h: String = _hero_name
	match act_idx:
		1:
			return [
				"Kenalkan, ini %s. Mahasiswa tua... angkatan purba... pejuang skripsi jilid ke-99 yang tak kunjung lulus." % h,
				"Teman seangkatan sudah kerja, nikah, dan pamer cicilan. Sementara %s? Sehari-hari cuma rebahan, ngaduk mi instan, dan hidup tanpa arah." % h,
				"Singkatnya: gelar resminya cuma satu — BEBAN KELUARGA & KAMPUS (NO HOPE).",
			]
		2:
			return [
				"Sampai suatu malam... KRISIS BESAR mendadak mengguncang dunia! Langit retak, portal anomali terbuka di mana-mana!",
				"Monster bermunculan, listrik padam, seluruh lini kehidupan manusia langsung kacau balau. Semua orang panik ketakutan!",
			]
		3:
			return [
				"Di tengah kepanikan dunia... reaksi %s justru sangat datar. Yah, hidupnya memang sudah terlalu beban dan tanpa harapan." % h,
				"Apa bedanya dunia kiamat sama revisi skripsi? Sambil tetap menyeruput mi instan, ia cuma bergumam: 'Lumayan... besok gak perlu bimbingan.'",
			]
		4:
			return [
				"Tiba-tiba, sebuah SISTEM MISTERIUS muncul secara acak di seluruh dunia—memilih manusia secara random untuk diberi kekuatan RPG!",
				"Entah takdir lagi nge-troll atau server semesta lagi error... %s si mahasiswa beban justru ikut terpilih! [SYSTEM AKTIF!]" % h,
			]
		_:
			return [
				"Saat gerbang monster mulai mengancam Kampus Tuguran, %s terdiam... lalu teringat satu hal yang bikin hatinya terenyuh." % h,
				"Walau dia mahasiswa tua paling beban, paling sering bolos, dan skripsinya entah kapan beres... kampus ini tidak pernah tega men-DO dirinya.",
				"'Oke... mungkin aku memang beban. Tapi aku takkan membiarkan siapa pun menyentuh kampusku! Waktunya melindungi UNTIDAR!'",
			]


func _enter_act(act_idx: int) -> void:
	_kill_all_tweens()
	_current_act = act_idx
	_current_beat = 0
	_auto_timer = 0.0

	var meta := _get_act_meta(act_idx)
	_act_badge_label.text = String(meta["badge"])
	_speaker_label.text = String(meta["speaker"])
	_speaker_label.add_theme_color_override("font_color", meta["color"] as Color)
	_update_progress_dots(act_idx)

	# Load 320x180 backdrop (2x Nearest -> 640x360)
	var bg_path: String = String(meta["bg"])
	if ResourceLoader.exists(bg_path):
		_backdrop_rect.texture = load(bg_path) as Texture2D

	# Setup 4-frame animated spritesheet AtlasTexture overlay
	var sh_path: String = String(meta["sheet"])
	var fsz: Vector2i = meta["frame_size"] as Vector2i
	_sheet_frame_size = fsz
	_sheet_frame_count = 4
	_sheet_frame_idx = 0
	_sheet_fps = float(meta["fps"])
	_sheet_timer = 0.0
	if ResourceLoader.exists(sh_path):
		var sh_tex := load(sh_path) as Texture2D
		if sh_tex:
			_sheet_atlas = AtlasTexture.new()
			_sheet_atlas.atlas = sh_tex
			_sheet_atlas.region = Rect2(0.0, 0.0, float(fsz.x), float(fsz.y))
			_sprite_rect.texture = _sheet_atlas
			_sprite_rect.position = meta["sprite_pos"] as Vector2
			_sprite_rect.size = meta["sprite_size"] as Vector2
			_sprite_rect.visible = true

	# Reset per-Act special overlays
	_comedy_tag_panel.visible = (act_idx == 1)
	_speech_bubble_panel.visible = (act_idx == 3)
	_hologram_panel.visible = (act_idx == 4)
	_glitch_container.visible = false
	_flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	_stage_camera.scale = Vector2.ONE
	_stage_camera.position = Vector2.ZERO
	_stage_base_pos = Vector2.ZERO

	# Setup procedural particles
	_setup_particles(meta["particles"] as StringName)

	# Audio & Cinematic Camera Choreography per Act!
	_play_bgm(meta["bgm"] as StringName)
	_play_act_transition_fx(act_idx)

	_apply_beat(act_idx, 0)
	act_changed.emit(act_idx)


func _play_act_transition_fx(act_idx: int) -> void:
	# Soft cross-fade entrance on stage
	_act_fade_overlay.color = Color(0.0, 0.0, 0.0, 0.92)
	var tw_fade := _new_tween()
	tw_fade.tween_property(_act_fade_overlay, "color:a", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	match act_idx:
		1:
			# Gentle slow camera drift across messy kos room
			_stage_camera.scale = Vector2(1.06, 1.06)
			_stage_base_pos = Vector2(-10.0, -4.0)
			_stage_camera.position = _stage_base_pos
			var tw1 := _new_tween()
			tw1.tween_property(self, "_stage_base_pos", Vector2(8.0, 4.0), 11.0).set_trans(Tween.TRANS_SINE)
		2:
			# Dramatic lightning flash + intense screen shake + boss slam SFX!
			_play_sfx(&"boss_slam", 0.04)
			_trigger_shake(7.5, 0.45)
			_flash_overlay.color = Color(1.0, 0.94, 0.98, 0.92)
			var tw_f := _new_tween()
			tw_f.tween_property(_flash_overlay, "color:a", 0.0, 0.36).set_trans(Tween.TRANS_QUAD)
			_stage_camera.scale = Vector2(1.02, 1.02)
			var tw2 := _new_tween()
			tw2.tween_property(_stage_camera, "scale", Vector2(1.10, 1.10), 8.5).set_trans(Tween.TRANS_SINE)
		3:
			# Hilarious dry pickup click contrasting with chaos outside
			_play_sfx(&"item_pickup", -0.10)
			_stage_camera.scale = Vector2(1.03, 1.03)
			var tw3 := _new_tween()
			tw3.tween_property(_stage_camera, "scale", Vector2(1.07, 1.07), 8.0).set_trans(Tween.TRANS_SINE)
		4:
			# Cyan Neon Glitch Burst + Arcane Bolt + Level Up + Hologram Pop-In!
			_play_sfx(&"arcane_bolt", 0.04)
			_play_sfx(&"level_up", 0.02)
			_trigger_shake(4.8, 0.28)
			_flash_overlay.color = Color(0.32, 0.94, 1.0, 0.72)
			var tw_fl := _new_tween()
			tw_fl.tween_property(_flash_overlay, "color:a", 0.0, 0.30)

			# Rapid 3-pulse neon scanline glitch
			_glitch_container.visible = true
			_glitch_container.modulate.a = 1.0
			var tw_gl := _new_tween()
			tw_gl.tween_property(_glitch_container, "position:y", -14.0, 0.07)
			tw_gl.tween_property(_glitch_container, "position:y", 10.0, 0.07)
			tw_gl.tween_property(_glitch_container, "position:y", -6.0, 0.06)
			tw_gl.tween_property(_glitch_container, "modulate:a", 0.0, 0.14)
			tw_gl.tween_callback(func() -> void:
				if _glitch_container and is_instance_valid(_glitch_container):
					_glitch_container.visible = false
					_glitch_container.position = Vector2.ZERO
			)

			# Hologram System Box elastic scale bounce + progressive line reveal!
			_hologram_reveal_count = 1
			_hologram_timer = 0.0
			_update_hologram_display()
			_hologram_panel.scale = Vector2(0.15, 0.15)
			_hologram_panel.modulate.a = 0.0
			var tw_holo := _new_tween()
			tw_holo.set_parallel(true)
			tw_holo.tween_property(_hologram_panel, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw_holo.tween_property(_hologram_panel, "modulate:a", 1.0, 0.22)
		5:
			# Heroic dawn transition: parry_clang + grand slow zoom-in on UNTIDAR Gate!
			_play_sfx(&"parry_clang", 0.05)
			_flash_overlay.color = Color(1.0, 0.92, 0.68, 0.65)
			var tw_f5 := _new_tween()
			tw_f5.tween_property(_flash_overlay, "color:a", 0.0, 0.45)
			_stage_camera.scale = Vector2(1.00, 1.00)
			var tw5 := _new_tween()
			tw5.tween_property(_stage_camera, "scale", Vector2(1.12, 1.12), 11.5).set_trans(Tween.TRANS_SINE)


func _apply_beat(act_idx: int, beat_idx: int) -> void:
	var beats := _get_act_beats(act_idx)
	if beat_idx < 0 or beat_idx >= beats.size():
		return
	_full_text = beats[beat_idx]
	_narration_label.text = _full_text
	_narration_label.visible_characters = 0
	_revealed_chars = 0.0
	_typing_done = false
	_auto_timer = 0.0

	if act_idx == 3 and _speech_bubble_label:
		_speech_bubble_label.text = "..." if beat_idx == 0 else "Besok bimbingan libur kan ya?"
		_speech_bubble_panel.position = Vector2(408.0, 26.0) if beat_idx == 0 else Vector2(364.0, 24.0)
	if act_idx == 4 and beat_idx >= 1:
		_reveal_all_hologram_lines()


func _enter_title_card() -> void:
	_kill_all_tweens()
	_clear_particles()
	_current_act = ACT_COUNT + 1
	_title_card_timer = 0.0
	_top_bar.visible = false
	_bottom_bar.visible = false
	_title_card_root.visible = true
	_title_card_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tw := _new_tween()
	tw.tween_property(_title_card_root, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_QUAD)
	_play_sfx(&"quest_complete", 0.04)
	act_changed.emit(_current_act)


func _start_closing_fade() -> void:
	if _is_closing_fade:
		return
	_is_closing_fade = true
	var tw := _new_tween()
	tw.tween_property(_root_bg, "modulate:a", 0.0, 0.40).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		_complete_intro(false)
	)


# ==============================================================================
# FRAME UPDATE (TYPEWRITER, SPRITESHEET, PARTICLES, SHAKE, AUTO-ADVANCE)
# ==============================================================================

func _process(delta: float) -> void:
	if not visible or not _is_playing:
		return

	_blink_time += delta

	# 1. Closing Title Card auto-hold timer
	if _current_act > ACT_COUNT:
		if not _is_closing_fade:
			_title_card_timer += delta
			if _title_card_hint:
				_title_card_hint.modulate.a = 0.55 + 0.40 * absf(sin(_blink_time * 3.4))
			if _title_card_timer >= TITLE_CARD_HOLD:
				_start_closing_fade()
		return

	# 2. Animated 4-frame pixel-art spritesheet cycle
	if _sheet_atlas and _sheet_frame_count > 1:
		_sheet_timer += delta
		var frame_dur: float = 1.0 / maxf(1.0, _sheet_fps)
		if _sheet_timer >= frame_dur:
			_sheet_timer -= frame_dur
			_sheet_frame_idx = (_sheet_frame_idx + 1) % _sheet_frame_count
			_sheet_atlas.region = Rect2(
				float(_sheet_frame_idx * _sheet_frame_size.x),
				0.0,
				float(_sheet_frame_size.x),
				float(_sheet_frame_size.y)
			)

	# 3. Camera Shake + Base Pan composition
	var shake_off := Vector2.ZERO
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var amp: float = _shake_strength * (_shake_timer / 0.45)
		shake_off = Vector2(
			_particle_rng.randf_range(-amp, amp),
			_particle_rng.randf_range(-amp, amp)
		)
	_stage_camera.position = _stage_base_pos + shake_off

	# 4. Act-specific micro animations
	if _current_act == 1 and _comedy_tag_panel and _comedy_tag_panel.visible:
		_comedy_tag_panel.modulate.a = 0.72 + 0.28 * absf(sin(_blink_time * 3.6))
	elif _current_act == 4 and _hologram_reveal_count < _hologram_lines_full.size():
		_hologram_timer += delta
		if _hologram_timer >= 0.24:
			_hologram_timer = 0.0
			_hologram_reveal_count += 1
			_update_hologram_display()

	# 5. Procedural Pixel Particles
	_update_particles(delta)

	# 6. RPG Typewriter Reveal
	if not _typing_done:
		var prev_int: int = int(_revealed_chars)
		_revealed_chars = minf(float(_full_text.length()), _revealed_chars + TYPEWRITER_CPS * delta)
		var cur_int: int = int(_revealed_chars)
		_narration_label.visible_characters = cur_int
		if _type_sfx_cooldown > 0.0:
			_type_sfx_cooldown -= delta
		elif cur_int > prev_int and cur_int % 4 == 0:
			_play_sfx(&"ui_click", 0.20, 0.22)
			_type_sfx_cooldown = 0.075
		if cur_int >= _full_text.length():
			_typing_done = true
			_narration_label.visible_characters = -1
			_auto_timer = 0.0
	else:
		if _auto_advance:
			_auto_timer += delta
			if _auto_timer >= AUTO_ADVANCE_PAUSE:
				advance_step()

	# 7. Blinking Advance Prompt Arrow
	if _prompt_label:
		_prompt_label.visible = _typing_done
		if _typing_done:
			_prompt_label.modulate.a = 0.45 + 0.55 * absf(sin(_blink_time * 4.8))


# ==============================================================================
# PROCEDURAL PIXEL PARTICLES (LIGHTWEIGHT, GL COMPATIBILITY SAFE)
# ==============================================================================

func _setup_particles(mode: StringName) -> void:
	_clear_particles()
	_particle_mode = mode
	if mode == &"none" or not _particle_layer:
		return

	var count: int = 16
	for _i in range(count):
		var rect := ColorRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sz: float = _particle_rng.randf_range(2.0, 4.0)
		rect.size = Vector2(sz, sz)
		var pos := Vector2(
			_particle_rng.randf_range(0.0, VIEWPORT_SIZE.x),
			_particle_rng.randf_range(0.0, STAGE_H)
		)
		var vel := Vector2.ZERO
		match mode:
			&"dust_steam":
				rect.color = Color(1.0, 0.92, 0.72, _particle_rng.randf_range(0.28, 0.60))
				vel = Vector2(_particle_rng.randf_range(-6.0, 6.0), _particle_rng.randf_range(-16.0, -7.0))
			&"rift_embers":
				rect.color = Color(1.0, 0.36, 0.62, 0.85) if _particle_rng.randf() < 0.55 else Color(0.84, 0.38, 1.0, 0.85)
				vel = Vector2(_particle_rng.randf_range(-28.0, 28.0), _particle_rng.randf_range(24.0, 56.0))
			&"window_sparks":
				rect.color = Color(1.0, 0.62, 0.24, 0.82)
				pos = Vector2(_particle_rng.randf_range(76.0, 560.0), _particle_rng.randf_range(16.0, 155.0))
				vel = Vector2(_particle_rng.randf_range(-18.0, 18.0), _particle_rng.randf_range(-22.0, -8.0))
			&"cyan_data":
				rect.color = Color(0.38, 0.94, 1.0, 0.86) if _particle_rng.randf() < 0.7 else Color(0.84, 0.98, 1.0, 0.90)
				rect.size = Vector2(2.0, _particle_rng.randf_range(4.0, 9.0))
				vel = Vector2(0.0, _particle_rng.randf_range(-48.0, -22.0))
			&"dawn_leaves":
				var is_gold: bool = _particle_rng.randf() < 0.60
				rect.color = Color(1.0, 0.90, 0.42, 0.85) if is_gold else Color(0.46, 0.86, 0.46, 0.90)
				rect.size = Vector2(3.0, 2.0) if not is_gold else Vector2(2.0, 2.0)
				vel = Vector2(_particle_rng.randf_range(-56.0, -26.0), _particle_rng.randf_range(-10.0, 14.0))
		rect.position = pos
		_particle_layer.add_child(rect)
		_particles.append({"node": rect, "vel": vel})


func _update_particles(delta: float) -> void:
	for p in _particles:
		var r := p["node"] as ColorRect
		if not r or not is_instance_valid(r):
			continue
		var v: Vector2 = p["vel"] as Vector2
		r.position += v * delta
		if r.position.y < -10.0:
			r.position.y = STAGE_H + 6.0
			r.position.x = _particle_rng.randf_range(0.0, VIEWPORT_SIZE.x)
		elif r.position.y > STAGE_H + 10.0:
			r.position.y = -6.0
			r.position.x = _particle_rng.randf_range(0.0, VIEWPORT_SIZE.x)
		if r.position.x < -10.0:
			r.position.x = VIEWPORT_SIZE.x + 6.0
			r.position.y = _particle_rng.randf_range(0.0, STAGE_H)
		elif r.position.x > VIEWPORT_SIZE.x + 10.0:
			r.position.x = -6.0
			r.position.y = _particle_rng.randf_range(0.0, STAGE_H)


func _clear_particles() -> void:
	for p in _particles:
		var r := p.get("node") as ColorRect
		if r and is_instance_valid(r):
			r.queue_free()
	_particles.clear()


# ==============================================================================
# INPUT HANDLING & HELPERS
# ==============================================================================

func _input(event: InputEvent) -> void:
	if not visible or not _is_playing:
		return

	if event is InputEventKey:
		var ek := event as InputEventKey
		if not ek.pressed or ek.echo:
			return
		if ek.physical_keycode == KEY_ESCAPE or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			skip_intro()
			get_viewport().set_input_as_handled()
			return
		if (
			ek.physical_keycode == KEY_SPACE
			or ek.physical_keycode == KEY_ENTER
			or ek.physical_keycode == KEY_KP_ENTER
			or ek.physical_keycode == KEY_E
			or event.is_action_pressed("ui_accept")
			or event.is_action_pressed("interact")
		):
			advance_step()
			get_viewport().set_input_as_handled()
			return
		# Swallow all other gameplay hotkeys (I/Q/M/T/J/R/V/etc.) while cutscene is open!
		get_viewport().set_input_as_handled()


func _on_stage_gui_input(event: InputEvent) -> void:
	if not visible or not _is_playing:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			advance_step()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			advance_step()
			get_viewport().set_input_as_handled()


func _on_auto_btn_pressed() -> void:
	_auto_advance = not _auto_advance
	_auto_timer = 0.0
	_refresh_auto_button()
	_play_sfx(&"ui_click", 0.06)


func _on_skip_btn_pressed() -> void:
	skip_intro()


func _refresh_auto_button() -> void:
	if _auto_btn:
		_auto_btn.text = "Auto: ON" if _auto_advance else "Auto: OFF"


func _update_progress_dots(active_act: int) -> void:
	for i in range(_progress_dots.size()):
		var act_num: int = i + 1
		if act_num == active_act:
			_progress_dots[i].color = Color(1.0, 0.88, 0.34, 1.0)
		elif act_num < active_act:
			_progress_dots[i].color = Color(0.42, 0.86, 1.0, 0.90)
		else:
			_progress_dots[i].color = Color(0.24, 0.28, 0.38, 0.90)


func _update_hologram_display() -> void:
	if not _hologram_text_label:
		return
	var shown: PackedStringArray = PackedStringArray()
	var lim: int = mini(_hologram_reveal_count, _hologram_lines_full.size())
	for i in range(lim):
		shown.append(_hologram_lines_full[i])
	_hologram_text_label.text = "\n".join(shown)


func _reveal_all_hologram_lines() -> void:
	_hologram_reveal_count = _hologram_lines_full.size()
	_update_hologram_display()


func _trigger_shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)


func _new_tween() -> Tween:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_active_tweens.append(tw)
	return tw


func _kill_all_tweens() -> void:
	for tw in _active_tweens:
		if tw and tw.is_valid():
			tw.kill()
	_active_tweens.clear()


func _play_bgm(bgm_id: StringName) -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_bgm_by_id"):
		am.play_bgm_by_id(bgm_id, 0.35)


func _play_sfx(sfx_id: StringName, pitch_jitter: float = 0.04, vol_scale: float = 1.0) -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(sfx_id, pitch_jitter, vol_scale)


func _find_player() -> Player:
	if not is_inside_tree():
		return null
	var players := get_tree().get_nodes_in_group(&"player")
	if not players.is_empty():
		return players[0] as Player
	return null
