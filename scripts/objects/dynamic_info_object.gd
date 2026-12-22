class_name DynamicInfoObject
extends StaticBody2D

## DynamicInfoObject.gd
## Interactive campus interior station that builds dynamic RPG content on demand:
## - &"guild_board": Live Adventurer Guild Rank status, GP progress, Gold & Mission summary.
## - &"guild_trophies": Live Hall of Fame Achievements (8 trophies) & Adventure Statistics.
## - &"bestiary": Live Library Monster Archive showing defeated creatures, lore, & combat tips.

@export var info_mode: StringName = &"guild_board" # &"guild_board", &"guild_trophies", or &"bestiary"
@export var prompt_label: String = "Baca Papan Misi Guild"

@onready var interactable: Interactable = get_node_or_null("Interactable") as Interactable


func _ready() -> void:
	y_sort_enabled = true
	collision_layer = 1
	collision_mask = 0

	if not interactable:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		interactable.collision_layer = 128
		interactable.collision_mask = 0
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 34.0
		col.shape = shape
		col.position = Vector2(0.0, 6.0)
		interactable.add_child(col)
		add_child(interactable)

	interactable.interaction_text = prompt_label
	if not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node) -> void:
	var title: String = ""
	var content: String = ""
	if info_mode == &"bestiary":
		title = "Arsip Bestiary UNTIDAR"
		content = _build_bestiary_text()
	elif info_mode == &"guild_trophies":
		title = "Lemari Trofi & Pencapaian Petualang"
		content = _build_guild_trophies_text()
	else:
		title = "Papan Misi & Peringkat Guild UNTIDAR"
		content = _build_guild_board_text()

	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("info_panel_requested"):
		eb.info_panel_requested.emit(title, content)


func _build_guild_board_text() -> String:
	var stats := CharacterStats.get_default()
	var qm := QuestManager.get_default()

	var rank_str: String = String(stats.guild_rank) if stats else "E"
	var gp: int = stats.guild_points if stats else 0
	var next_gp: int = stats.get_next_rank_points() if stats else 100
	var gold: int = stats.gold if stats else 0
	var lvl: int = stats.level if stats else 1

	var lines: Array[String] = []
	lines.append("Status Petualang: Lv.%d  |  Guild Rank %s (%d/%d GP)  |  %d Koin" % [lvl, rank_str, gp, next_gp, gold])
	lines.append("Jalur Promosi: Rank E -> D (100) -> C (250) -> B (450) -> A (700) -> S (1000 GP)")
	lines.append("")
	lines.append("Daftar Misi Guild:")

	if qm:
		for q in qm.get_all_quests():
			var st := qm.get_quest_state(q.quest_id)
			var tag := "[Tersedia]"
			if st:
				match st.status:
					QuestRuntimeState.QuestStatus.ACTIVE:
						tag = "[Aktif]"
					QuestRuntimeState.QuestStatus.COMPLETED:
						tag = "[Selesai - Siap Klaim!]"
					QuestRuntimeState.QuestStatus.REWARD_CLAIMED:
						tag = "[Tuntas]"
					_:
						tag = "[Tersedia]" if qm.can_accept_quest(q.quest_id) else "[Terkunci]"
			lines.append("• %s %s (+%d EXP, +%d Koin)" % [tag, q.title, q.reward_exp, q.reward_gold])
	else:
		lines.append("• Bicara dengan Prof. Untidar di lobi Rektorat atau Kael di Zona Dungeon!")

	return "\n".join(lines)


