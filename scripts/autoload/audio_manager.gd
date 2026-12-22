extends Node

## AudioManager.gd
## Manages BGM and SFX playback, volume control, event-driven RPG sound triggers,
## and browser/mobile audio unlocking.
## Runs in PROCESS_MODE_ALWAYS so audio keeps playing regardless of pause state.

signal audio_unlocked
signal bgm_changed(bgm_id: StringName)

const SFX_POOL_SIZE: int = 8

const DEFAULT_BGM_ID: StringName = &"campus"

const BGM_REGISTRY: Dictionary = {
	&"main_menu": "res://assets/audio/bgm/bgm_main_menu.ogg",
	&"campus": "res://assets/audio/bgm/bgm_campus.ogg",
	&"wilds": "res://assets/audio/bgm/bgm_wilds.ogg",
	&"combat_arena": "res://assets/audio/bgm/bgm_combat_arena.ogg",
	&"dungeon_boss": "res://assets/audio/bgm/bgm_dungeon_boss.ogg",
	&"ro_plains": "res://assets/audio/bgm/bgm_ro_plains.ogg",
	&"ro_forest": "res://assets/audio/bgm/bgm_ro_forest.ogg",
	&"ro_desert": "res://assets/audio/bgm/bgm_ro_desert.ogg",
	&"endless_spire": "res://assets/audio/bgm/bgm_endless_spire.ogg",
}

const SFX_REGISTRY: Dictionary = {
	&"sword_swing": "res://assets/audio/sfx/sfx_sword_swing.wav",
	&"hit_enemy": "res://assets/audio/sfx/sfx_hit_enemy.wav",
	&"player_hurt": "res://assets/audio/sfx/sfx_player_hurt.wav",
	&"dodge_roll": "res://assets/audio/sfx/sfx_dodge_roll.wav",
	&"enemy_defeated": "res://assets/audio/sfx/sfx_enemy_defeated.wav",
	&"boss_slam": "res://assets/audio/sfx/sfx_boss_slam.wav",
	&"item_pickup": "res://assets/audio/sfx/sfx_item_pickup.wav",
	&"potion_heal": "res://assets/audio/sfx/sfx_potion_heal.wav",
	&"equip_item": "res://assets/audio/sfx/sfx_equip_item.wav",
	&"chest_open": "res://assets/audio/sfx/sfx_chest_open.wav",
	&"door_open": "res://assets/audio/sfx/sfx_door_open.wav",
	&"door_locked": "res://assets/audio/sfx/sfx_door_locked.wav",
	&"level_up": "res://assets/audio/sfx/sfx_level_up.wav",
	&"quest_complete": "res://assets/audio/sfx/sfx_quest_complete.wav",
	&"ui_click": "res://assets/audio/sfx/sfx_ui_click.wav",
	&"parry_clang": "res://assets/audio/sfx/sfx_parry_clang.wav",
	&"arcane_bolt": "res://assets/audio/sfx/sfx_arcane_bolt.wav",
	&"crate_break": "res://assets/audio/sfx/sfx_crate_break.wav",
	&"whirlwind": "res://assets/audio/sfx/sfx_whirlwind.wav",
	&"footstep": "res://assets/audio/sfx/sfx_footstep.wav",
	&"card_drop": "res://assets/audio/sfx/sfx_card_drop.wav",
	&"pet_happy": "res://assets/audio/sfx/sfx_pet_happy.wav",
	&"fishing_splash": "res://assets/audio/sfx/sfx_fishing_splash.wav",
}

var _bgm_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_pool_index: int = 0
var _audio_unlocked: bool = false
var _bgm_tween: Tween = null

var _bgm_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _current_bgm_id: StringName = &""
var _active_level_bgm_id: StringName = &"campus"

var master_volume: float = 1.0
var bgm_volume: float = 1.0
var sfx_volume: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_audio_players()
	_connect_event_bus()
	print("[AudioManager] Initialized with %d SFX pool channels." % SFX_POOL_SIZE)


