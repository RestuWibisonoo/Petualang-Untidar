extends SceneTree

## build_class_skill_resources.gd
## Generates ALL data-driven .tres resources for the Toram-style Classless Free-Build Skill Tree system:
## - 51 SkillData resources (18 Active Skills + 33 Tree/Book Passives, all Lv.1..5 scaling!)
## - 8 Base Skill Trees (attack, magic, defense, agility, vitality, battle, support, luck)
## - 4 Alternate Secret Tree Tomes (tome_pyromancer, tome_cryomancer, tome_nightblade, tome_vanguard)
## - 4 Tree Tome Items (emblem_swordsman, emblem_assassin, emblem_mage, tome_cryomancer)
## - 15 Collectible Skill Book (Grimoire) Items (book_*)
## - 4 Class-Affinity Weapons (twin_daggers, shadow_fang, apprentice_staff, astral_grimoire)
##
## Run via: godot --headless --script scripts/tools/build_class_skill_resources.gd


func _init() -> void:
	_ensure_dirs()
	_build_all_skills()
	_build_all_trees()
	_build_all_tomes_and_books()
	_build_all_weapons()
	print("[ClassSkillResources] ALL Toram 8-Tree, 4-Tome, 15-Book, 51-Skill & 4-Weapon .tres generated!")
	quit()


func _ensure_dirs() -> void:
	for rel in ["resources/classes", "resources/skills", "resources/items", "resources/equipment"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + rel))