func _build_bestiary_text() -> String:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var kills: Dictionary = dm.get_all_bestiary_kills() if (dm and dm.has_method("get_all_bestiary_kills")) else {}
	var boss_done: bool = dm != null and dm.has_method("is_boss_defeated") and dm.is_boss_defeated(&"boss_gorgon")

	var entries := [
		{
			"id": "dummy_slime",
			"name": "Slime Kampus / Perbatasan",
			"tip": "Lambat tapi bergerombol. Mudah dilibas dengan Combo 3-Hit [J] atau Heavy Cleave [L]. Drop: Slime Jelly (jual di Kantin!)."
		},
		{
			"id": "spitter_slime",
			"name": "Slime Peludah (Ranged)",
			"tip": "Menembakkan bola asam jarak jauh setelah garis bidik hijau. Dash [Spasi] menembus proyektil atau balas dari jauh dengan Arcane Bolt [R]!"
		},
		{
			"id": "wild_charger",
			"name": "Babi Hutan Tidar (Lembah Open-World)",
			"tip": "Cepat dan agresif dengan serudukan garis oranye (! SERUDUK !). Dash ke samping [Spasi] atau Perfect Parry [F] untuk langsung men-stun!"
		},
		{
			"id": "dungeon_sentinel",
			"name": "Ksatria Penjaga Labirin (Mini-Boss Lt. 2)",
			"tip": "Meluncur cepat mengikuti garis merah! Tekan [F] tepat sebelum tabrakan untuk PERFECT PARRY -> langsung STUNNED & terbuka untuk combo!"
		},
		{
			"id": "boss_gorgon",
			"name": "Boss Gorgon Penjaga Labirin",
			"tip": "Di bawah 50% HP masuk fase ENRAGED dengan Lunge + Slam 360 derajat. Dash keluar dari lingkaran merah & parry serangan garisnya!"
		},
		{
			"id": "meadow_poring",
			"name": "Meadow Blob (Lv.1 • Air • Pasif)",
			"tip": "Monster ramah di Greenwind Plains. Tidak menyerang kecuali diprovokasi. Lemah terhadap Holy/Angin! Drop langka: Meadow Blob Card."
		},
		{
			"id": "fluffy_hopper",
			"name": "Fluffy Hopper (Lv.2 • Netral • Pasif)",
			"tip": "Kelinci lincah di padang rumput. Drop Four-Leaf Clover & Fluffy Hopper Card (+SPD & +Crit!)."
		},
		{
			"id": "silk_larva",
			"name": "Silk Larva (Lv.3 • Tanah • Pasif)",
			"tip": "Ulat hijau gemuk yang lemah terhadap elemen Api (1.5x DMG). Drop Silk Larva Card (+Max HP & +Stamina)."
		},
		{
			"id": "bard_cricket",
			"name": "Meadow Cricket (Lv.4 • Tanah • Agresif)",
			"tip": "Belalang pendekar cepat di Greenwind Plains. Gunakan Flame Cleave / Meteor Flare (Api 1.5x!). Drop Meadow Cricket Card."
		},
		{
			"id": "king_poring_mvp",
			"name": "King Poring [MVP] (Lv.6 • Air • Field MVP)",
			"tip": "Raja Slime bermahkota di utara Greenwind Plains! Hindari lompatan shockwave merah muda, serang dengan Sword Wave/Aegis (1.35x). Drop King Poring MVP Card!"
		},
		{
			"id": "forest_shroom",
			"name": "Shroomling (Lv.5 • Tanah • Pasif)",
			"tip": "Jamur hutan di Moonshade Forest yang menyemburkan spora saat diserang. Lemah elemen Api (1.5x). Drop Glowing Spore Cap & Shroomling Card."
		},
		{
			"id": "timber_wolf",
			"name": "Timber Wolf (Lv.7 • Tanah • Pack-Assist)",
			"tip": "Hati-hati! Menyerang 1 serigala akan memanggil kawanannya dalam radius 115px! Efektif diatasi dengan AoE Api / Whirlwind. Drop Timber Wolf Card."
		},
		{
			"id": "moss_treant",
			"name": "Moss Treant (Lv.8 • Tanah • Agresif)",
			"tip": "Roh pohon berlumut dengan DEF tebal. Gunakan skill Api (Flame Cleave / Meteor Flare) untuk 1.5x damage! Drop Moss Treant Card."
		},
		{
			"id": "forest_grizzly",
			"name": "Forest Grizzly (Lv.9 • Tanah • Agresif)",
			"tip": "Beruang raksasa penghuni hutan dalam. Hantaman beratnya menyakitkan — manfaatkan Perfect Parry [F] dan skill elemen Api!"
		},
		{
			"id": "kitsune_mvp",
			"name": "Moonlight Fox [MVP] (Lv.11 • Api • Field MVP)",
			"tip": "Rubah berekor sembilan di kuil utara Moonshade Forest! Menembakkan 3 bola api kipas. Lemah terhadap Frost Lance (Es 1.5x!). Drop Moonlight Fox MVP Card!"
		},
		{
			"id": "sand_strider",
			"name": "Sand Strider (Lv.10 • Api • Charger)",
			"tip": "Makhluk gurun cepat di Sunscorch Ruins yang menerjang lurus. Lemah Es (1.5x) & mudah dihentikan dengan Perfect Parry [F]."
		},
		{
			"id": "ember_scorpion",
			"name": "Ember Scorpion (Lv.11 • Api • Agresif)",
			"tip": "Kalajengking bara beracun di gurun pasir. Gunakan Frost Lance (Es 1.5x + Slow!). Drop Ember Scorpion Card."
		},
		{
			"id": "ruin_mummy",
			"name": "Ruin Mummy (Lv.13 • Undead • Agresif)",
			"tip": "Mumi penjaga reruntuhan kuno. Sangat lemah terhadap Api (1.5x) dan Holy (1.35x)! Drop Ancient Bandage & Ruin Mummy Card."
		},
		{
			"id": "sand_golem",
			"name": "Sand Golem (Lv.14 • Tanah • Agresif)",
			"tip": "Golem batu pasir bertubuh kokoh dengan pertahanan tinggi. Bakar dengan skill elemen Api (1.5x) untuk menembus zirah batunya!"
		},
		{
			"id": "pharaoh_mvp",
			"name": "Pharaoh Guardian [MVP] (Lv.16 • Undead • Field MVP)",
			"tip": "Penguasa legendaris di altar utara Sunscorch Ruins! Melepas 6 baut pasir & nova emas. Lemah Api (1.5x) & Holy (1.35x). Drop Pharaoh MVP Card!"
		},
		{
			"id": "crypt_zombie",
			"name": "Crypt Zombie (Lv.9 • Undead • Moonshade Crypt)",
			"tip": "Zombi kuil kuno berjimat dahi. Lemah terhadap Fire Converter (1.5x) & Holy Scroll (1.35x)! Drop Elunium Shard & Crypt Zombie Card."
		},
		{
			"id": "bone_archer",
			"name": "Bone Archer (Lv.10 • Undead • Moonshade Crypt)",
			"tip": "Pemanah tengkorak jarak jauh. Dash menembus panah tulang lalu serang dengan senjata Fire/Holy! Drop Oridecon Shard & Bone Archer Card."
		},
		{
			"id": "phantom_wisp",
			"name": "Phantom Wisp (Lv.11 • Undead • Moonshade Crypt)",
			"tip": "Roh kuil lincah dengan proyektil gelap kembar. Lemah Api (1.5x) & Holy (1.35x). Drop Elunium Shard & Phantom Wisp Card."
		},
		{
			"id": "ember_ninetail",
			"name": "Ember Nine-Tail (Lv.12 • Api • Moonshade Crypt)",
			"tip": "Rubah api berekor sembilan di ruang dalam Crypt. Gunakan Frost Converter / Frost Lance (1.5x)! Drop Oridecon Shard & Ember Nine-Tail Card."
		},
		{
			"id": "empress_kitsune_mvp",
			"name": "Empress Kitsune [MVP] (Lv.15 • Api • Crypt MVP)",
			"tip": "Ratu Moonshade Crypt dengan semburan api biru-emas & slam 360°! Lapisi senjata dengan Frost Converter (1.5x). Drop Oridecon/Elunium & Empress Kitsune Card!"
		},
		{
			"id": "tomb_hound",
			"name": "Tomb Hound (Lv.13 • Undead • Pack-Assist)",
			"tip": "Anjing mumi cepat di Sunscorch Pyramid yang memanggil kawanannya! Atasi dengan Fire Converter + AoE. Drop Oridecon Shard & Tomb Hound Card."
		},
		{
			"id": "gilded_serpent",
			"name": "Gilded Serpent (Lv.15 • Tanah • Sunscorch Pyramid)",
			"tip": "Kobra kuil emas bersemburan racun. Lemah terhadap elemen Api (1.5x)! Drop Elunium Shard & Frost Converter."
		},
		{
			"id": "obsidian_minotaur",
			"name": "Obsidian Minotaur (Lv.16 • Api • Sunscorch Pyramid)",
			"tip": "Minotaur kapak bara yang menerjang lurus! Parry [F] lalu hajar dengan Frost Converter / Frost Lance (1.5x). Drop Oridecon Shard & Obsidian Minotaur Card."
		},
		{
			"id": "jackal_warden",
			"name": "Jackal Warden (Lv.18 • Undead • Sunscorch Pyramid)",
			"tip": "Penjaga Anubis elite dengan tombak & baut gelap. Lemah Api (1.5x) & Holy (1.35x). Drop Elunium Shard & Holy Scroll."
		},
		{
			"id": "sovereign_osiris_mvp",
			"name": "Sovereign Osiris [MVP] (Lv.20 • Undead • Endgame MVP)",
			"tip": "Raja Firaun Kegelapan di ruang tahta Sunscorch Pyramid! Melepas 8 baut kutukan & slam emas. Bawa Fire Converter (1.5x) / Holy Scroll (1.35x)! Drop Oridecon Claymore & Osiris Card!"
		},
	]

	var lines: Array[String] = ["Catatan Ekspedisi Monster Universitas Tidar:"]
	for e in entries:
		var cid: String = str(e["id"])
		var cnt: int = int(kills.get(cid, 0))
		if cid == "boss_gorgon" and boss_done and cnt == 0:
			cnt = 1
		if cnt > 0:
			lines.append("• %s [Dikalahkan: %dx]\n  Tips: %s" % [str(e["name"]), cnt, str(e["tip"])])
		else:
			lines.append("• %s [Belum Ditemukan — Kalahkan di medan tempur untuk membuka arsip!]" % str(e["name"]))
	return "\n".join(lines)


