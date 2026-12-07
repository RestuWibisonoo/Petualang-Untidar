extends SceneTree

## build_class_skill_resources.gd
## Generates all data-driven .tres resources for the Class, Collectible Skill Book,
## Customizable Skill Tree, and Class Weapon systems cleanly via ResourceSaver:
## - 34 SkillData resources in resources/skills/
## - 4 ClassData resources in resources/classes/
## - 3 Class Emblem ItemData resources in resources/items/
## - 10 Collectible Skill Book ItemData resources in resources/items/
## - 4 Class Weapon EquipmentData resources in resources/equipment/
##
## Run via: godot --headless --path . --script scripts/tools/build_class_skill_resources.gd

func _init() -> void:
	_ensure_dirs()
	_build_all_skills()
	_build_all_classes()
	_build_emblem_and_book_items()
	_build_class_weapons()
	print("[ClassSkillBuilder] Completed generating all Class, Skill, Book, Emblem, & Weapon .tres resources!")
	quit(0)


func _ensure_dirs() -> void:
	for rel in ["resources/skills", "resources/classes", "resources/items", "resources/equipment"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + rel))


func _save_res(res: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(res, path)
	if err != OK:
		printerr("[ClassSkillBuilder] Failed saving %s (err=%d)" % [path, err])


func _mk_skill(
	sid: StringName,
	sname: String,
	desc: String,
	icon_path: String,
	cat: SkillData.SkillCategory,
	compat: Array[StringName],
	is_book: bool,
	cost: float = 0.0,
	cd: float = 0.0,
	dmg_mult: float = 1.0,
	kb: float = 0.0,
	rng: float = 0.0,
	eff: StringName = &"",
	accent: Color = Color(0.46, 0.88, 1.0),
	passives: Dictionary = {}
) -> void:
	var s := SkillData.new()
	s.skill_id = sid
	s.skill_name = sname
	s.description = desc
	if ResourceLoader.exists(icon_path):
		s.icon = load(icon_path) as Texture2D
	s.skill_category = cat
	s.compatible_classes = compat
	s.is_book_skill = is_book
	s.stamina_cost = cost
	s.cooldown = cd
	s.damage_multiplier = dmg_mult
	s.knockback = kb
	s.range_or_radius = rng
	s.effect_id = eff
	s.accent_color = accent
	s.passive_bonuses = passives
	_save_res(s, "res://resources/skills/%s.tres" % String(sid))


func _build_all_skills() -> void:
	var AP := SkillData.SkillCategory.ACTIVE_PRIMARY
	var AU := SkillData.SkillCategory.ACTIVE_ULTIMATE
	var PS := SkillData.SkillCategory.PASSIVE

	# --- 6 CORE CLASS ACTIVE SKILLS ---
	_mk_skill(
		&"arcane_bolt", "Arcane Bolt",
		"Menembakkan proyektil energi sihir cepat yang mengincar musuh & saklar kristal jarak jauh.",
		"res://assets/skills/skill_arcane_bolt.png", AP, [&"any"], false,
		18.0, 1.1, 1.2, 130.0, 240.0, &"arcane_bolt", Color(0.56, 0.88, 1.0)
	)
	_mk_skill(
		&"whirlwind_slash", "Whirlwind Slash",
		"Tebasan pedang berputar 360° yang menyapu seluruh musuh di sekitar dengan knockback kuat.",
		"res://assets/skills/skill_whirlwind_slash.png", AU, [&"novice", &"swordsman"], false,
		28.0, 3.2, 1.45, 240.0, 56.0, &"whirlwind_slash", Color(0.38, 0.92, 1.0)
	)
	_mk_skill(
		&"sword_wave", "Sword Wave",
		"Mengayunkan gelombang sabit energi pedang ke depan yang menembus banyak musuh sekaligus.",
		"res://assets/skills/skill_sword_wave.png", AP, [&"swordsman"], false,
		20.0, 1.6, 1.45, 165.0, 190.0, &"sword_wave", Color(1.0, 0.78, 0.30)
	)
	_mk_skill(
		&"shadow_step", "Shadow Step",
		"Blink bayangan secepat kilat menembus ke sisi target dengan i-frame singkat & tebasan kritikal instan!",
		"res://assets/skills/skill_shadow_step.png", AP, [&"assassin"], false,
		18.0, 2.2, 1.55, 110.0, 125.0, &"shadow_step", Color(0.72, 0.44, 1.0)
	)
	_mk_skill(
		&"phantom_flurry", "Phantom Flurry",
		"Melepaskan 4 tebasan bayangan beruntun super cepat di area depan dengan peluang Critical tinggi!",
		"res://assets/skills/skill_phantom_flurry.png", AU, [&"assassin"], false,
		26.0, 3.4, 1.85, 150.0, 62.0, &"phantom_flurry", Color(0.46, 0.96, 0.78)
	)
	_mk_skill(
		&"arcane_nova", "Arcane Nova",
		"Ledakan cincin sihir 360° berkekuatan tinggi yang menghempaskan musuh & mengaktifkan kristal sekitar.",
		"res://assets/skills/skill_arcane_nova.png", AU, [&"mage"], false,
		30.0, 3.4, 1.65, 270.0, 68.0, &"arcane_nova", Color(0.68, 0.50, 1.0)
	)

	# --- 7 ACTIVE BOOK SKILLS (GRIMOIRE TOMES) ---
	_mk_skill(
		&"flame_cleave", "Flame Cleave",
		"Tebasan api raksasa berbentuk sabit ke depan yang membakar musuh (Burn DoT 3 detik).",
		"res://assets/skills/skill_flame_cleave.png", AP, [&"swordsman"], true,
		22.0, 2.4, 1.65, 190.0, 72.0, &"flame_cleave", Color(1.0, 0.48, 0.22)
	)
	_mk_skill(
		&"aegis_shockwave", "Aegis Shockwave",
		"Hantaman perisai 360° yang menggetarkan tanah & memicu STUN 1.0 detik pada musuh sekitar!",
		"res://assets/skills/skill_aegis_shockwave.png", AU, [&"swordsman"], true,
		28.0, 4.2, 1.40, 250.0, 66.0, &"aegis_shockwave", Color(1.0, 0.84, 0.34)
	)
	_mk_skill(
		&"venom_kunai", "Venom Kunai",
		"Melempar 3 kunai kipas berlapis racun (Poison DoT 3 detik) yang dapat memicu saklar kristal.",
		"res://assets/skills/skill_venom_kunai.png", AP, [&"assassin"], true,
		18.0, 1.8, 0.92, 95.0, 210.0, &"venom_kunai", Color(0.36, 0.94, 0.46)
	)
	_mk_skill(
		&"mirage_strike", "Mirage Strike",
		"Melesat menembus musuh lalu memicu ledakan tebasan silang tertunda 0.25 detik kemudian!",
		"res://assets/skills/skill_mirage_strike.png", AP, [&"assassin", &"swordsman"], true,
		24.0, 2.8, 1.75, 170.0, 118.0, &"mirage_strike", Color(0.80, 0.52, 1.0)
	)
	_mk_skill(
		&"meteor_flare", "Meteor Flare",
		"Menembakkan bola api raksasa yang meledak AoE saat mengenai target & meninggalkan Burn DoT 3 detik.",
		"res://assets/skills/skill_meteor_flare.png", AU, [&"mage"], true,
		32.0, 3.8, 1.90, 230.0, 220.0, &"meteor_flare", Color(1.0, 0.42, 0.22)
	)
	_mk_skill(
		&"frost_lance", "Frost Lance",
		"Tombak es berkecepatan tinggi yang menembus banyak musuh (piercing) & memperlambat 45% selama 3 detik.",
		"res://assets/skills/skill_frost_lance.png", AP, [&"mage"], true,
		20.0, 2.0, 1.50, 120.0, 270.0, &"frost_lance", Color(0.46, 0.88, 1.0)
	)
	_mk_skill(
		&"second_wind", "Second Wind",
		"Skill Universal: memancarkan aura pemulihan yang mengembalikan 35% Max HP & +40 Stamina seketika!",
		"res://assets/skills/skill_second_wind.png", AP, [&"any"], true,
		10.0, 8.0, 0.0, 0.0, 48.0, &"second_wind", Color(0.36, 0.98, 0.62)
	)

	# --- 3 PASSIVE BOOK SKILLS (GRIMOIRE TOMES) ---
	_mk_skill(
		&"vampiric_edge", "Vampiric Edge",
		"Pasif Grimoire: Memulihkan +6 HP setiap mendaratkan Critical hit atau mengalahkan musuh.",
		"res://assets/skills/skill_vampiric_edge.png", PS, [&"assassin", &"swordsman"], true,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.96, 0.28, 0.42),
		{"lifesteal_on_crit_or_kill": 6}
	)
	_mk_skill(
		&"overcharge_mastery", "Overcharge Mastery",
		"Pasif Grimoire: Mengurangi Cooldown semua skill -20% & meningkatkan +15% Skill Damage.",
		"res://assets/skills/skill_overcharge_mastery.png", PS, [&"mage", &"any"], true,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.46, 0.88, 1.0),
		{"skill_cd_mult": -0.20, "skill_damage_mult": 0.15}
	)
	_mk_skill(
		&"fortune_seeker", "Fortune Seeker",
		"Pasif Universal: Meningkatkan perolehan +30% Koin & +20% EXP dari musuh dan peti harta.",
		"res://assets/skills/skill_fortune_seeker.png", PS, [&"any"], true,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(1.0, 0.86, 0.28),
		{"gold_mult": 0.30, "exp_mult": 0.20}
	)

	# --- NOVICE STARTER TREE PASSIVES (3) ---
	_mk_skill(
		&"novice_vitality", "Adventurer Vitality",
		"Latihan fisik dasar petualang: +15 Max HP & +1 DEF.",
		"res://assets/skills/skill_passive_vitality.png", PS, [&"novice"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.94, 0.42, 0.48),
		{"hp": 15, "def": 1}
	)
	_mk_skill(
		&"novice_strength", "Basic Swordsmanship",
		"Dasar ayunan senjata yang presisi: +3 ATK & +5% Crit Chance.",
		"res://assets/skills/skill_passive_blade.png", PS, [&"novice"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(1.0, 0.72, 0.36),
		{"atk": 3, "crit_chance": 0.05}
	)
	_mk_skill(
		&"novice_endurance", "Swift Footwork",
		"Kelincahan dasar: +15 Max Stamina & +8 Kecepatan Gerak.",
		"res://assets/skills/skill_passive_speed.png", PS, [&"novice"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.46, 0.92, 0.76),
		{"stamina": 15.0, "speed": 8.0}
	)

	# --- SWORDSMAN TREE PASSIVES (5) ---
	_mk_skill(
		&"iron_guard", "Iron Guard",
		"Posisi bertahan baja: Guard [F] -30% biaya stamina, +12% reduksi damage, & +2 DEF.",
		"res://assets/skills/skill_passive_guard.png", PS, [&"swordsman"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.56, 0.78, 1.0),
		{"def": 2, "guard_stamina_mult": -0.30, "guard_damage_reduction_bonus": 0.12}
	)
	_mk_skill(
		&"blade_edge", "Blade Edge",
		"Mengasah ketajaman bilah: +4 ATK & +12% damage serangan Combo 3-Hit.",
		"res://assets/skills/skill_passive_blade.png", PS, [&"swordsman"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(1.0, 0.62, 0.34),
		{"atk": 4, "combo_damage_mult": 0.12}
	)
	_mk_skill(
		&"riposte_mastery", "Riposte Mastery",
		"Setelah mendaratkan Perfect Parry [F], serangan berikutnya dijamin Critical (+100% Crit) & pulihkan +10 HP!",
		"res://assets/skills/skill_passive_guard.png", PS, [&"swordsman"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(1.0, 0.86, 0.38),
		{"parry_crit_bonus": 1.0, "parry_heal": 10}
	)
	_mk_skill(
		&"titan_cleave", "Titan Cleave",
		"Memperkuat Heavy Cleave [L]: +28% damage & +8 px jangkauan tebasan berat.",
		"res://assets/skills/skill_passive_blade.png", PS, [&"swordsman"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(1.0, 0.50, 0.28),
		{"heavy_damage_mult": 0.28, "heavy_radius_bonus": 8.0}
	)
	_mk_skill(
		&"blade_tempest", "Blade Tempest",
		"Penguasaan pusaran pedang: +14 px radius AoE Whirlwind/Ultimate & -18% Cooldown skill.",
		"res://assets/skills/skill_whirlwind_slash.png", PS, [&"swordsman"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.46, 0.94, 1.0),
		{"aoe_radius_bonus": 14.0, "skill_cd_mult": -0.18}
	)

	# --- ASSASSIN TREE PASSIVES (5) ---
	_mk_skill(
		&"fleetfoot", "Fleetfoot",
		"Langkah secepat angin: Cooldown Dash [Spasi] -25%, hemat 25% stamina Dash, & +8 SPD.",
		"res://assets/skills/skill_passive_speed.png", PS, [&"assassin"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.42, 0.94, 0.78),
		{"dash_cd_mult": -0.25, "dash_stamina_mult": -0.25, "speed": 8.0}
	)
	_mk_skill(
		&"keen_instinct", "Keen Instinct",
		"Naluri pembidik titik lemah: +10% Crit Chance & +2 ATK.",
		"res://assets/skills/skill_passive_crit.png", PS, [&"assassin"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(1.0, 0.44, 0.56),
		{"crit_chance": 0.10, "atk": 2}
	)
	_mk_skill(
		&"ambush", "Ambush",
		"Serangan dalam 2.5 detik setelah Dash [Spasi] atau Shadow Step mendapat bonus +35% Crit Chance!",
		"res://assets/skills/skill_passive_crit.png", PS, [&"assassin"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.80, 0.50, 1.0),
		{"ambush_crit_bonus": 0.35}
	)
	_mk_skill(
		&"lethal_precision", "Lethal Precision",
		"Ketepatan mematikan: +30% Critical Damage Multiplier & +5% Crit Chance.",
		"res://assets/skills/skill_passive_crit.png", PS, [&"assassin"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(1.0, 0.38, 0.48),
		{"crit_damage_mult": 0.30, "crit_chance": 0.05}
	)
	_mk_skill(
		&"nightblade_dance", "Nightblade Dance",
		"Tarian bilah malam: +18% Skill Damage, +10% Attack Speed, & -15% Cooldown skill.",
		"res://assets/skills/skill_phantom_flurry.png", PS, [&"assassin"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.62, 0.96, 0.82),
		{"skill_damage_mult": 0.18, "attack_speed_mult": 0.10, "skill_cd_mult": -0.15}
	)

	# --- MAGE TREE PASSIVES (5) ---
	_mk_skill(
		&"mana_flow", "Mana Flow",
		"Aliran mana harmonis: -20% biaya Stamina/Mana semua skill & +25% regenerasi Stamina.",
		"res://assets/skills/skill_passive_arcane.png", PS, [&"mage"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.46, 0.86, 1.0),
		{"skill_cost_mult": -0.20, "stamina_regen_mult": 0.25}
	)
	_mk_skill(
		&"spellcraft", "Spellcraft",
		"Konstruksi mantra tingkat lanjut: +18% Skill Damage & +4 Skill Power.",
		"res://assets/skills/skill_passive_arcane.png", PS, [&"mage"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.72, 0.56, 1.0),
		{"skill_damage_mult": 0.18, "skill_power": 4}
	)
	_mk_skill(
		&"arcane_resonance", "Arcane Resonance",
		"Setiap serangan skill aktif yang mengenai musuh memulihkan +8 Stamina/Mana seketika!",
		"res://assets/skills/skill_passive_arcane.png", PS, [&"mage"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.50, 0.94, 1.0),
		{"arcane_hit_stamina_restore": 8.0}
	)
	_mk_skill(
		&"twin_cast_mastery", "Twin Cast Mastery",
		"Mantra ganda: Menambah +1 proyektil ekstra pada skill proyektil & +12 px radius ledakan AoE!",
		"res://assets/skills/skill_arcane_bolt.png", PS, [&"mage"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.58, 0.88, 1.0),
		{"twin_cast_bonus": 1, "aoe_radius_bonus": 12.0}
	)
	_mk_skill(
		&"astral_overload", "Astral Overload",
		"Puncak kekuatan astral: +22% Skill Damage, +14 px radius Arcane Nova/Meteor, & -15% Cooldown.",
		"res://assets/skills/skill_arcane_nova.png", PS, [&"mage"], false,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.84, 0.54, 1.0),
		{"skill_damage_mult": 0.22, "aoe_radius_bonus": 14.0, "skill_cd_mult": -0.15}
	)


func _mk_node(
	nid: StringName,
	tier: int,
	col: int,
	cost: int,
	prereqs: Array[StringName],
	def_skill: StringName,
	is_socket: bool,
	allowed_cat: SkillData.SkillCategory,
	label: String = ""
) -> SkillTreeNodeData:
	var n := SkillTreeNodeData.new()
	n.node_id = nid
	n.tier = tier
	n.column = col
	n.sp_cost = cost
	n.prerequisite_node_ids = prereqs
	n.default_skill_id = def_skill
	n.is_customizable_socket = is_socket
	n.allowed_category = allowed_cat
	n.socket_label = label
	return n


func _build_all_classes() -> void:
	var AP := SkillData.SkillCategory.ACTIVE_PRIMARY
	var PS := SkillData.SkillCategory.PASSIVE

	# 1. NOVICE (Starter All-Rounder — 0 bonus overhead so Phase 1-8 default stats stay 100% identical!)
	var novice := ClassData.new()
	novice.class_id = &"novice"
	novice.display_name = "Novice"
	novice.role_tag = "All-Rounder"
	novice.description = "Petualang pemula serba bisa. Gunakan Class Emblem (Swordsman, Assassin, atau Mage) untuk membuka gaya bertarung dan Skill Tree lanjutan!"
	novice.accent_color = Color(0.84, 0.88, 0.96, 1.0)
	novice.badge_icon = load("res://assets/ui/class_novice.png") as Texture2D
	novice.preferred_weapon_style = &"sword"
	novice.default_skill_slot_1 = &"arcane_bolt"
	novice.default_skill_slot_2 = &"whirlwind_slash"
	novice.tree_nodes = [
		_mk_node(&"nov_vitality", 1, 0, 1, [], &"novice_vitality", false, PS),
		_mk_node(&"nov_strength", 1, 1, 1, [], &"novice_strength", false, PS),
		_mk_node(&"nov_endurance", 1, 2, 1, [], &"novice_endurance", false, PS),
	]
	_save_res(novice, "res://resources/classes/novice.tres")

	# 2. SWORDSMAN (Vanguard / Heavy Cleave & Parry Fighter — 7 Nodes across 3 Tiers)
	var sw := ClassData.new()
	sw.class_id = &"swordsman"
	sw.display_name = "Swordsman"
	sw.role_tag = "Vanguard Fighter"
	sw.description = "Ksatria garda depan tangguh dengan HP & DEF tinggi, ahli Perfect Parry serta gelombang tebasan pedang yang kuat."
	sw.accent_color = Color(1.0, 0.56, 0.34, 1.0)
	sw.badge_icon = load("res://assets/ui/class_swordsman.png") as Texture2D
	sw.bonus_hp = 20
	sw.bonus_atk = 3
	sw.bonus_def = 2
	sw.preferred_weapon_style = &"sword"
	sw.default_skill_slot_1 = &"sword_wave"
	sw.default_skill_slot_2 = &"whirlwind_slash"
	sw.tree_nodes = [
		_mk_node(&"sw_iron_guard", 1, 0, 1, [], &"iron_guard", false, PS),
		_mk_node(&"sw_blade_edge", 1, 2, 1, [], &"blade_edge", false, PS),
		_mk_node(&"sw_active_socket", 2, 0, 1, [&"sw_iron_guard"], &"sword_wave", true, AP, "Active Socket"),
		_mk_node(&"sw_passive_socket_1", 2, 2, 1, [&"sw_blade_edge"], &"riposte_mastery", true, PS, "Passive Socket 1"),
		_mk_node(&"sw_titan_cleave", 3, 0, 1, [&"sw_active_socket"], &"titan_cleave", false, PS),
		_mk_node(&"sw_passive_socket_2", 3, 1, 1, [&"sw_active_socket"], &"", true, PS, "Passive Socket 2"),
		_mk_node(&"sw_blade_tempest", 3, 2, 1, [&"sw_passive_socket_1"], &"blade_tempest", false, PS),
	]
	_save_res(sw, "res://resources/classes/swordsman.tres")

	# 3. ASSASSIN (High-Speed Critical Striker — 7 Nodes across 3 Tiers)
	var asn := ClassData.new()
	asn.class_id = &"assassin"
	asn.display_name = "Assassin"
	asn.role_tag = "Shadow Striker"
	asn.description = "Pemburu bayangan super cepat dengan Crit Chance & Attack Speed tinggi. Blink lewat Shadow Step lalu habisi musuh dengan Phantom Flurry!"
	asn.accent_color = Color(0.56, 0.94, 0.78, 1.0)
	asn.badge_icon = load("res://assets/ui/class_assassin.png") as Texture2D
	asn.bonus_speed = 18.0
	asn.bonus_crit_chance = 0.15
	asn.attack_speed_mult = 1.18
	asn.preferred_weapon_style = &"dagger"
	asn.default_skill_slot_1 = &"shadow_step"
	asn.default_skill_slot_2 = &"phantom_flurry"
	asn.tree_nodes = [
		_mk_node(&"asn_fleetfoot", 1, 0, 1, [], &"fleetfoot", false, PS),
		_mk_node(&"asn_keen_instinct", 1, 2, 1, [], &"keen_instinct", false, PS),
		_mk_node(&"asn_active_socket", 2, 0, 1, [&"asn_fleetfoot"], &"shadow_step", true, AP, "Active Socket"),
		_mk_node(&"asn_passive_socket_1", 2, 2, 1, [&"asn_keen_instinct"], &"ambush", true, PS, "Passive Socket 1"),
		_mk_node(&"asn_lethal_precision", 3, 0, 1, [&"asn_active_socket"], &"lethal_precision", false, PS),
		_mk_node(&"asn_passive_socket_2", 3, 1, 1, [&"asn_active_socket"], &"", true, PS, "Passive Socket 2"),
		_mk_node(&"asn_nightblade_dance", 3, 2, 1, [&"asn_passive_socket_1"], &"nightblade_dance", false, PS),
	]
	_save_res(asn, "res://resources/classes/assassin.tres")

	# 4. MAGE (Elemental & Arcane Spellcaster — 7 Nodes across 3 Tiers)
	var mage := ClassData.new()
	mage.class_id = &"mage"
	mage.display_name = "Mage"
	mage.role_tag = "Arcane Caster"
	mage.description = "Penyihir elemen dengan Stamina/Mana tinggi & regenerasi cepat. Memakai Staff mengubah serangan dasar menjadi tembakan bolt sihir jarak menengah!"
	mage.accent_color = Color(0.46, 0.82, 1.0, 1.0)
	mage.badge_icon = load("res://assets/ui/class_mage.png") as Texture2D
	mage.bonus_stamina = 20.0
	mage.stamina_regen_mult = 1.40
	mage.bonus_skill_power = 6
	mage.preferred_weapon_style = &"staff"
	mage.default_skill_slot_1 = &"arcane_bolt"
	mage.default_skill_slot_2 = &"arcane_nova"
	mage.tree_nodes = [
		_mk_node(&"mg_mana_flow", 1, 0, 1, [], &"mana_flow", false, PS),
		_mk_node(&"mg_spellcraft", 1, 2, 1, [], &"spellcraft", false, PS),
		_mk_node(&"mg_active_socket", 2, 0, 1, [&"mg_mana_flow"], &"arcane_bolt", true, AP, "Active Socket"),
		_mk_node(&"mg_passive_socket_1", 2, 2, 1, [&"mg_spellcraft"], &"arcane_resonance", true, PS, "Passive Socket 1"),
		_mk_node(&"mg_twin_cast", 3, 0, 1, [&"mg_active_socket"], &"twin_cast_mastery", false, PS),
		_mk_node(&"mg_passive_socket_2", 3, 1, 1, [&"mg_active_socket"], &"", true, PS, "Passive Socket 2"),
		_mk_node(&"mg_astral_overload", 3, 2, 1, [&"mg_passive_socket_1"], &"astral_overload", false, PS),
	]
	_save_res(mage, "res://resources/classes/mage.tres")


func _mk_emblem(iid: StringName, iname: String, desc: String, icon_path: String, class_id: StringName, rarity: ItemData.Rarity, val: int) -> void:
	var it := ItemData.new()
	it.item_id = iid
	it.item_name = iname
	it.description = desc
	it.icon = load(icon_path) as Texture2D
	it.item_type = ItemData.ItemType.CLASS_EMBLEM
	it.rarity = rarity
	it.max_stack = 1
	it.is_stackable = false
	it.sell_value = val
	it.unlocks_class_id = class_id
	_save_res(it, "res://resources/items/%s.tres" % String(iid))


func _mk_book(iid: StringName, iname: String, desc: String, icon_path: String, skill_id: StringName, rarity: ItemData.Rarity, val: int) -> void:
	var it := ItemData.new()
	it.item_id = iid
	it.item_name = iname
	it.description = desc
	it.icon = load(icon_path) as Texture2D
	it.item_type = ItemData.ItemType.SKILL_BOOK
	it.rarity = rarity
	it.max_stack = 5
	it.is_stackable = true
	it.sell_value = val
	it.teaches_skill_id = skill_id
	_save_res(it, "res://resources/items/%s.tres" % String(iid))


func _build_emblem_and_book_items() -> void:
	# 3 Class Emblems
	_mk_emblem(
		&"emblem_swordsman", "Emblem of the Swordsman",
		"Lencana ksatria sejati. Gunakan dari Tas untuk membuka Class Swordsman (+20 HP, +3 ATK, +2 DEF, Sword Wave & Skill Tree Vanguard)!",
		"res://assets/items/emblem_swordsman.png", &"swordsman", ItemData.Rarity.RARE, 60
	)
	_mk_emblem(
		&"emblem_assassin", "Emblem of the Assassin",
		"Lencana bayangan malam. Gunakan dari Tas untuk membuka Class Assassin (+18 SPD, +15% Crit, +18% ATK SPD, Shadow Step & Phantom Flurry)!",
		"res://assets/items/emblem_assassin.png", &"assassin", ItemData.Rarity.RARE, 80
	)
	_mk_emblem(
		&"emblem_mage", "Emblem of the Mage",
		"Lencana kristal penyihir. Gunakan dari Tas untuk membuka Class Mage (+20 Stamina, +40% Regen, +6 Skill Power, Arcane Nova & Staff Magic Bolt)!",
		"res://assets/items/emblem_mage.png", &"mage", ItemData.Rarity.RARE, 80
	)

	# 10 Collectible Skill Books (Grimoire Tomes)
	_mk_book(
		&"book_flame_cleave", "Grimoire: Flame Cleave",
		"Buku Skill Aktif [Swordsman]: Mengajarkan Flame Cleave — tebasan api raksasa yang memberi Burn DoT selama 3 detik.",
		"res://assets/items/book_flame_cleave.png", &"flame_cleave", ItemData.Rarity.RARE, 55
	)
	_mk_book(
		&"book_aegis_slam", "Grimoire: Aegis Shockwave",
		"Buku Skill Aktif [Swordsman]: Mengajarkan Aegis Shockwave — hantaman perisai 360° yang memicu STUN 1.0 detik.",
		"res://assets/items/book_aegis_slam.png", &"aegis_shockwave", ItemData.Rarity.EPIC, 70
	)
	_mk_book(
		&"book_venom_kunai", "Grimoire: Venom Kunai",
		"Buku Skill Aktif [Assassin]: Mengajarkan Venom Kunai — lempar 3 kunai kipas beracun (Poison DoT 3 detik).",
		"res://assets/items/book_venom_kunai.png", &"venom_kunai", ItemData.Rarity.UNCOMMON, 50
	)
	_mk_book(
		&"book_mirage_strike", "Grimoire: Mirage Strike",
		"Buku Skill Aktif [Assassin / Swordsman]: Mengajarkan Mirage Strike — dash menembus target + ledakan tebasan silang tertunda 0.25 detik!",
		"res://assets/items/book_mirage_strike.png", &"mirage_strike", ItemData.Rarity.EPIC, 75
	)
	_mk_book(
		&"book_meteor_flare", "Grimoire: Meteor Flare",
		"Buku Skill Aktif [Mage]: Mengajarkan Meteor Flare — bola api raksasa berledakan AoE + Burn DoT 3 detik!",
		"res://assets/items/book_meteor_flare.png", &"meteor_flare", ItemData.Rarity.LEGENDARY, 110
	)
	_mk_book(
		&"book_frost_lance", "Grimoire: Frost Lance",
		"Buku Skill Aktif [Mage]: Mengajarkan Frost Lance — tombak es piercing super cepat + Slow 45% selama 3 detik.",
		"res://assets/items/book_frost_lance.png", &"frost_lance", ItemData.Rarity.RARE, 60
	)
	_mk_book(
		&"book_second_wind", "Grimoire: Second Wind",
		"Buku Skill Aktif [Universal]: Mengajarkan Second Wind — memulihkan 35% Max HP & +40 Stamina seketika!",
		"res://assets/items/book_second_wind.png", &"second_wind", ItemData.Rarity.UNCOMMON, 45
	)
	_mk_book(
		&"book_vampiric_edge", "Grimoire: Vampiric Edge",
		"Buku Skill Pasif [Assassin / Swordsman]: Mengajarkan Vampiric Edge — pulihkan +6 HP setiap Critical hit atau mengalahkan musuh. Pasang di Passive Socket [T]!",
		"res://assets/items/book_vampiric_edge.png", &"vampiric_edge", ItemData.Rarity.EPIC, 80
	)
	_mk_book(
		&"book_overcharge", "Grimoire: Overcharge Mastery",
		"Buku Skill Pasif [Mage / Universal]: Mengajarkan Overcharge Mastery — Cooldown semua skill -20% & +15% Skill Damage. Pasang di Passive Socket [T]!",
		"res://assets/items/book_overcharge.png", &"overcharge_mastery", ItemData.Rarity.EPIC, 85
	)
	_mk_book(
		&"book_fortune_seeker", "Grimoire: Fortune Seeker",
		"Buku Skill Pasif [Universal]: Mengajarkan Fortune Seeker — +30% Koin & +20% EXP dari musuh dan peti harta. Pasang di Passive Socket [T]!",
		"res://assets/items/book_fortune_seeker.png", &"fortune_seeker", ItemData.Rarity.RARE, 65
	)


func _mk_weapon(
	iid: StringName,
	iname: String,
	desc: String,
	icon_path: String,
	sheet_path: String,
	rarity: ItemData.Rarity,
	sell_val: int,
	atk: int,
	spd: float,
	style: StringName,
	crit: float,
	atk_spd: float
) -> void:
	var eq := EquipmentData.new()
	eq.item_id = iid
	eq.item_name = iname
	eq.description = desc
	eq.icon = load(icon_path) as Texture2D
	eq.item_type = ItemData.ItemType.WEAPON
	eq.equipment_slot = EquipmentData.EquipmentSlot.WEAPON
	eq.rarity = rarity
	eq.is_stackable = false
	eq.max_stack = 1
	eq.sell_value = sell_val
	eq.attack_bonus = atk
	eq.movement_speed_bonus = spd
	eq.weapon_style = style
	eq.bonus_crit_chance = crit
	eq.attack_speed_bonus = atk_spd
	eq.visual_layer = &"Weapon"
	if ResourceLoader.exists(sheet_path):
		eq.visual_texture = load(sheet_path) as Texture2D
	_save_res(eq, "res://resources/equipment/%s.tres" % String(iid))


func _build_class_weapons() -> void:
	_mk_weapon(
		&"twin_daggers", "Twin Daggers",
		"Sepasang belati baja ringan favorit Assassin. Serangan lebih cepat (+12% ATK SPD) dengan +10% Crit Chance.",
		"res://assets/items/twin_daggers.png", "res://assets/characters/equipment/twin_daggers_sheet.png",
		ItemData.Rarity.UNCOMMON, 55, 9, 8.0, &"dagger", 0.10, 0.12
	)
	_mk_weapon(
		&"shadow_fang", "Shadow Fang",
		"Belati kembar ditempa dari Taring Liar & Inti Kristal. Mematikan di tangan Assassin (+18% Crit, +20% ATK SPD).",
		"res://assets/items/shadow_fang.png", "res://assets/characters/equipment/shadow_fang_sheet.png",
		ItemData.Rarity.EPIC, 165, 19, 14.0, &"dagger", 0.18, 0.20
	)
	_mk_weapon(
		&"apprentice_staff", "Apprentice Staff",
		"Tongkat sihir bermahkota kristal biru. Serangan dasar melepaskan bolt sihir jarak menengah!",
		"res://assets/items/apprentice_staff.png", "res://assets/characters/equipment/apprentice_staff_sheet.png",
		ItemData.Rarity.UNCOMMON, 55, 10, 4.0, &"staff", 0.05, 0.0
	)
	_mk_weapon(
		&"astral_grimoire", "Astral Grimoire",
		"Tongkat & Grimoire astral berpendar ungu. Melepaskan bolt sihir kuat jarak menengah dengan akurasi tinggi!",
		"res://assets/items/astral_grimoire.png", "res://assets/characters/equipment/astral_grimoire_sheet.png",
		ItemData.Rarity.EPIC, 175, 22, 8.0, &"staff", 0.12, 0.08
	)