func _save_res(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		printerr("[ClassSkillResources] FAILED saving %s (err=%d)" % [path, err])


func _mk_skill(
	sid: StringName,
	sname: String,
	desc: String,
	icon_path: String,
	category: SkillData.SkillCategory,
	compat: Array[StringName],
	is_book: bool,
	sta_cost: float,
	cd: float,
	dmg_mult: float,
	kb: float,
	rng: float,
	fx_id: StringName,
	col: Color,
	passives: Dictionary = {}
) -> void:
	var s := SkillData.new()
	s.skill_id = sid
	s.skill_name = sname
	s.description = desc
	if ResourceLoader.exists(icon_path):
		s.icon = load(icon_path) as Texture2D
	s.skill_category = category
	s.compatible_classes = compat
	s.is_book_skill = is_book
	s.stamina_cost = sta_cost
	s.cooldown = cd
	s.damage_multiplier = dmg_mult
	s.knockback = kb
	s.range_or_radius = rng
	s.effect_id = fx_id
	s.accent_color = col
	s.passive_bonuses = passives
	_save_res(s, "res://resources/skills/%s.tres" % String(sid))


func _build_all_skills() -> void:
	var AP := SkillData.SkillCategory.ACTIVE_PRIMARY
	var AU := SkillData.SkillCategory.ACTIVE_ULTIMATE
	var PS := SkillData.SkillCategory.PASSIVE
	var ANY: Array[StringName] = [&"any"]

	# --- 18 ACTIVE SKILLS (6 Foundational/Tree Core + 12 Collectible Book Actives) ---
	_mk_skill(
		&"arcane_bolt", "Arcane Bolt",
		"Menembakkan proyektil energi arcane jarak jauh yang menarget musuh dan mengaktifkan saklar kristal.",
		"res://assets/skills/skill_arcane_bolt.png", AP, ANY, false,
		18.0, 1.35, 1.25, 130.0, 240.0, &"arcane_bolt", Color(0.46, 0.88, 1.0)
	)
	_mk_skill(
		&"whirlwind_slash", "Whirlwind Slash",
		"Putaran tebasan badai 360 derajat yang menghantam seluruh musuh di sekeliling.",
		"res://assets/skills/skill_whirlwind_slash.png", AU, ANY, false,
		26.0, 3.2, 1.65, 220.0, 58.0, &"whirlwind_slash", Color(0.36, 0.90, 1.0)
	)
	_mk_skill(
		&"sword_wave", "Sword Wave",
		"Mengayunkan gelombang sabit energi pedang ke depan yang menembus banyak musuh sekaligus.",
		"res://assets/skills/skill_sword_wave.png", AP, ANY, false,
		20.0, 1.6, 1.45, 165.0, 190.0, &"sword_wave", Color(1.0, 0.78, 0.30)
	)
	_mk_skill(
		&"shadow_step", "Shadow Step",
		"Blink bayangan secepat kilat menembus ke sisi target dengan i-frame singkat & tebasan kritikal instan!",
		"res://assets/skills/skill_shadow_step.png", AP, ANY, false,
		18.0, 2.2, 1.55, 110.0, 125.0, &"shadow_step", Color(0.72, 0.44, 1.0)
	)
	_mk_skill(
		&"phantom_flurry", "Phantom Flurry",
		"Melepaskan 4 tebasan bayangan beruntun super cepat di area depan dengan peluang Critical tinggi!",
		"res://assets/skills/skill_phantom_flurry.png", AU, ANY, false,
		26.0, 3.4, 1.85, 150.0, 62.0, &"phantom_flurry", Color(0.46, 0.96, 0.78)
	)
	_mk_skill(
		&"arcane_nova", "Arcane Nova",
		"Ledakan cincin sihir 360 derajat berkekuatan tinggi yang menghempaskan musuh & memicu kristal sekitar.",
		"res://assets/skills/skill_arcane_nova.png", AU, ANY, false,
		30.0, 3.4, 1.65, 270.0, 68.0, &"arcane_nova", Color(0.68, 0.50, 1.0)
	)

	# 12 Collectible Book Actives (all Universal so players can freely customize any [SWAP] Active Socket!)
	_mk_skill(
		&"flame_cleave", "Flame Cleave",
		"Tebasan api raksasa berbentuk sabit ke depan yang membakar musuh (Burn DoT 3 detik).",
		"res://assets/skills/skill_flame_cleave.png", AP, ANY, true,
		22.0, 2.4, 1.65, 190.0, 72.0, &"flame_cleave", Color(1.0, 0.48, 0.22)
	)
	_mk_skill(
		&"aegis_shockwave", "Aegis Shockwave",
		"Hantaman perisai 360 derajat yang menggetarkan tanah & memicu STUN 1.0 detik pada musuh sekitar!",
		"res://assets/skills/skill_aegis_shockwave.png", AU, ANY, true,
		28.0, 4.2, 1.40, 250.0, 66.0, &"aegis_shockwave", Color(1.0, 0.84, 0.34)
	)
	_mk_skill(
		&"venom_kunai", "Venom Kunai",
		"Melempar 3 kunai kipas berlapis racun (Poison DoT 3 detik) yang dapat memicu saklar kristal.",
		"res://assets/skills/skill_venom_kunai.png", AP, ANY, true,
		18.0, 1.8, 0.92, 95.0, 210.0, &"venom_kunai", Color(0.36, 0.94, 0.46)
	)
	_mk_skill(
		&"mirage_strike", "Mirage Strike",
		"Melesat menembus musuh lalu memicu ledakan tebasan silang tertunda 0.25 detik kemudian!",
		"res://assets/skills/skill_mirage_strike.png", AP, ANY, true,
		24.0, 2.8, 1.75, 170.0, 118.0, &"mirage_strike", Color(0.80, 0.52, 1.0)
	)
	_mk_skill(
		&"meteor_flare", "Meteor Flare",
		"Menembakkan bola api raksasa yang meledak AoE saat mengenai target & meninggalkan Burn DoT 3 detik.",
		"res://assets/skills/skill_meteor_flare.png", AU, ANY, true,
		32.0, 3.8, 1.90, 230.0, 220.0, &"meteor_flare", Color(1.0, 0.42, 0.22)
	)
	_mk_skill(
		&"frost_lance", "Frost Lance",
		"Tombak es berkecepatan tinggi yang menembus banyak musuh (piercing) & memperlambat 45% selama 3 detik.",
		"res://assets/skills/skill_frost_lance.png", AP, ANY, true,
		20.0, 2.0, 1.50, 120.0, 270.0, &"frost_lance", Color(0.46, 0.88, 1.0)
	)
	_mk_skill(
		&"second_wind", "Second Wind",
		"Aura pemulihan yang mengembalikan 35%+ Max HP & +40+ Stamina seketika (skala per Lv)!",
		"res://assets/skills/skill_second_wind.png", AP, ANY, true,
		10.0, 8.0, 0.0, 0.0, 48.0, &"second_wind", Color(0.36, 0.98, 0.62)
	)
	_mk_skill(
		&"brave_aura", "Brave Aura",
		"Aura tempur emas: memberi buff +6 s/d +14 ATK selama 20+ detik (skala per Lv)!",
		"res://assets/skills/skill_brave_aura.png", AP, ANY, true,
		16.0, 9.0, 0.0, 0.0, 44.0, &"brave_aura", Color(1.0, 0.78, 0.28)
	)
	_mk_skill(
		&"swift_aura", "Swift Aura",
		"Aura angin cepat: memberi buff +18%..+30% Move Speed & +40%..+64% Regen Stamina selama 20+ detik!",
		"res://assets/skills/skill_swift_aura.png", AP, ANY, true,
		14.0, 9.0, 0.0, 0.0, 44.0, &"swift_aura", Color(0.42, 0.94, 1.0)
	)
	_mk_skill(
		&"barrier_aura", "Barrier Aura",
		"Aura perisai pelindung: memulihkan 15..35 HP & memberi buff +5..+13 DEF selama 20+ detik!",
		"res://assets/skills/skill_barrier_aura.png", AU, ANY, true,
		18.0, 10.0, 0.0, 0.0, 46.0, &"barrier_aura", Color(0.56, 0.84, 1.0)
	)
	_mk_skill(
		&"lucky_strike", "Lucky Strike",
		"Serangan bintang emas dengan bonus +35%..+75% Crit! Mengena musuh menjatuhkan bonus Koin JACKPOT instan!",
		"res://assets/skills/skill_lucky_strike.png", AP, ANY, true,
		20.0, 2.6, 1.45, 160.0, 66.0, &"lucky_strike", Color(1.0, 0.88, 0.26)
	)
	_mk_skill(
		&"execution_slash", "Execution Slash",
		"Tebasan crimson mematikan: +50% bonus damage ke musuh dengan HP <= 50% + lifesteal +6..+14 HP!",
		"res://assets/skills/skill_execution_slash.png", AP, ANY, true,
		22.0, 2.5, 1.55, 180.0, 64.0, &"execution_slash", Color(1.0, 0.28, 0.36)
	)

	# --- 3 PASSIVE COLLECTIBLE SKILL BOOKS (Per-Level Scaled Lv.1..5!) ---
	_mk_skill(
		&"vampiric_edge", "Vampiric Edge",
		"Pasif Buku: Memulihkan +3 HP per Lv setiap mendaratkan Critical hit atau mengalahkan musuh.",
		"res://assets/skills/skill_vampiric_edge.png", PS, ANY, true,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.96, 0.28, 0.42),
		{"lifesteal_on_crit_or_kill": 3}
	)
	_mk_skill(
		&"overcharge_mastery", "Overcharge Mastery",
		"Pasif Buku: Mengurangi Cooldown skill -6% & +8% Skill Damage per Lv.",
		"res://assets/skills/skill_overcharge_mastery.png", PS, ANY, true,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(0.46, 0.88, 1.0),
		{"skill_cd_mult": -0.06, "skill_damage_mult": 0.08}
	)
	_mk_skill(
		&"fortune_seeker", "Fortune Seeker",
		"Pasif Buku: +12% Koin, +10% EXP, & +8% Drop Rate Bonus per Lv.",
		"res://assets/skills/skill_fortune_seeker.png", PS, ANY, true,
		0.0, 0.0, 0.0, 0.0, 0.0, &"", Color(1.0, 0.86, 0.28),
		{"gold_mult": 0.12, "exp_mult": 0.10, "drop_rate_bonus": 0.08}
	)

	# --- TREE PASSIVES (Per-Level Scaled Lv.1..5!) ---
	# 1. Attack Arts
	_mk_skill(&"power_strike", "Power Strike", "Latihan kekuatan fisik: +3 ATK per Lv.", "res://assets/skills/skill_passive_blade.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.56, 0.34), {"atk": 3})
	_mk_skill(&"blade_mastery", "Blade Mastery", "Penguasaan bilah: +6% Combo DMG & +7% Heavy DMG per Lv.", "res://assets/skills/skill_passive_blade.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.68, 0.36), {"combo_damage_mult": 0.06, "heavy_damage_mult": 0.07})
	_mk_skill(&"titan_cleave", "Titan Cleave", "Tebasan raksasa: +10% Heavy DMG, +3 px radius Heavy & +4 px AoE per Lv.", "res://assets/skills/skill_passive_blade.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.46, 0.26), {"heavy_damage_mult": 0.10, "heavy_radius_bonus": 3.0, "aoe_radius_bonus": 4.0})

	# 2. Magic Arts
	_mk_skill(&"spellcraft", "Spellcraft", "Penguatan mantra: +3 Skill Power & +6% Skill Damage per Lv.", "res://assets/skills/skill_passive_arcane.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.68, 0.52, 1.0), {"skill_power": 3, "skill_damage_mult": 0.06})
	_mk_skill(&"mana_flow", "Mana Flow", "Aliran mana: +10 Max Stamina & +12% Regen Stamina per Lv.", "res://assets/skills/skill_passive_arcane.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.46, 0.86, 1.0), {"stamina": 10.0, "stamina_regen_mult": 0.12})
	_mk_skill(&"twin_cast_mastery", "Twin Cast Mastery", "Mantra ganda: +1 proyektil ekstra (+2 di Lv.4+) & +4 px radius AoE per Lv.", "res://assets/skills/skill_arcane_bolt.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.56, 0.88, 1.0), {"twin_cast_bonus": 1, "aoe_radius_bonus": 4.0})

	# 3. Defense Arts
	_mk_skill(&"iron_guard", "Iron Guard", "Pertahanan baja: +2 DEF & +4% reduksi damage Guard [F] per Lv.", "res://assets/skills/skill_passive_guard.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.54, 0.78, 1.0), {"def": 2, "guard_damage_reduction_bonus": 0.04})
	_mk_skill(&"shield_stance", "Shield Stance", "Kuda-kuda kokoh: +12 Max HP & -8% biaya Stamina Guard [F] per Lv.", "res://assets/skills/skill_passive_guard.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.44, 0.84, 0.96), {"hp": 12, "guard_stamina_mult": -0.08})
	_mk_skill(&"riposte_mastery", "Riposte Mastery", "Balasan Parry [F]: +25% bonus Crit serangan berikutnya & +6 HP pulih per Lv.", "res://assets/skills/skill_passive_guard.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.86, 0.38), {"parry_crit_bonus": 0.25, "parry_heal": 6})

	# 4. Agility Arts
	_mk_skill(&"fleetfoot", "Fleetfoot", "Langkah kilat: +6 Move Speed & -7% Cooldown Dash [Spasi] per Lv.", "res://assets/skills/skill_passive_speed.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.42, 0.94, 0.78), {"speed": 6.0, "dash_cd_mult": -0.07})
	_mk_skill(&"quick_hands", "Quick Hands", "Tangan cekatan: +6% Attack Speed & -8% biaya Stamina Dash per Lv.", "res://assets/skills/skill_passive_speed.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.58, 0.96, 0.86), {"attack_speed_mult": 0.06, "dash_stamina_mult": -0.08})
	_mk_skill(&"ambush", "Ambush", "Sergapan bayangan: +14% Crit Chance selama 2.5d usai Dash/Shadow Step per Lv.", "res://assets/skills/skill_passive_crit.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.80, 0.50, 1.0), {"ambush_crit_bonus": 0.14})

	# 5. Vitality Arts
	_mk_skill(&"vitality_up", "Vitality Up", "Daya hidup kuat: +18 Max HP per Lv.", "res://assets/skills/skill_passive_vitality.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.36, 0.94, 0.56), {"hp": 18})
	_mk_skill(&"safe_rest", "Safe Rest", "Pemulihan napas: +12 Max Stamina & +14% Regen Stamina per Lv.", "res://assets/skills/skill_passive_vitality.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.46, 0.96, 0.72), {"stamina": 12.0, "stamina_regen_mult": 0.14})
	_mk_skill(&"iron_will", "Iron Will", "Tekad baja: +14 Max HP, +2 DEF, & -6% biaya Stamina semua skill per Lv.", "res://assets/skills/skill_passive_guard.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.54, 0.98, 0.66), {"hp": 14, "def": 2, "skill_cost_mult": -0.06})

	# 6. Battle Arts
	_mk_skill(&"critical_up", "Critical Up", "Mata tajam petarung: +6% Crit Chance per Lv.", "res://assets/skills/skill_passive_crit.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.42, 0.50), {"crit_chance": 0.06})
	_mk_skill(&"lethal_edge", "Lethal Edge", "Tebasan fatal: +12% Crit Damage Multiplier & +2 ATK per Lv.", "res://assets/skills/skill_passive_crit.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.34, 0.42), {"crit_damage_mult": 0.12, "atk": 2})
	_mk_skill(&"battle_trance", "Battle Trance", "Fokus tempur: +7% Skill Damage & +5% Attack Speed per Lv.", "res://assets/skills/skill_passive_blade.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.56, 0.34), {"skill_damage_mult": 0.07, "attack_speed_mult": 0.05})
	_mk_skill(&"keen_instinct", "Keen Instinct", "Naluri pemburu: +5% Crit Chance & +2 ATK per Lv.", "res://assets/skills/skill_passive_crit.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.46, 0.56), {"crit_chance": 0.05, "atk": 2})

	# 7. Support Arts
	_mk_skill(&"quick_cast", "Quick Cast", "Pelafalan cepat: -7% Cooldown semua skill aktif per Lv.", "res://assets/skills/skill_passive_arcane.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.46, 0.88, 1.0), {"skill_cd_mult": -0.07})
	_mk_skill(&"arcane_flow", "Arcane Flow", "Aliran energi: pulihkan +3 Stamina saat skill mengenai musuh & +10% Regen Stamina per Lv.", "res://assets/skills/skill_passive_arcane.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.54, 0.94, 1.0), {"arcane_hit_stamina_restore": 3.0, "stamina_regen_mult": 0.10})

	# 8. Fortune Arts (LUCK)
	_mk_skill(&"golden_touch", "Golden Touch", "Sentuhan emas: +12% Koin & +10% EXP dari musuh dan peti per Lv.", "res://assets/skills/skill_fortune_seeker.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.88, 0.30), {"gold_mult": 0.12, "exp_mult": 0.10})
	_mk_skill(&"treasure_sense", "Treasure Sense", "Indra harta: +12% Drop Rate Bonus (peluang LUCKY DROP!) & +4% Crit Chance per Lv.", "res://assets/skills/skill_fortune_seeker.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.82, 0.34), {"drop_rate_bonus": 0.12, "crit_chance": 0.04})
	_mk_skill(&"jackpot_mastery", "Jackpot Mastery", "Kejayaan emas: +10% Crit DMG, +10% Koin, & +8% Drop Rate Bonus per Lv.", "res://assets/skills/skill_lucky_strike.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.90, 0.36), {"crit_damage_mult": 0.10, "gold_mult": 0.10, "drop_rate_bonus": 0.08})

	# 9. Alternate Tree Tome Passives (Pyromancer, Cryomancer, Nightblade, Vanguard)
	_mk_skill(&"ember_mastery", "Ember Mastery", "Penguasaan bara api: +3 ATK & +3 Skill Power per Lv.", "res://assets/skills/skill_flame_cleave.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.48, 0.22), {"atk": 3, "skill_power": 3})
	_mk_skill(&"searing_focus", "Searing Focus", "Fokus membakar: +8% Skill Damage & +5% Crit Chance per Lv.", "res://assets/skills/skill_meteor_flare.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.56, 0.26), {"skill_damage_mult": 0.08, "crit_chance": 0.05})
	_mk_skill(&"frost_mastery", "Frost Mastery", "Penguasaan es abadi: +3 Skill Power & +2 DEF per Lv.", "res://assets/skills/skill_frost_lance.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.46, 0.88, 1.0), {"skill_power": 3, "def": 2})
	_mk_skill(&"chill_flow", "Chill Flow", "Aliran dingin: -6% Cooldown skill & +12% Regen Stamina per Lv.", "res://assets/skills/skill_passive_arcane.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.58, 0.94, 1.0), {"skill_cd_mult": -0.06, "stamina_regen_mult": 0.12})
	_mk_skill(&"shadow_reflex", "Shadow Reflex", "Reflek bayangan: +6% Crit Chance & +6 Move Speed per Lv.", "res://assets/skills/skill_shadow_step.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.68, 0.46, 1.0), {"crit_chance": 0.06, "speed": 6.0})
	_mk_skill(&"venom_mastery", "Venom Mastery", "Penguasaan bisa: +3 ATK & +6% Attack Speed per Lv.", "res://assets/skills/skill_venom_kunai.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(0.38, 0.94, 0.56), {"atk": 3, "attack_speed_mult": 0.06})
	_mk_skill(&"lethal_precision", "Lethal Precision", "Presisi maut: +14% Crit DMG & +4% Crit Chance per Lv.", "res://assets/skills/skill_passive_crit.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.38, 0.50), {"crit_damage_mult": 0.14, "crit_chance": 0.04})
	_mk_skill(&"vanguard_might", "Vanguard Might", "Kekuatan garda depan: +3 ATK & +14 Max HP per Lv.", "res://assets/skills/skill_sword_wave.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.72, 0.32), {"atk": 3, "hp": 14})
	_mk_skill(&"unbreakable", "Unbreakable", "Benteng tak tergoyahkan: +3 DEF & +4% reduksi damage Guard [F] per Lv.", "res://assets/skills/skill_aegis_shockwave.png", PS, ANY, false, 0, 0, 0, 0, 0, &"", Color(1.0, 0.84, 0.38), {"def": 3, "guard_damage_reduction_bonus": 0.04})


func _mk_node(
	nid: StringName,
	tier: int,
	col: int,
	req_sp: int,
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
	n.sp_cost = 1
	n.max_level = 5
	n.required_tree_sp = req_sp
	n.prerequisite_node_ids = prereqs
	n.default_skill_id = def_skill
	n.is_customizable_socket = is_socket
	n.allowed_category = allowed_cat
	n.socket_label = label
	return n


func _mk_tree(
	tid: StringName,
	dname: String,
	stag: String,
	rtag: String,
	btitle: String,
	desc: String,
	accent: Color,
	icon_path: String,
	is_tome: bool,
	rep_slots: Array[StringName],
	nodes: Array[SkillTreeNodeData],
	save_path: String
) -> void:
	var t := ClassData.new()
	t.class_id = tid
	t.display_name = dname
	t.short_tag = stag
	t.role_tag = rtag
	t.single_build_title = btitle
	t.description = desc
	t.accent_color = accent
	if ResourceLoader.exists(icon_path):
		t.badge_icon = load(icon_path) as Texture2D
	t.is_alternate_tome = is_tome
	t.replaceable_slots = rep_slots
	t.tree_nodes = nodes
	_save_res(t, save_path)


func _build_all_trees() -> void:
	var AP := SkillData.SkillCategory.ACTIVE_PRIMARY
	var PS := SkillData.SkillCategory.PASSIVE

	# === 8 OPEN BASE SKILL TREES (Each: 6 Nodes across 3 Tiers: T1=0SP, T2=3SP, T3=6SP) ===

	# 1. ATTACK ARTS (ATK)
	_mk_tree(
		&"attack", "Attack Arts", "ATK", "Physical Damage", "Blade Master",
		"Fokus pada damage fisik, penguatan combo 3-hit, heavy cleave, dan gelombang pedang.",
		Color(1.0, 0.46, 0.34), "res://assets/ui/tree_attack.png", false, [],
		[
			_mk_node(&"atk_power_strike", 1, 0, 0, [], &"power_strike", false, PS),
			_mk_node(&"atk_blade_mastery", 1, 1, 0, [], &"blade_mastery", false, PS),
			_mk_node(&"atk_sword_wave", 2, 0, 3, [&"atk_power_strike"], &"sword_wave", false, AP),
			_mk_node(&"atk_active_socket", 2, 1, 3, [&"atk_blade_mastery"], &"", true, AP, "Active Socket"),
			_mk_node(&"atk_whirlwind", 3, 0, 6, [&"atk_sword_wave"], &"whirlwind_slash", false, AP),
			_mk_node(&"atk_passive_socket", 3, 1, 6, [&"atk_active_socket"], &"titan_cleave", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tree_attack.tres"
	)

	# 2. MAGIC ARTS (MAG)
	_mk_tree(
		&"magic", "Magic Arts", "MAG", "Arcane Sorcery", "Arcane Mage",
		"Fokus pada sihir proyektil, Skill Power, ledakan AoE arcane, hemat stamina, dan Twin Cast.",
		Color(0.46, 0.78, 1.0), "res://assets/ui/tree_magic.png", false, [],
		[
			_mk_node(&"mag_spellcraft", 1, 0, 0, [], &"spellcraft", false, PS),
			_mk_node(&"mag_mana_flow", 1, 1, 0, [], &"mana_flow", false, PS),
			_mk_node(&"mag_arcane_bolt", 2, 0, 3, [&"mag_spellcraft"], &"arcane_bolt", false, AP),
			_mk_node(&"mag_active_socket", 2, 1, 3, [&"mag_mana_flow"], &"", true, AP, "Active Socket"),
			_mk_node(&"mag_arcane_nova", 3, 0, 6, [&"mag_arcane_bolt"], &"arcane_nova", false, AP),
			_mk_node(&"mag_passive_socket", 3, 1, 6, [&"mag_active_socket"], &"twin_cast_mastery", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tree_magic.tres"
	)

	# 3. DEFENSE ARTS (DEF)
	_mk_tree(
		&"defense", "Defense Arts", "DEF", "Guard & Counter", "Iron Guardian",
		"Fokus pada ketahanan baja, Guard [F], Perfect Parry counter, dan gelombang stun perisai.",
		Color(0.52, 0.84, 0.96), "res://assets/ui/tree_defense.png", false, [],
		[
			_mk_node(&"def_iron_guard", 1, 0, 0, [], &"iron_guard", false, PS),
			_mk_node(&"def_shield_stance", 1, 1, 0, [], &"shield_stance", false, PS),
			_mk_node(&"def_aegis_slam", 2, 0, 3, [&"def_iron_guard"], &"aegis_shockwave", false, AP),
			_mk_node(&"def_active_socket", 2, 1, 3, [&"def_shield_stance"], &"", true, AP, "Active Socket"),
			_mk_node(&"def_riposte", 3, 0, 6, [&"def_aegis_slam"], &"riposte_mastery", false, PS),
			_mk_node(&"def_passive_socket", 3, 1, 6, [&"def_active_socket"], &"", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tree_defense.tres"
	)

	# 4. AGILITY ARTS (AGI)
	_mk_tree(
		&"agility", "Agility Arts", "AGI", "Speed & Shadow", "Shadow Strider",
		"Fokus pada kecepatan gerak, Attack Speed, Dash cooldown cepat, dan teknik bayangan kilat.",
		Color(0.42, 0.94, 0.78), "res://assets/ui/tree_agility.png", false, [],
		[
			_mk_node(&"agi_fleetfoot", 1, 0, 0, [], &"fleetfoot", false, PS),
			_mk_node(&"agi_quick_hands", 1, 1, 0, [], &"quick_hands", false, PS),
			_mk_node(&"agi_shadow_step", 2, 0, 3, [&"agi_fleetfoot"], &"shadow_step", false, AP),
			_mk_node(&"agi_active_socket", 2, 1, 3, [&"agi_quick_hands"], &"", true, AP, "Active Socket"),
			_mk_node(&"agi_phantom_flurry", 3, 0, 6, [&"agi_shadow_step"], &"phantom_flurry", false, AP),
			_mk_node(&"agi_passive_socket", 3, 1, 6, [&"agi_active_socket"], &"ambush", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tree_agility.tres"
	)

	# 5. VITALITY ARTS (VIT)
	_mk_tree(
		&"vitality", "Vitality Arts", "VIT", "Survival & Regen", "Vital Warden",
		"Fokus pada survival, Max HP raksasa, regenerasi stamina cepat, dan pemulihan tempur instan.",
		Color(0.36, 0.94, 0.56), "res://assets/ui/tree_vitality.png", false, [],
		[
			_mk_node(&"vit_vitality_up", 1, 0, 0, [], &"vitality_up", false, PS),
			_mk_node(&"vit_safe_rest", 1, 1, 0, [], &"safe_rest", false, PS),
			_mk_node(&"vit_second_wind", 2, 0, 3, [&"vit_vitality_up"], &"second_wind", false, AP),
			_mk_node(&"vit_active_socket", 2, 1, 3, [&"vit_safe_rest"], &"", true, AP, "Active Socket"),
			_mk_node(&"vit_iron_will", 3, 0, 6, [&"vit_second_wind"], &"iron_will", false, PS),
			_mk_node(&"vit_passive_socket", 3, 1, 6, [&"vit_active_socket"], &"", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tree_vitality.tres"
	)

	# 6. BATTLE ARTS (CRT)
	_mk_tree(
		&"battle", "Battle Arts", "CRT", "Critical & Execute", "Battle Berserker",
		"Fokus pada Critical Rate, Critical Damage tinggi, eksekusi musuh sekarat, dan lifesteal.",
		Color(1.0, 0.36, 0.46), "res://assets/ui/tree_battle.png", false, [],
		[
			_mk_node(&"bat_critical_up", 1, 0, 0, [], &"critical_up", false, PS),
			_mk_node(&"bat_lethal_edge", 1, 1, 0, [], &"lethal_edge", false, PS),
			_mk_node(&"bat_execution", 2, 0, 3, [&"bat_critical_up"], &"execution_slash", false, AP),
			_mk_node(&"bat_active_socket", 2, 1, 3, [&"bat_lethal_edge"], &"", true, AP, "Active Socket"),
			_mk_node(&"bat_trance", 3, 0, 6, [&"bat_execution"], &"battle_trance", false, PS),
			_mk_node(&"bat_passive_socket", 3, 1, 6, [&"bat_active_socket"], &"keen_instinct", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tree_battle.tres"
	)

	# 7. SUPPORT ARTS (BUF)
	_mk_tree(
		&"support", "Support Arts", "BUF", "Auras & Cooldown", "Grand Enchanter",
		"Fokus pada skill aktif Aura/Buff tempur (Brave, Swift, Barrier) serta efisiensi cooldown.",
		Color(0.46, 0.86, 1.0), "res://assets/ui/tree_support.png", false, [],
		[
			_mk_node(&"sup_quick_cast", 1, 0, 0, [], &"quick_cast", false, PS),
			_mk_node(&"sup_arcane_flow", 1, 1, 0, [], &"arcane_flow", false, PS),
			_mk_node(&"sup_brave_aura", 2, 0, 3, [&"sup_quick_cast"], &"brave_aura", false, AP),
			_mk_node(&"sup_active_socket", 2, 1, 3, [&"sup_arcane_flow"], &"swift_aura", true, AP, "Active Socket"),
			_mk_node(&"sup_barrier_aura", 3, 0, 6, [&"sup_brave_aura"], &"barrier_aura", false, AP),
			_mk_node(&"sup_passive_socket", 3, 1, 6, [&"sup_active_socket"], &"", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tree_support.tres"
	)

	# 8. FORTUNE ARTS (LUK)
	_mk_tree(
		&"luck", "Fortune Arts", "LUK", "Gold, EXP & Drops", "Fortune Hunter",
		"Fokus pada perolehan Koin, EXP, Drop Rate Bonus (LUCKY DROP!), dan serangan Jackpot Crit.",
		Color(1.0, 0.86, 0.28), "res://assets/ui/tree_luck.png", false, [],
		[
			_mk_node(&"luk_golden_touch", 1, 0, 0, [], &"golden_touch", false, PS),
			_mk_node(&"luk_treasure_sense", 1, 1, 0, [], &"treasure_sense", false, PS),
			_mk_node(&"luk_lucky_strike", 2, 0, 3, [&"luk_golden_touch"], &"lucky_strike", false, AP),
			_mk_node(&"luk_active_socket", 2, 1, 3, [&"luk_treasure_sense"], &"", true, AP, "Active Socket"),
			_mk_node(&"luk_jackpot", 3, 0, 6, [&"luk_lucky_strike"], &"jackpot_mastery", false, PS),
			_mk_node(&"luk_passive_socket", 3, 1, 6, [&"luk_active_socket"], &"", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tree_luck.tres"
	)

	# === 4 ALTERNATE SECRET SKILL TREE TOMES ===

	# TOME 1: PYROMANCER ARTS (replaces attack or magic)
	_mk_tree(
		&"tome_pyromancer", "Pyromancer Arts", "PYRO", "Flame & Burn", "Pyromancer",
		"Pohon rahasia elemen api! Mengganti slot Attack atau Magic dengan tebasan api & ledakan meteor Burn.",
		Color(1.0, 0.42, 0.20), "res://assets/ui/tome_pyromancer.png", true, [&"attack", &"magic"],
		[
			_mk_node(&"pyro_ember", 1, 0, 0, [], &"ember_mastery", false, PS),
			_mk_node(&"pyro_searing", 1, 1, 0, [], &"searing_focus", false, PS),
			_mk_node(&"pyro_flame_cleave", 2, 0, 3, [&"pyro_ember"], &"flame_cleave", false, AP),
			_mk_node(&"pyro_active_socket", 2, 1, 3, [&"pyro_searing"], &"", true, AP, "Active Socket"),
			_mk_node(&"pyro_meteor_flare", 3, 0, 6, [&"pyro_flame_cleave"], &"meteor_flare", false, AP),
			_mk_node(&"pyro_passive_socket", 3, 1, 6, [&"pyro_active_socket"], &"", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tome_pyromancer.tres"
	)

	# TOME 2: CRYOMANCER ARTS (replaces magic or defense)
	_mk_tree(
		&"tome_cryomancer", "Cryomancer Arts", "ICE", "Frost & Shield", "Cryomancer",
		"Pohon rahasia elemen es! Mengganti slot Magic atau Defense dengan tombak es penembus Slow & perisai dingin.",
		Color(0.46, 0.88, 1.0), "res://assets/ui/tome_cryomancer.png", true, [&"magic", &"defense"],
		[
			_mk_node(&"cryo_frost", 1, 0, 0, [], &"frost_mastery", false, PS),
			_mk_node(&"cryo_chill", 1, 1, 0, [], &"chill_flow", false, PS),
			_mk_node(&"cryo_frost_lance", 2, 0, 3, [&"cryo_frost"], &"frost_lance", false, AP),
			_mk_node(&"cryo_active_socket", 2, 1, 3, [&"cryo_chill"], &"", true, AP, "Active Socket"),
			_mk_node(&"cryo_barrier", 3, 0, 6, [&"cryo_frost_lance"], &"barrier_aura", false, AP),
			_mk_node(&"cryo_passive_socket", 3, 1, 6, [&"cryo_active_socket"], &"overcharge_mastery", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tome_cryomancer.tres"
	)

	# TOME 3: NIGHTBLADE ARTS (replaces agility or battle)
	_mk_tree(
		&"tome_nightblade", "Nightblade Arts", "SHD", "Venom & Shadow", "Nightblade",
		"Pohon rahasia pemburu malam! Mengganti slot Agility atau Battle dengan kunai racun, Shadow Step & Mirage Strike.",
		Color(0.72, 0.44, 1.0), "res://assets/ui/tome_nightblade.png", true, [&"agility", &"battle"],
		[
			_mk_node(&"shd_reflex", 1, 0, 0, [], &"shadow_reflex", false, PS),
			_mk_node(&"shd_venom", 1, 1, 0, [], &"venom_mastery", false, PS),
			_mk_node(&"shd_venom_kunai", 2, 0, 3, [&"shd_reflex"], &"venom_kunai", false, AP),
			_mk_node(&"shd_active_socket", 2, 1, 3, [&"shd_venom"], &"shadow_step", true, AP, "Active Socket"),
			_mk_node(&"shd_mirage", 3, 0, 6, [&"shd_venom_kunai"], &"mirage_strike", false, AP),
			_mk_node(&"shd_passive_socket", 3, 1, 6, [&"shd_active_socket"], &"lethal_precision", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tome_nightblade.tres"
	)

	# TOME 4: VANGUARD ARTS (replaces attack or defense)
	_mk_tree(
		&"tome_vanguard", "Vanguard Arts", "VGD", "Heavy Guard & Blade", "Vanguard",
		"Pohon rahasia garda depan! Mengganti slot Attack atau Defense dengan kombinasi Sword Wave, Aegis Shockwave & Riposte.",
		Color(1.0, 0.78, 0.32), "res://assets/ui/tome_vanguard.png", true, [&"attack", &"defense"],
		[
			_mk_node(&"vgd_might", 1, 0, 0, [], &"vanguard_might", false, PS),
			_mk_node(&"vgd_unbreakable", 1, 1, 0, [], &"unbreakable", false, PS),
			_mk_node(&"vgd_sword_wave", 2, 0, 3, [&"vgd_might"], &"sword_wave", false, AP),
			_mk_node(&"vgd_active_socket", 2, 1, 3, [&"vgd_unbreakable"], &"aegis_shockwave", true, AP, "Active Socket"),
			_mk_node(&"vgd_whirlwind", 3, 0, 6, [&"vgd_sword_wave"], &"whirlwind_slash", false, AP),
			_mk_node(&"vgd_passive_socket", 3, 1, 6, [&"vgd_active_socket"], &"riposte_mastery", true, PS, "Passive Socket"),
		],
		"res://resources/classes/tome_vanguard.tres"
	)


func _mk_tome_item(iid: StringName, iname: String, desc: String, icon_path: String, tome_id: StringName, rarity: ItemData.Rarity, val: int) -> void:
	var it := ItemData.new()
	it.item_id = iid
	it.item_name = iname
	it.description = desc
	if ResourceLoader.exists(icon_path):
		it.icon = load(icon_path) as Texture2D
	it.item_type = ItemData.ItemType.CLASS_EMBLEM
	it.rarity = rarity
	it.max_stack = 1
	it.is_stackable = false
	it.sell_value = val
	it.unlocks_class_id = tome_id
	_save_res(it, "res://resources/items/%s.tres" % String(iid))


func _mk_book(iid: StringName, iname: String, desc: String, icon_path: String, skill_id: StringName, rarity: ItemData.Rarity, val: int) -> void:
	var it := ItemData.new()
	it.item_id = iid
	it.item_name = iname
	it.description = desc
	if ResourceLoader.exists(icon_path):
		it.icon = load(icon_path) as Texture2D
	it.item_type = ItemData.ItemType.SKILL_BOOK
	it.rarity = rarity
	it.max_stack = 1
	it.is_stackable = false
	it.sell_value = val
	it.teaches_skill_id = skill_id
	_save_res(it, "res://resources/items/%s.tres" % String(iid))


func _build_all_tomes_and_books() -> void:
	# 4 Alternate Tree Tomes (preserving Wave 10 emblem_* item IDs for 100% compatibility!)
	_mk_tome_item(
		&"emblem_swordsman", "Tome of the Vanguard",
		"Kitab rahasia garda depan. Pelajari di Tas [I] untuk membuka Pohon Vanguard Arts (+1 SP) — dapat menggantikan slot Attack atau Defense di Skill Tree [T]!",
		"res://assets/items/emblem_swordsman.png", &"tome_vanguard", ItemData.Rarity.RARE, 40
	)
	_mk_tome_item(
		&"emblem_assassin", "Tome of the Nightblade",
		"Kitab rahasia pemburu malam. Pelajari di Tas [I] untuk membuka Pohon Nightblade Arts (+1 SP) — dapat menggantikan slot Agility atau Battle di Skill Tree [T]!",
		"res://assets/items/emblem_assassin.png", &"tome_nightblade", ItemData.Rarity.RARE, 60
	)
	_mk_tome_item(
		&"emblem_mage", "Tome of Pyromancy",
		"Kitab rahasia sihir api. Pelajari di Tas [I] untuk membuka Pohon Pyromancer Arts (+1 SP) — dapat menggantikan slot Attack atau Magic di Skill Tree [T]!",
		"res://assets/items/emblem_mage.png", &"tome_pyromancer", ItemData.Rarity.RARE, 60
	)
	_mk_tome_item(
		&"tome_cryomancer", "Tome of Cryomancy",
		"Kitab rahasia sihir es. Pelajari di Tas [I] untuk membuka Pohon Cryomancer Arts (+1 SP) — dapat menggantikan slot Magic atau Defense di Skill Tree [T]!",
		"res://assets/items/tome_cryomancer.png", &"tome_cryomancer", ItemData.Rarity.RARE, 60
	)

	# 15 Collectible Skill Books (Grimoire Tomes — bebas dipasang di [SWAP] Socket pohon mana pun!)
	_mk_book(&"book_flame_cleave", "Grimoire: Flame Cleave", "Mengajarkan skill aktif Flame Cleave (tebasan api + Burn DoT 3d). Bebas dipasang di Socket [SWAP] Aktif pohon mana pun!", "res://assets/items/book_flame_cleave.png", &"flame_cleave", ItemData.Rarity.RARE, 55)
	_mk_book(&"book_aegis_slam", "Grimoire: Aegis Shockwave", "Mengajarkan skill aktif Aegis Shockwave (hentakan perisai 360 derajat + STUN). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_aegis_slam.png", &"aegis_shockwave", ItemData.Rarity.EPIC, 75)
	_mk_book(&"book_venom_kunai", "Grimoire: Venom Kunai", "Mengajarkan skill aktif Venom Kunai (3 kunai kipas beracun Poison DoT 3d). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_venom_kunai.png", &"venom_kunai", ItemData.Rarity.RARE, 50)
	_mk_book(&"book_mirage_strike", "Grimoire: Mirage Strike", "Mengajarkan skill aktif Mirage Strike (dash tembus + ledakan tebasan silang tertunda). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_mirage_strike.png", &"mirage_strike", ItemData.Rarity.EPIC, 75)
	_mk_book(&"book_meteor_flare", "Grimoire: Meteor Flare", "Mengajarkan skill aktif Meteor Flare (bola api ledakan AoE + Burn DoT 3d). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_meteor_flare.png", &"meteor_flare", ItemData.Rarity.LEGENDARY, 110)
	_mk_book(&"book_frost_lance", "Grimoire: Frost Lance", "Mengajarkan skill aktif Frost Lance (tombak es menembus + Slow 45%). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_frost_lance.png", &"frost_lance", ItemData.Rarity.RARE, 55)
	_mk_book(&"book_second_wind", "Grimoire: Second Wind", "Mengajarkan skill aktif Second Wind (pulihkan 35%+ HP & +40+ Stamina instan). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_second_wind.png", &"second_wind", ItemData.Rarity.UNCOMMON, 45)
	_mk_book(&"book_brave_aura", "Grimoire: Brave Aura", "Mengajarkan skill aktif Brave Aura (buff +6..+14 ATK selama 20+ detik). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_brave_aura.png", &"brave_aura", ItemData.Rarity.UNCOMMON, 50)
	_mk_book(&"book_swift_aura", "Grimoire: Swift Aura", "Mengajarkan skill aktif Swift Aura (buff +18..+30% SPD & Regen Stamina 20+ detik). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_swift_aura.png", &"swift_aura", ItemData.Rarity.RARE, 55)
	_mk_book(&"book_barrier_aura", "Grimoire: Barrier Aura", "Mengajarkan skill aktif Barrier Aura (pulihkan HP & buff +5..+13 DEF 20+ detik). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_barrier_aura.png", &"barrier_aura", ItemData.Rarity.RARE, 60)
	_mk_book(&"book_lucky_strike", "Grimoire: Lucky Strike", "Mengajarkan skill aktif Lucky Strike (serangan bintang Crit tinggi + bonus Koin JACKPOT!). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_lucky_strike.png", &"lucky_strike", ItemData.Rarity.RARE, 55)
	_mk_book(&"book_execution_slash", "Grimoire: Execution Slash", "Mengajarkan skill aktif Execution Slash (+50% damage eksekusi pada target <= 50% HP + lifesteal!). Bebas dipasang di Socket [SWAP] Aktif!", "res://assets/items/book_execution_slash.png", &"execution_slash", ItemData.Rarity.EPIC, 70)
	_mk_book(&"book_vampiric_edge", "Grimoire: Vampiric Edge", "Mengajarkan skill pasif Vampiric Edge (+3 HP/Lv tiap Critical atau membunuh musuh). Bebas dipasang di Socket [SWAP] Pasif!", "res://assets/items/book_vampiric_edge.png", &"vampiric_edge", ItemData.Rarity.EPIC, 80)
	_mk_book(&"book_overcharge", "Grimoire: Overcharge Mastery", "Mengajarkan skill pasif Overcharge Mastery (-6% Cooldown & +8% Skill DMG per Lv). Bebas dipasang di Socket [SWAP] Pasif!", "res://assets/items/book_overcharge.png", &"overcharge_mastery", ItemData.Rarity.EPIC, 80)
	_mk_book(&"book_fortune_seeker", "Grimoire: Fortune Seeker", "Mengajarkan skill pasif Fortune Seeker (+12% Koin, +10% EXP, & +8% Drop Bonus per Lv). Bebas dipasang di Socket [SWAP] Pasif!", "res://assets/items/book_fortune_seeker.png", &"fortune_seeker", ItemData.Rarity.RARE, 65)


func _mk_weapon(
	iid: StringName,
	iname: String,
	desc: String,
	icon_path: String,
	sheet_path: String,
	style: StringName,
	rarity: ItemData.Rarity,
	atk: int,
	hp: int,
	spd: float,
	crit: float,
	aspd: float,
	val: int
) -> void:
	var eq := EquipmentData.new()
	eq.item_id = iid
	eq.item_name = iname
	eq.description = desc
	eq.icon = load(icon_path) as Texture2D
	eq.item_type = ItemData.ItemType.WEAPON
	eq.rarity = rarity
	eq.max_stack = 1
	eq.is_stackable = false
	eq.sell_value = val
	eq.equipment_slot = EquipmentData.EquipmentSlot.WEAPON
	eq.weapon_style = style
	eq.attack_bonus = atk
	eq.health_bonus = hp
	eq.movement_speed_bonus = spd
	eq.bonus_crit_chance = crit
	eq.attack_speed_bonus = aspd
	eq.visual_layer = &"weapon"
	eq.visual_texture = load(sheet_path) as Texture2D
	_save_res(eq, "res://resources/equipment/%s.tres" % String(iid))


func _build_all_weapons() -> void:
	_mk_weapon(
		&"twin_daggers", "Twin Daggers",
		"Sepasang belati ringan super cepat dengan bonus Crit & Attack Speed. Cocok untuk build Agility & Battle!",
		"res://assets/items/twin_daggers.png", "res://assets/characters/equipment/twin_daggers_sheet.png",
		&"dagger", ItemData.Rarity.UNCOMMON, 9, 0, 8.0, 0.10, 0.18, 38
	)
	_mk_weapon(
		&"shadow_fang", "Shadow Fang",
		"Belati ungu berkilau tempaan Bengkel FT dengan rasio Crit tajam & kecepatan tebasan ekstrem.",
		"res://assets/items/shadow_fang.png", "res://assets/characters/equipment/shadow_fang_sheet.png",
		&"dagger", ItemData.Rarity.EPIC, 15, 0, 12.0, 0.18, 0.25, 95
	)
	_mk_weapon(
		&"apprentice_staff", "Apprentice Staff",
		"Tongkat sihir berujung kristal biru. Memasang Tongkat mengubah serangan dasar [J] menjadi tembakan Magic Bolt jarak menengah!",
		"res://assets/items/apprentice_staff.png", "res://assets/characters/equipment/apprentice_staff_sheet.png",
		&"staff", ItemData.Rarity.UNCOMMON, 10, 10, 0.0, 0.08, 0.0, 38
	)
	_mk_weapon(
		&"astral_grimoire", "Astral Grimoire",
		"Tongkat astral berkristal ungu tempaan Bengkel FT. Menembakkan Magic Bolt jarak menengah dengan daya hancur & Crit tinggi!",
		"res://assets/items/astral_grimoire.png", "res://assets/characters/equipment/astral_grimoire_sheet.png",
		&"staff", ItemData.Rarity.EPIC, 16, 20, 4.0, 0.15, 0.05, 95
	)