func _exit_tree() -> void:
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
		_bgm_tween = null
	if _bgm_player:
		_bgm_player.stop()
		_bgm_player.stream = null
	for sfx_p in _sfx_players:
		if sfx_p:
			sfx_p.stop()
			sfx_p.stream = null
	_bgm_cache.clear()
	_sfx_cache.clear()


func _setup_audio_players() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.bus = &"Master"
	add_child(_bgm_player)

	for i in range(SFX_POOL_SIZE):
		var sfx := AudioStreamPlayer.new()
		sfx.name = "SFXPlayer_%d" % i
		sfx.bus = &"Master"
		add_child(sfx)
		_sfx_players.append(sfx)


func _connect_event_bus() -> void:
	var eb := get_node_or_null("/root/EventBus")
	if not eb:
		return
	if eb.has_signal("damage_dealt") and not eb.damage_dealt.is_connected(_on_damage_dealt):
		eb.damage_dealt.connect(_on_damage_dealt)
	if eb.has_signal("enemy_defeated") and not eb.enemy_defeated.is_connected(_on_enemy_defeated):
		eb.enemy_defeated.connect(_on_enemy_defeated)
	if eb.has_signal("player_leveled_up") and not eb.player_leveled_up.is_connected(_on_player_leveled_up):
		eb.player_leveled_up.connect(_on_player_leveled_up)
	if eb.has_signal("item_collected") and not eb.item_collected.is_connected(_on_item_collected):
		eb.item_collected.connect(_on_item_collected)
	if eb.has_signal("equipment_changed") and not eb.equipment_changed.is_connected(_on_equipment_changed):
		eb.equipment_changed.connect(_on_equipment_changed)
	if eb.has_signal("quest_accepted") and not eb.quest_accepted.is_connected(_on_quest_accepted):
		eb.quest_accepted.connect(_on_quest_accepted)
	if eb.has_signal("quest_completed") and not eb.quest_completed.is_connected(_on_quest_completed):
		eb.quest_completed.connect(_on_quest_completed)
	if eb.has_signal("quest_reward_claimed") and not eb.quest_reward_claimed.is_connected(_on_quest_completed):
		eb.quest_reward_claimed.connect(_on_quest_completed)
	if eb.has_signal("dialogue_started") and not eb.dialogue_started.is_connected(_on_ui_trigger):
		eb.dialogue_started.connect(_on_ui_trigger)
	if eb.has_signal("info_panel_requested") and not eb.info_panel_requested.is_connected(_on_info_panel_trigger):
		eb.info_panel_requested.connect(_on_info_panel_trigger)
	if eb.has_signal("game_state_changed") and not eb.game_state_changed.is_connected(_on_game_state_changed):
		eb.game_state_changed.connect(_on_game_state_changed)


func _on_damage_dealt(target: Node2D, _amount: int, _is_critical: bool) -> void:
	if target is Player:
		play_sfx_by_id(&"player_hurt", 0.06)
	else:
		play_sfx_by_id(&"hit_enemy", 0.08)


func _on_enemy_defeated(_enemy_id: StringName) -> void:
	play_sfx_by_id(&"enemy_defeated", 0.05)


func _on_player_leveled_up(_new_level: int, _stat_points: int) -> void:
	play_sfx_by_id(&"level_up")


func _on_item_collected(_item_id: StringName, _amount: int) -> void:
	play_sfx_by_id(&"item_pickup", 0.06)


func _on_equipment_changed(_slot: StringName, _item_data: Resource) -> void:
	play_sfx_by_id(&"equip_item", 0.04)


func _on_quest_accepted(_quest_id: StringName) -> void:
	play_sfx_by_id(&"ui_click")


func _on_quest_completed(_quest_id: StringName) -> void:
	play_sfx_by_id(&"quest_complete")