func _build_guild_trophies_text() -> String:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var stats := CharacterStats.get_default()
	var adv: Dictionary = dm.get_adventure_stats() if (dm and dm.has_method("get_adventure_stats")) else {}
	var achs: Array[Dictionary] = dm.get_all_achievements_status() if (dm and dm.has_method("get_all_achievements_status")) else []
	var app: Dictionary = dm.get_character_appearance() if (dm and dm.has_method("get_character_appearance")) else {}

	var pname: String = str(app.get("player_name", "Petualang"))
	var lvl: int = stats.level if stats else 1
	var rank_str: String = String(stats.guild_rank) if stats else "E"
	var unlocked_cnt: int = int(adv.get("achievements_unlocked", 0))
	var total_cnt: int = int(adv.get("achievements_total", achs.size()))

	var lines: Array[String] = []
	lines.append("Pahlawan: %s  |  Lv.%d  |  Guild Rank %s  |  Trofi: %d/%d" % [pname, lvl, rank_str, unlocked_cnt, total_cnt])
	lines.append("Statistik: Waktu %s  |  Musuh %d  |  Parry %d  |  Tempa FT %d  |  Peti %d" % [
		str(adv.get("playtime_formatted", "00:00")),
		int(adv.get("total_kills", 0)),
		int(adv.get("total_parries", 0)),
		int(adv.get("total_upgrades", 0)),
		int(adv.get("chests_opened_count", 0)),
	])
	lines.append("")
	lines.append("Daftar Pencapaian Ruang Guild UNTIDAR:")
	for entry in achs:
		var ok: bool = bool(entry.get("unlocked", false))
		var badge: String = "[✓]" if ok else "[ ]"
		var short_desc: String = _short_trophy_hint(entry.get("id", &"") as StringName)
		lines.append("%s %s — %s" % [badge, str(entry.get("title", "")), short_desc])
	return "\n".join(lines)


func _short_trophy_hint(aid: StringName) -> String:
	match aid:
		&"first_steps_hero": return "Mulai petualangan / Misi Pertama"
		&"slime_hunter": return "Kalahkan 5 monster"
		&"parry_master": return "3x Perfect Parry [F]"
		&"wilds_explorer": return "Jelajahi Lembah & Hutan Tidar"
		&"blacksmith_apprentice": return "Upgrade / Craft di Bengkel FT"
		&"treasure_seeker": return "Buka 4 peti harta karun"
		&"sentinel_slayer": return "Kalahkan Ksatria Penjaga Lt.2"
		&"untidar_champion": return "Taklukkan Boss Gorgon Labirin"
		&"field_explorer": return "Kunjungi Plains, Forest & Ruins"
		&"card_collector": return "Pasang Monster Card di Tas [I]"
		&"mvp_hunter": return "Kalahkan salah satu Field MVP"
		&"over_refiner": return "Tempa equipment hingga +5..+7"
		&"osiris_vanquisher": return "Taklukkan MVP Sovereign Osiris"
		_: return "Pencapaian Petualang UNTIDAR"