func _on_ui_trigger(_id: StringName) -> void:
	play_sfx_by_id(&"ui_click")


func _on_info_panel_trigger(_title: String, _content: String) -> void:
	play_sfx_by_id(&"ui_click")


func _on_game_state_changed(_previous_state: int, new_state: int) -> void:
	if new_state == 1: # GameState.MAIN_MENU
		play_bgm_by_id(&"main_menu", 0.35)
	elif new_state == 2: # GameState.PLAYING
		if _active_level_bgm_id != &"" and (_current_bgm_id != _active_level_bgm_id or not _bgm_player.playing):
			play_bgm_by_id(_active_level_bgm_id, 0.35)
	elif new_state == 5: # GameState.GAME_OVER
		stop_bgm(0.35)


func set_level_bgm(bgm_id: StringName, fade_duration: float = 0.45) -> void:
	var resolved_id: StringName = bgm_id
	if not BGM_REGISTRY.has(resolved_id):
		push_warning("[AudioManager] Unknown level BGM '%s' — falling back to '%s'." % [String(bgm_id), String(DEFAULT_BGM_ID)])
		resolved_id = DEFAULT_BGM_ID
	_active_level_bgm_id = resolved_id
	var gm := get_node_or_null("/root/GameManager")
	if gm and "current_state" in gm and gm.current_state == 1: # Keep Main Menu BGM while on title screen
		return
	play_bgm_by_id(resolved_id, fade_duration)


func get_bgm_stream(bgm_id: StringName) -> AudioStream:
	if _bgm_cache.has(bgm_id):
		return _bgm_cache[bgm_id] as AudioStream
	var path: String = String(BGM_REGISTRY.get(bgm_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_bgm_cache[bgm_id] = stream
	return stream


func get_sfx_stream(sfx_id: StringName) -> AudioStream:
	if _sfx_cache.has(sfx_id):
		return _sfx_cache[sfx_id] as AudioStream
	var path: String = String(SFX_REGISTRY.get(sfx_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream:
		_sfx_cache[sfx_id] = stream
	return stream


func play_bgm_by_id(bgm_id: StringName, fade_duration: float = 0.5) -> bool:
	var resolved_id: StringName = bgm_id
	var stream := get_bgm_stream(resolved_id)
	if not stream and resolved_id != DEFAULT_BGM_ID:
		push_warning("[AudioManager] BGM '%s' missing or unregistered — falling back to '%s'." % [String(bgm_id), String(DEFAULT_BGM_ID)])
		resolved_id = DEFAULT_BGM_ID
		stream = get_bgm_stream(resolved_id)
	if not stream:
		return false
	if _current_bgm_id == resolved_id and _bgm_player and _bgm_player.playing:
		return true
	_current_bgm_id = resolved_id
	play_bgm(stream, fade_duration)
	bgm_changed.emit(resolved_id)
	return true


func play_sfx_by_id(sfx_id: StringName, pitch_variance: float = 0.0, volume_scale: float = 1.0) -> bool:
	var stream := get_sfx_stream(sfx_id)
	if not stream:
		return false
	play_sfx(stream, pitch_variance, volume_scale)
	return true


func get_current_bgm_id() -> StringName:
	return _current_bgm_id


func play_bgm(stream: AudioStream, fade_duration: float = 0.5) -> void:
	if not stream:
		push_warning("[AudioManager] Attempted to play null BGM stream.")
		return

	if _bgm_player.stream == stream and _bgm_player.playing:
		return

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
		_bgm_tween = null

	if fade_duration > 0.0 and _bgm_player.playing and is_inside_tree():
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(_bgm_player, "volume_db", -40.0, fade_duration)
		_bgm_tween.tween_callback(func() -> void:
			_bgm_player.stream = stream
			_bgm_player.play()
			_bgm_tween = create_tween()
			_bgm_tween.tween_property(_bgm_player, "volume_db", _get_bgm_db(), fade_duration)
		)
	else:
		_bgm_player.stream = stream
		_bgm_player.volume_db = _get_bgm_db()
		_bgm_player.play()


func stop_bgm(fade_duration: float = 0.5) -> void:
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
		_bgm_tween = null

	if not _bgm_player.playing:
		_current_bgm_id = &""
		return

	_current_bgm_id = &""
	if fade_duration > 0.0 and is_inside_tree():
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(_bgm_player, "volume_db", -40.0, fade_duration)
		_bgm_tween.tween_callback(func() -> void:
			_bgm_player.stop()
			_bgm_player.volume_db = _get_bgm_db()
		)
	else:
		_bgm_player.stop()


func play_sfx(stream: AudioStream, pitch_variance: float = 0.0, volume_scale: float = 1.0) -> void:
	if not stream:
		push_warning("[AudioManager] Attempted to play null SFX stream.")
		return

	var player: AudioStreamPlayer = _sfx_players[_sfx_pool_index]
	_sfx_pool_index = (_sfx_pool_index + 1) % SFX_POOL_SIZE

	player.stream = stream
	var effective_linear: float = clampf(sfx_volume * volume_scale, 0.0, 1.5)
	player.volume_db = -80.0 if effective_linear <= 0.001 else linear_to_db(effective_linear)
	if pitch_variance > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	else:
		player.pitch_scale = 1.0

	player.play()


func _get_bgm_db() -> float:
	if bgm_volume <= 0.001:
		return -80.0
	return linear_to_db(bgm_volume)


func _get_sfx_db() -> float:
	if sfx_volume <= 0.001:
		return -80.0
	return linear_to_db(sfx_volume)


func set_master_volume(volume_percent: float) -> void:
	master_volume = clampf(volume_percent, 0.0, 1.0)
	set_bus_volume(&"Master", master_volume)


func set_bgm_volume(volume_percent: float) -> void:
	bgm_volume = clampf(volume_percent, 0.0, 1.0)
	var bgm_bus := AudioServer.get_bus_index(&"BGM")
	if bgm_bus >= 0:
		set_bus_volume(&"BGM", bgm_volume)
	if _bgm_player:
		_bgm_player.volume_db = _get_bgm_db()


func set_sfx_volume(volume_percent: float) -> void:
	sfx_volume = clampf(volume_percent, 0.0, 1.0)
	var sfx_bus := AudioServer.get_bus_index(&"SFX")
	if sfx_bus >= 0:
		set_bus_volume(&"SFX", sfx_volume)
	var db := _get_sfx_db()
	for sfx_p in _sfx_players:
		if sfx_p:
			sfx_p.volume_db = db


func get_audio_settings() -> Dictionary:
	return {
		"master": master_volume,
		"bgm": bgm_volume,
		"sfx": sfx_volume
	}


func apply_audio_settings(settings: Dictionary) -> void:
	if settings.has("master"):
		set_master_volume(float(settings["master"]))
	if settings.has("bgm"):
		set_bgm_volume(float(settings["bgm"]))
	if settings.has("sfx"):
		set_sfx_volume(float(settings["sfx"]))


func set_bus_volume(bus_name: StringName, volume_percent: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		push_warning("[AudioManager] Audio bus not found: %s" % bus_name)
		return

	var clamped := clampf(volume_percent, 0.0, 1.0)
	if clamped <= 0.001:
		AudioServer.set_bus_mute(bus_index, true)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(clamped))


func _input(event: InputEvent) -> void:
	if _audio_unlocked:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if event.is_pressed():
			unlock_audio()


func unlock_audio() -> void:
	if _audio_unlocked:
		return
	_audio_unlocked = true
	apply_audio_settings(get_audio_settings())
	audio_unlocked.emit()
	print("[AudioManager] Web/Mobile Audio context unlocked.")


func is_audio_unlocked() -> bool:
	return _audio_unlocked
