extends Node

## DataManager.gd
## Central persistence, Save/Load, Web Base64 backup, settings storage,
## and cross-scene runtime session manager for Petualang Untidar.
## Runs in PROCESS_MODE_ALWAYS so saves/loads work cleanly from Pause/GameOver menus.

signal save_completed(save_path: String)
signal save_failed(reason: String)
signal load_completed(save_path: String)
signal load_failed(reason: String)
signal settings_changed(settings: Dictionary)
signal appearance_changed(profile: Dictionary)
signal waypoint_discovered(waypoint_id: StringName, title: String)
signal time_mode_changed(new_mode: StringName)
signal bank_storage_changed
signal aura_setting_changed(enabled: bool)
signal weather_changed(new_weather: StringName)
signal world_render_mode_changed(new_mode: StringName)
signal bounties_changed
signal bounty_completed(bounty_id: StringName)

const BANK_STORAGE_CAPACITY: int = 20
const WEATHER_MODES: Array[StringName] = [&"auto", &"clear", &"active"]
const WEATHER_CYCLE_INTERVAL_SEC: float = 90.0
const MAX_ACTIVE_BOUNTIES: int = 2
const BOUNTY_REROLL_COST: int = 20

const BOUNTY_CATALOG: Array[Dictionary] = [
	{
		"id": &"bounty_plains_sweep",
		"tier": "E-D",
		"title": "Pemburu Padang (Lv.1-5)",
		"zone_hint": "Greenwind Plains",
		"desc": "Kalahkan 5 monster di Greenwind Plains.",
		"targets": [&"meadow_poring", &"fluffy_hopper", &"silk_larva", &"bard_cricket", &"meadow_cricket"],
		"target_count": 5,
		"gold": 75,
		"exp": 60,
		"items": [{"id": &"fly_wing", "qty": 2}, {"id": &"pet_food", "qty": 2}],
	},
	{
		"id": &"bounty_hopper_hunt",
		"tier": "E-D",
		"title": "Jejak Kelinci Padang (Lv.2-5)",
		"zone_hint": "Greenwind Plains",
		"desc": "Kalahkan 4 Fluffy Hopper atau Silk Larva.",
		"targets": [&"fluffy_hopper", &"silk_larva"],
		"target_count": 4,
		"gold": 80,
		"exp": 65,
		"items": [{"id": &"health_potion", "qty": 2}, {"id": &"taming_treat", "qty": 1}],
	},
	{
		"id": &"bounty_slime_purge",
		"tier": "E-D",
		"title": "Pembersihan Slime (Lv.1-5)",
		"zone_hint": "Kampus / Greenwind Plains",
		"desc": "Kalahkan 5 Slime, Spitter Slime, atau Meadow Blob.",
		"targets": [&"dummy_slime", &"spitter_slime", &"meadow_poring"],
		"target_count": 5,
		"gold": 70,
		"exp": 55,
		"items": [{"id": &"fly_wing", "qty": 2}, {"id": &"stamina_tonic", "qty": 1}],
	},
	{
		"id": &"bounty_wolf_pack",
		"tier": "C-B",
		"title": "Pembersih Serigala (Lv.5-10)",
		"zone_hint": "Moonshade Forest",
		"desc": "Kalahkan 4 Timber Wolf atau Shroomling di Moonshade Forest.",
		"targets": [&"timber_wolf", &"forest_shroom", &"moss_treant"],
		"target_count": 4,
		"gold": 125,
		"exp": 110,
		"items": [{"id": &"converter_fire", "qty": 2}],
	},
	{
		"id": &"bounty_forest_canopy",
		"tier": "C-B",
		"title": "Penjaga Rimba Bambu (Lv.6-10)",
		"zone_hint": "Moonshade Forest",
		"desc": "Kalahkan 5 monster di Moonshade Forest.",
		"targets": [&"timber_wolf", &"forest_shroom", &"moss_treant", &"forest_grizzly", &"kitsune_mvp"],
		"target_count": 5,
		"gold": 145,
		"exp": 125,
		"items": [{"id": &"pet_food", "qty": 2}, {"id": &"butterfly_wing", "qty": 1}],
	},
	{
		"id": &"bounty_crypt_cleanse",
		"tier": "C-B",
		"title": "Penakluk Makam (Lv.8-14)",
		"zone_hint": "Moonshade Crypt",
		"desc": "Kalahkan 5 monster di Moonshade Crypt.",
		"targets": [&"crypt_zombie", &"bone_archer", &"phantom_wisp", &"ember_ninetail", &"empress_kitsune_mvp"],
		"target_count": 5,
		"gold": 185,
		"exp": 160,
		"items": [{"id": &"elunium_shard", "qty": 1}, {"id": &"converter_holy", "qty": 1}],
	},
	{
		"id": &"bounty_desert_patrol",
		"tier": "A-S",
		"title": "Patroli Gurun Emas (Lv.9-15)",
		"zone_hint": "Sunscorch Ruins",
		"desc": "Kalahkan 5 monster di Sunscorch Ruins.",
		"targets": [&"sand_strider", &"ember_scorpion", &"ruin_mummy", &"sand_golem", &"gilded_serpent", &"pharaoh_mvp"],
		"target_count": 5,
		"gold": 215,
		"exp": 190,
		"items": [{"id": &"converter_frost", "qty": 2}, {"id": &"fly_wing", "qty": 1}],
	},
	{
		"id": &"bounty_pyramid_guard",
		"tier": "A-S",
		"title": "Pengawal Piramida (Lv.13-20)",
		"zone_hint": "Sunscorch Ruins / Pyramid",
		"desc": "Kalahkan 5 monster di Sunscorch Ruins atau Sunscorch Pyramid.",
		"targets": [&"ember_scorpion", &"ruin_mummy", &"tomb_hound", &"obsidian_minotaur", &"jackal_warden", &"sand_golem", &"gilded_serpent", &"pharaoh_mvp", &"sovereign_osiris_mvp"],
		"target_count": 5,
		"gold": 260,
		"exp": 240,
		"items": [{"id": &"oridecon_shard", "qty": 1}, {"id": &"butterfly_wing", "qty": 1}],
	},
	{
		"id": &"bounty_mvp_slayer",
		"tier": "A-S",
		"title": "Perburuan Field MVP!",
		"zone_hint": "Field / Dungeon / Endless Spire",
		"desc": "Kalahkan 1 Field, Dungeon, atau Tower MVP mana pun!",
		"targets": [&"king_poring_mvp", &"kitsune_mvp", &"pharaoh_mvp", &"empress_kitsune_mvp", &"sovereign_osiris_mvp", &"valkyrie_lord_mvp"],
		"target_count": 1,
		"gold": 400,
		"exp": 320,
		"items": [{"id": &"oridecon_shard", "qty": 1}, {"id": &"elunium_shard", "qty": 1}],
	},
]

const DAY_CYCLE_DURATION_SEC: float = 300.0
const TIME_MODES: Array[StringName] = [&"auto", &"morning", &"sunset", &"night"]
const TIME_TINT_MORNING: Color = Color(1.0, 0.99, 0.955, 1.0)
const TIME_TINT_SUNSET: Color = Color(1.0, 0.84, 0.68, 1.0)
const TIME_TINT_NIGHT: Color = Color(0.58, 0.66, 0.88, 1.0)

const SAVE_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://savegame.json"
const SETTINGS_SAVE_PATH: String = "user://settings.json"
const DEFAULT_START_SCENE: String = "res://scenes/world/campus_tuguran.tscn"
const DEFAULT_APPEARANCE: Dictionary = {
	"player_name": "Petualang",
	"skin_preset": 0,
	"hair_color_preset": 0,
	"outfit_color_preset": 0,
}

const WAYPOINT_REGISTRY: Array[Dictionary] = [
	{
		"id": &"campus_gate",
		"title": "Gerbang Utama & Dojo Training",
		"subtitle": "Pintu Masuk Kampus Tuguran UNTIDAR & Arena Latihan",
		"scene_path": "res://scenes/world/campus_tuguran.tscn",
		"spawn_id": &"default",
		"default_unlocked": true,
	},
	{
		"id": &"campus_rektorat",
		"title": "Rektorat — Ruang Guild & Kantin",
		"subtitle": "Prof. Untidar, Aula Guild, Cermin Gaya, Kantin & Bengkel FT",
		"scene_path": "res://scenes/world/campus_tuguran.tscn",
		"spawn_id": &"from_rektorat",
		"default_unlocked": true,
	},
	{
		"id": &"dungeon_frontier",
		"title": "Zona Gerbang Dungeon",
		"subtitle": "Pos Ekspedisi Guild, Api Unggun & Gerbang Rift Labirin",
		"scene_path": "res://scenes/world/dungeon_frontier.tscn",
		"spawn_id": &"from_campus",
		"default_unlocked": false,
	},
	{
		"id": &"untidar_wilds",
		"title": "Lembah & Hutan Tidar (Open World)",
		"subtitle": "Padang Perburuan Liar, Sungai Berjembatan & Kemah Pengembara",
		"scene_path": "res://scenes/world/untidar_wilds.tscn",
		"spawn_id": &"from_campus",
		"default_unlocked": false,
	},
	{
		"id": &"field_greenwind_plains",
		"title": "Greenwind Plains (Lv.1-5)",
		"subtitle": "Padang Rumput Luas, Pos Kafra, Kincir Angin & MVP King Poring",
		"scene_path": "res://scenes/world/field_greenwind_plains.tscn",
		"spawn_id": &"kafra_outpost",
		"default_unlocked": false,
	},
	{
		"id": &"field_moonshade_forest",
		"title": "Moonshade Forest (Lv.5-10)",
		"subtitle": "Hutan Rimba Bambu, Pos Kafra, Serigala Pack & MVP Moonlight Fox",
		"scene_path": "res://scenes/world/field_moonshade_forest.tscn",
		"spawn_id": &"kafra_outpost",
		"default_unlocked": false,
	},
	{
		"id": &"field_sunscorch_ruins",
		"title": "Sunscorch Ruins (Lv.9-15)",
		"subtitle": "Reruntuhan Gurun Emas, Oasis, Pos Kafra & MVP Pharaoh Guardian",
		"scene_path": "res://scenes/world/field_sunscorch_ruins.tscn",
		"spawn_id": &"kafra_outpost",
		"default_unlocked": false,
	},
	{
		"id": &"ro_dungeon_payon_crypt",
		"title": "Moonshade Crypt (Lv.8-15)",
		"subtitle": "Ruang Bawah Tanah Roh Kuil, Oridecon/Elunium & MVP Empress Kitsune",
		"scene_path": "res://scenes/dungeon/ro_dungeon_payon_crypt.tscn",
		"spawn_id": &"kafra_outpost",
		"default_unlocked": false,
	},
	{
		"id": &"ro_dungeon_pyramid_vault",
		"title": "Sunscorch Pyramid (Lv.13-20)",
		"subtitle": "Endgame Vault Piramida, Minotaur & Endgame MVP Sovereign Osiris",
		"scene_path": "res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn",
		"spawn_id": &"kafra_outpost",
		"default_unlocked": false,
	},
	{
		"id": &"endless_tower",
		"title": "Endless Spire (10-Floor Tower)",
		"subtitle": "Menara Endgame 10 Lantai: Boss F3/F6/F9 & Valkyrie Sovereign MVP F10!",
		"scene_path": "res://scenes/dungeon/endless_tower.tscn",
		"spawn_id": &"from_frontier",
		"default_unlocked": false,
	},
]

const ACHIEVEMENTS: Array[Dictionary] = [
	{
		"id": &"first_steps_hero",
		"title": "Mahasiswa Baru UNTIDAR",
		"desc": "Memulai perjalanan petualang atau menerima Misi Pertama di Kampus Tuguran.",
	},
	{
		"id": &"slime_hunter",
		"title": "Pembasmi Slime",
		"desc": "Mengalahkan minimal 5 monster di sekitar Kampus, Lembah Tidar, atau Dungeon.",
	},
	{
		"id": &"parry_master",
		"title": "Master Parry",
		"desc": "Berhasil melakukan 3 kali Perfect Parry [F] yang menangkis serangan musuh.",
	},
	{
		"id": &"wilds_explorer",
		"title": "Penjelajah Lembah Tidar",
		"desc": "Menjelajahi alam terbuka Lembah & Hutan Tidar di sebelah timur kampus.",
	},
	{
		"id": &"blacksmith_apprentice",
		"title": "Pandai Besi FT",
		"desc": "Menempa upgrade (+1..+3) atau membuat perlengkapan di Bengkel Fakultas Teknik.",
	},
	{
		"id": &"treasure_seeker",
		"title": "Pemburu Harta",
		"desc": "Membuka minimal 4 peti harta karun di seluruh wilayah Kampus & Dungeon.",
	},
	{
		"id": &"sentinel_slayer",
		"title": "Penakluk Ksatria",
		"desc": "Mengalahkan Mini-Boss Ksatria Penjaga Labirin di Dungeon Lantai 2.",
	},
	{
		"id": &"untidar_champion",
		"title": "Pahlawan Kampus Tuguran",
		"desc": "Menaklukkan Boss Gorgon Penjaga Labirin di ruang terdalam Dungeon.",
	},
	{
		"id": &"field_explorer",
		"title": "Penjelajah Tiga Medan",
		"desc": "Mengunjungi Greenwind Plains, Moonshade Forest, dan Sunscorch Ruins.",
	},
	{
		"id": &"card_collector",
		"title": "Kolektor Kartu Monster",
		"desc": "Memasang Monster Card pada slot perlengkapan melalui Tas [I].",
	},
	{
		"id": &"mvp_hunter",
		"title": "Pemburu Field MVP",
		"desc": "Menaklukkan Field MVP legendaris di medan terbuka (King Poring / Moonlight Fox / Pharaoh).",
	},
	{
		"id": &"over_refiner",
		"title": "Master Over-Refine",
		"desc": "Berhasil menempa perlengkapan mencapai tingkat +5 atau lebih di Bengkel FT.",
	},
	{
		"id": &"osiris_vanquisher",
		"title": "Penakluk Sovereign Osiris",
		"desc": "Mengalahkan Endgame MVP Sovereign Osiris di ruang tahta Sunscorch Pyramid.",
	},
	{
		"id": &"best_friend",
		"title": "Sahabat Sejati Pet",
		"desc": "Mencapai tingkat keakraban Loyal ★ (>=90) pada salah satu Pet Companion.",
	},
	{
		"id": &"master_angler",
		"title": "Ahli Pancing & Tambang",
		"desc": "Berhasil memancing 3 kali atau menambang 3 bongkahan ore di alam terbuka.",
	},
	{
		"id": &"party_leader",
		"title": "Komandan Party",
		"desc": "Merekrut dan memanggil Rekan Mercenary AI pertama untuk bertempur bersama.",
	},
	{
		"id": &"spire_conqueror",
		"title": "Penakluk Endless Spire",
		"desc": "Menaklukkan Lantai 10 Endless Spire & mengalahkan Valkyrie Sovereign [MVP].",
	},
	{
		"id": &"bounty_veteran",
		"title": "Pemburu Kontrak Veteran",
		"desc": "Menyelesaikan 3 Kontrak Bounty berburu dari Papan Bounty / Layanan Kafra.",
	},
]

# Registry mapping stable StringName item_id -> Resource path (.tres)
var _item_registry: Dictionary = {
	&"health_potion": "res://resources/items/health_potion.tres",
	&"stamina_tonic": "res://resources/items/stamina_tonic.tres",
	&"kupat_tahu": "res://resources/items/kupat_tahu.tres",
	&"es_kopi_susu": "res://resources/items/es_kopi_susu.tres",
	&"nasi_rames_untidar": "res://resources/items/nasi_rames_untidar.tres",
	&"slime_jelly": "res://resources/items/slime_jelly.tres",
	&"wild_fang": "res://resources/items/wild_fang.tres",
	&"crystal_core": "res://resources/items/crystal_core.tres",
	&"dungeon_key": "res://resources/items/dungeon_key.tres",
	&"wooden_sword": "res://resources/equipment/wooden_sword.tres",
	&"iron_sword": "res://resources/equipment/iron_sword.tres",
	&"steel_blade": "res://resources/equipment/steel_blade.tres",
	&"crystal_tidar_blade": "res://resources/equipment/crystal_tidar_blade.tres",
	&"twin_daggers": "res://resources/equipment/twin_daggers.tres",
	&"shadow_fang": "res://resources/equipment/shadow_fang.tres",
	&"apprentice_staff": "res://resources/equipment/apprentice_staff.tres",
	&"astral_grimoire": "res://resources/equipment/astral_grimoire.tres",
	&"cloth_armor": "res://resources/equipment/cloth_armor.tres",
	&"leather_armor": "res://resources/equipment/leather_armor.tres",
	&"knight_vest": "res://resources/equipment/knight_vest.tres",
	&"bandana_petualang": "res://resources/equipment/bandana_petualang.tres",
	&"jimat_untidar": "res://resources/equipment/jimat_untidar.tres",
	&"hunter_ring": "res://resources/equipment/hunter_ring.tres",
	&"emblem_swordsman": "res://resources/items/emblem_swordsman.tres",
	&"emblem_assassin": "res://resources/items/emblem_assassin.tres",
	&"emblem_mage": "res://resources/items/emblem_mage.tres",
	&"tome_cryomancer": "res://resources/items/tome_cryomancer.tres",
	&"book_flame_cleave": "res://resources/items/book_flame_cleave.tres",
	&"book_aegis_slam": "res://resources/items/book_aegis_slam.tres",
	&"book_venom_kunai": "res://resources/items/book_venom_kunai.tres",
	&"book_mirage_strike": "res://resources/items/book_mirage_strike.tres",
	&"book_meteor_flare": "res://resources/items/book_meteor_flare.tres",
	&"book_frost_lance": "res://resources/items/book_frost_lance.tres",
	&"book_second_wind": "res://resources/items/book_second_wind.tres",
	&"book_vampiric_edge": "res://resources/items/book_vampiric_edge.tres",
	&"book_overcharge": "res://resources/items/book_overcharge.tres",
	&"book_fortune_seeker": "res://resources/items/book_fortune_seeker.tres",
	&"book_brave_aura": "res://resources/items/book_brave_aura.tres",
	&"book_swift_aura": "res://resources/items/book_swift_aura.tres",
	&"book_barrier_aura": "res://resources/items/book_barrier_aura.tres",
	&"book_lucky_strike": "res://resources/items/book_lucky_strike.tres",
	&"book_execution_slash": "res://resources/items/book_execution_slash.tres",
	&"fly_wing": "res://resources/items/fly_wing.tres",
	&"butterfly_wing": "res://resources/items/butterfly_wing.tres",
	&"clover_leaf": "res://resources/items/clover_leaf.tres",
	&"spore_cap": "res://resources/items/spore_cap.tres",
	&"ancient_bandage": "res://resources/items/ancient_bandage.tres",
	&"sunblade_saber": "res://resources/equipment/sunblade_saber.tres",
	&"desert_mantle": "res://resources/equipment/desert_mantle.tres",
	&"card_meadow_poring": "res://resources/items/card_meadow_poring.tres",
	&"card_fluffy_hopper": "res://resources/items/card_fluffy_hopper.tres",
	&"card_silk_larva": "res://resources/items/card_silk_larva.tres",
	&"card_bard_cricket": "res://resources/items/card_bard_cricket.tres",
	&"card_king_poring_mvp": "res://resources/items/card_king_poring_mvp.tres",
	&"card_forest_shroom": "res://resources/items/card_forest_shroom.tres",
	&"card_timber_wolf": "res://resources/items/card_timber_wolf.tres",
	&"card_moss_treant": "res://resources/items/card_moss_treant.tres",
	&"card_kitsune_mvp": "res://resources/items/card_kitsune_mvp.tres",
	&"card_ember_scorpion": "res://resources/items/card_ember_scorpion.tres",
	&"card_ruin_mummy": "res://resources/items/card_ruin_mummy.tres",
	&"card_pharaoh_mvp": "res://resources/items/card_pharaoh_mvp.tres",
	&"converter_fire": "res://resources/items/converter_fire.tres",
	&"converter_frost": "res://resources/items/converter_frost.tres",
	&"converter_holy": "res://resources/items/converter_holy.tres",
	&"oridecon_shard": "res://resources/items/oridecon_shard.tres",
	&"elunium_shard": "res://resources/items/elunium_shard.tres",
	&"oridecon_claymore": "res://resources/equipment/oridecon_claymore.tres",
	&"valkyrie_circlet": "res://resources/equipment/valkyrie_circlet.tres",
	&"card_crypt_zombie": "res://resources/items/card_crypt_zombie.tres",
	&"card_bone_archer": "res://resources/items/card_bone_archer.tres",
	&"card_phantom_wisp": "res://resources/items/card_phantom_wisp.tres",
	&"card_ember_ninetail": "res://resources/items/card_ember_ninetail.tres",
	&"card_empress_kitsune_mvp": "res://resources/items/card_empress_kitsune_mvp.tres",
	&"card_tomb_hound": "res://resources/items/card_tomb_hound.tres",
	&"card_obsidian_minotaur": "res://resources/items/card_obsidian_minotaur.tres",
	&"card_sovereign_osiris_mvp": "res://resources/items/card_sovereign_osiris_mvp.tres",
	&"hunter_shortbow": "res://resources/equipment/hunter_shortbow.tres",
	&"windrunner_longbow": "res://resources/equipment/windrunner_longbow.tres",
	&"titan_greatsword": "res://resources/equipment/titan_greatsword.tres",
	&"dragonbone_halberd": "res://resources/equipment/dragonbone_halberd.tres",
	&"arcane_hood": "res://resources/equipment/arcane_hood.tres",
	&"arcane_robe": "res://resources/equipment/arcane_robe.tres",
	&"ranger_hood": "res://resources/equipment/ranger_hood.tres",
	&"ranger_cloak": "res://resources/equipment/ranger_cloak.tres",
	&"shadow_mask": "res://resources/equipment/shadow_mask.tres",
	&"shadow_garb": "res://resources/equipment/shadow_garb.tres",
	&"vanguard_helm": "res://resources/equipment/vanguard_helm.tres",
	&"vanguard_plate": "res://resources/equipment/vanguard_plate.tres",
	&"mana_crystal_charm": "res://resources/equipment/mana_crystal_charm.tres",
	&"feather_boots_charm": "res://resources/equipment/feather_boots_charm.tres",
	&"berserker_fang_ring": "res://resources/equipment/berserker_fang_ring.tres",
	&"egg_poring": "res://resources/items/egg_poring.tres",
	&"egg_hopper": "res://resources/items/egg_hopper.tres",
	&"egg_wolf_pup": "res://resources/items/egg_wolf_pup.tres",
	&"egg_fox_spirit": "res://resources/items/egg_fox_spirit.tres",
	&"egg_golden_scarab": "res://resources/items/egg_golden_scarab.tres",
	&"pet_food": "res://resources/items/pet_food.tres",
	&"taming_treat": "res://resources/items/taming_treat.tres",
	&"river_carp": "res://resources/items/river_carp.tres",
	&"crystal_trout": "res://resources/items/crystal_trout.tres",
	&"golden_koi": "res://resources/items/golden_koi.tres",
	&"sunken_pouch": "res://resources/items/sunken_pouch.tres",
	&"old_boot": "res://resources/items/old_boot.tres",
	&"iron_ore": "res://resources/items/iron_ore.tres",
	&"contract_vanguard": "res://resources/items/contract_vanguard.tres",
	&"contract_archer": "res://resources/items/contract_archer.tres",
	&"contract_cleric": "res://resources/items/contract_cleric.tres",
	&"card_valkyrie_lord_mvp": "res://resources/items/card_valkyrie_lord_mvp.tres",
	&"aether_valkyrie_wings": "res://resources/equipment/aether_valkyrie_wings.tres",
	&"aetherblade": "res://resources/equipment/aetherblade.tres",
}

# Persistent world state across scenes and saves
var _opened_chests: Dictionary = {}   # StringName -> bool
var _unlocked_doors: Dictionary = {}  # StringName -> bool
var _defeated_bosses: Dictionary = {} # StringName -> bool
var _intro_seen: bool = false
var _bestiary_kills: Dictionary = {}  # String -> int (enemy_type_id -> count)
var _character_appearance: Dictionary = DEFAULT_APPEARANCE.duplicate()
var _discovered_waypoints: Dictionary = {&"campus_gate": true, &"campus_rektorat": true}
var world_time_hours: float = 9.0
var time_mode: StringName = &"auto"
var aura_enabled: bool = true
var world_render_mode: StringName = &"25d"
var weather_mode: StringName = &"auto"
var current_weather: StringName = &"clear"
var _weather_cycle_timer: float = 0.0
var _auto_weather_active: bool = false
var _active_bounties: Dictionary = {} # StringName bounty_id -> int progress
var _board_bounty_ids: Array[StringName] = [
	&"bounty_plains_sweep",
	&"bounty_slime_purge",
	&"bounty_wolf_pack",
	&"bounty_crypt_cleanse",
	&"bounty_pyramid_guard",
	&"bounty_mvp_slayer",
]
var total_bounties_completed: int = 0
var playtime_seconds: float = 0.0
var total_kills: int = 0
var total_parries: int = 0
var total_upgrades: int = 0
var total_fish_caught: int = 0
var total_ores_mined: int = 0
var _discovered_cards: Dictionary = {} # StringName card_id -> bool
var best_tower_floor: int = 0
var total_tower_clears: int = 0
var _unlocked_achievements: Dictionary = {} # StringName -> bool
var _victory_shown: bool = false
var _bank_storage_slots: Array[Dictionary] = [] # Fixed 20 slots: {} or {"item_id": StringName, "quantity": int}

# Pending state payloads applied when the next WorldBase enters the tree
var _pending_load_data: Dictionary = {}
var _pending_session_data: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bank_slots_initialized()
	load_settings()
	var eb := get_node_or_null("/root/EventBus")
	if eb:
		if eb.has_signal("enemy_defeated_at") and not eb.enemy_defeated_at.is_connected(_on_enemy_defeated_for_bestiary):
			eb.enemy_defeated_at.connect(_on_enemy_defeated_for_bestiary)
		if eb.has_signal("quest_accepted") and not eb.quest_accepted.is_connected(_on_quest_activity_for_achievement):
			eb.quest_accepted.connect(_on_quest_activity_for_achievement)
		if eb.has_signal("quest_completed") and not eb.quest_completed.is_connected(_on_quest_activity_for_achievement):
			eb.quest_completed.connect(_on_quest_activity_for_achievement)
		if eb.has_signal("area_entered") and not eb.area_entered.is_connected(_on_area_entered_for_achievement):
			eb.area_entered.connect(_on_area_entered_for_achievement)
	print("[DataManager] Initialized (Save Schema v%d)." % SAVE_VERSION)


func _process(delta: float) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm and "current_state" in gm and int(gm.current_state) == 2: # GameState.PLAYING
		playtime_seconds += delta
		if time_mode == &"auto":
			world_time_hours = fposmod(world_time_hours + delta * (24.0 / DAY_CYCLE_DURATION_SEC), 24.0)
		if weather_mode == &"auto":
			_weather_cycle_timer += delta
			if _weather_cycle_timer >= WEATHER_CYCLE_INTERVAL_SEC:
				_weather_cycle_timer = 0.0
				var next_active: bool = randf() < 0.30
				if next_active != _auto_weather_active:
					_auto_weather_active = next_active
					current_weather = &"rain" if _auto_weather_active else &"clear"
					weather_changed.emit(current_weather)


func _on_quest_activity_for_achievement(quest_id: StringName) -> void:
	if quest_id != &"":
		unlock_achievement(&"first_steps_hero")


func _on_area_entered_for_achievement(area_id: StringName) -> void:
	if area_id == &"untidar_wilds":
		unlock_achievement(&"wilds_explorer")
	elif area_id in [&"field_greenwind_plains", &"field_moonshade_forest", &"field_sunscorch_ruins"]:
		discover_waypoint(area_id, true)
		_check_field_explorer_achievement()
	elif area_id in [&"ro_dungeon_payon_crypt", &"ro_dungeon_pyramid_vault"]:
		discover_waypoint(area_id, true)


func _check_field_explorer_achievement() -> void:
	if (
		is_waypoint_discovered(&"field_greenwind_plains")
		and is_waypoint_discovered(&"field_moonshade_forest")
		and is_waypoint_discovered(&"field_sunscorch_ruins")
	):
		unlock_achievement(&"field_explorer")


func _on_enemy_defeated_for_bestiary(
	enemy_id: StringName,
	_pos: Vector2,
	_exp_reward: int,
	_loot_table: LootTable,
	enemy_instance_id: int
) -> void:
	var key_id: StringName = enemy_id
	if enemy_instance_id != 0 and is_instance_id_valid(enemy_instance_id):
		var obj: Object = instance_from_id(enemy_instance_id)
		if obj is BaseEnemy:
			key_id = (obj as BaseEnemy).get_quest_target_id()
	record_enemy_kill(key_id)
	record_bounty_kill(key_id, enemy_id)


# --- Item Resource Registry ---

func register_item_resource(item_id: StringName, resource_path: String) -> void:
	if item_id == &"" or resource_path.is_empty():
		return
	_item_registry[item_id] = resource_path


func resolve_item_resource(item_id: StringName) -> ItemData:
	if item_id == &"":
		return null
	var path: String = str(_item_registry.get(item_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	return res as ItemData


# --- Persistent World Flags ---

func mark_chest_opened(chest_id: StringName, silent: bool = false) -> void:
	if chest_id != &"":
		_opened_chests[chest_id] = true
		if not silent and get_opened_chests_count() >= 4:
			unlock_achievement(&"treasure_seeker")


func is_chest_opened(chest_id: StringName) -> bool:
	return _opened_chests.has(chest_id) and bool(_opened_chests[chest_id])


func get_opened_chests_count() -> int:
	var cnt: int = 0
	for k in _opened_chests.keys():
		if bool(_opened_chests[k]):
			cnt += 1
	return cnt


func mark_door_unlocked(door_id: StringName) -> void:
	if door_id != &"":
		_unlocked_doors[door_id] = true


func is_door_unlocked(door_id: StringName) -> bool:
	return _unlocked_doors.has(door_id) and bool(_unlocked_doors[door_id])


func mark_boss_defeated(boss_id: StringName, silent: bool = false) -> void:
	if boss_id != &"":
		_defeated_bosses[boss_id] = true
		if not silent:
			if boss_id == &"dungeon_sentinel":
				unlock_achievement(&"sentinel_slayer")
			elif boss_id == &"boss_gorgon":
				unlock_achievement(&"untidar_champion")


func is_boss_defeated(boss_id: StringName) -> bool:
	return _defeated_bosses.has(boss_id) and bool(_defeated_bosses[boss_id])


func mark_intro_seen(seen: bool = true, silent: bool = false) -> void:
	_intro_seen = seen
	if seen and not silent:
		unlock_achievement(&"first_steps_hero")


func is_intro_seen() -> bool:
	return _intro_seen


func record_enemy_kill(enemy_type_id: StringName) -> void:
	if enemy_type_id == &"":
		return
	var k: String = String(enemy_type_id)
	_bestiary_kills[k] = int(_bestiary_kills.get(k, 0)) + 1
	total_kills += 1
	if total_kills >= 5:
		unlock_achievement(&"slime_hunter")
	if enemy_type_id == &"dungeon_sentinel":
		unlock_achievement(&"sentinel_slayer")
	elif enemy_type_id == &"boss_gorgon":
		unlock_achievement(&"untidar_champion")


func record_parry() -> void:
	total_parries += 1
	if total_parries >= 3:
		unlock_achievement(&"parry_master")


func record_forge_action() -> void:
	total_upgrades += 1
	unlock_achievement(&"blacksmith_apprentice")


func record_mvp_defeat(mvp_id: StringName) -> void:
	if mvp_id != &"":
		mark_boss_defeated(mvp_id, true)
	unlock_achievement(&"mvp_hunter")
	if mvp_id == &"sovereign_osiris_mvp":
		unlock_achievement(&"osiris_vanquisher")


func has_seen_victory() -> bool:
	return _victory_shown


func mark_victory_shown(shown: bool = true) -> void:
	_victory_shown = shown


# --- Achievements & Adventure Statistics (Persistent & Backwards-Compatible) ---

func get_achievement_definition(achievement_id: StringName) -> Dictionary:
	for entry in ACHIEVEMENTS:
		if entry["id"] == achievement_id:
			return entry
	return {}


func is_achievement_unlocked(achievement_id: StringName) -> bool:
	return _unlocked_achievements.has(achievement_id) and bool(_unlocked_achievements[achievement_id])


func unlock_achievement(achievement_id: StringName, silent: bool = false) -> bool:
	var def := get_achievement_definition(achievement_id)
	if def.is_empty():
		return false
	if is_achievement_unlocked(achievement_id):
		return false
	_unlocked_achievements[achievement_id] = true
	if not silent and is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("achievement_unlocked"):
			eb.achievement_unlocked.emit(achievement_id, String(def["title"]), String(def["desc"]))
	return true


func get_unlocked_achievement_count() -> int:
	var cnt: int = 0
	for entry in ACHIEVEMENTS:
		if is_achievement_unlocked(entry["id"] as StringName):
			cnt += 1
	return cnt


func get_all_achievements_status() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in ACHIEVEMENTS:
		var aid: StringName = entry["id"] as StringName
		out.append({
			"id": aid,
			"title": String(entry["title"]),
			"desc": String(entry["desc"]),
			"unlocked": is_achievement_unlocked(aid),
		})
	return out


func format_playtime(seconds_val: float = -1.0) -> String:
	var sec: int = maxi(0, int(floor(playtime_seconds if seconds_val < 0.0 else seconds_val)))
	var mins: int = sec / 60
	var rem_s: int = sec % 60
	var hrs: int = mins / 60
	if hrs > 0:
		return "%02d:%02d:%02d" % [hrs, mins % 60, rem_s]
	return "%02d:%02d" % [mins, rem_s]


func get_adventure_stats() -> Dictionary:
	return {
		"playtime_seconds": playtime_seconds,
		"playtime_formatted": format_playtime(playtime_seconds),
		"total_kills": total_kills,
		"total_parries": total_parries,
		"total_upgrades": total_upgrades,
		"chests_opened_count": get_opened_chests_count(),
		"achievements_unlocked": get_unlocked_achievement_count(),
		"achievements_total": ACHIEVEMENTS.size(),
	}


func get_enemy_kill_count(enemy_type_id: StringName) -> int:
	return int(_bestiary_kills.get(String(enemy_type_id), 0))


func get_all_bestiary_kills() -> Dictionary:
	return _bestiary_kills.duplicate()


# --- Character Appearance Profile (Persistent & Backwards-Compatible) ---

func get_character_appearance() -> Dictionary:
	return _character_appearance.duplicate()


func set_character_appearance(profile: Dictionary, apply_live: bool = true) -> void:
	var pname: String = str(profile.get("player_name", "Petualang")).strip_edges()
	if pname.is_empty():
		pname = "Petualang"
	if pname.length() > 14:
		pname = pname.substr(0, 14)
	_character_appearance = {
		"player_name": pname,
		"skin_preset": clampi(int(profile.get("skin_preset", 0)), 0, ModularVisuals.SKIN_PRESETS.size() - 1),
		"hair_color_preset": clampi(int(profile.get("hair_color_preset", 0)), 0, ModularVisuals.HAIR_PRESETS.size() - 1),
		"outfit_color_preset": clampi(int(profile.get("outfit_color_preset", 0)), 0, ModularVisuals.OUTFIT_PRESETS.size() - 1),
	}
	if apply_live and is_inside_tree():
		for p in get_tree().get_nodes_in_group(&"player"):
			if p is Player:
				apply_appearance_to_player(p as Player)
	appearance_changed.emit(_character_appearance.duplicate())


func reset_character_appearance(apply_live: bool = true) -> void:
	set_character_appearance(DEFAULT_APPEARANCE, apply_live)


func apply_appearance_to_player(player: Player) -> void:
	if not player or not is_instance_valid(player):
		return
	var vis := player.modular_visuals if player.modular_visuals else (player.get_node_or_null("ModularVisuals") as ModularVisuals)
	if vis and vis.has_method("apply_appearance_profile"):
		vis.apply_appearance_profile(_character_appearance)


# --- Fast Travel Waypoints (Persistent & Backwards-Compatible) ---

func get_waypoint_info(wp_id: StringName) -> Dictionary:
	for wp in WAYPOINT_REGISTRY:
		if wp["id"] == wp_id:
			return wp
	return {}


func is_waypoint_discovered(wp_id: StringName) -> bool:
	return _discovered_waypoints.has(wp_id) and bool(_discovered_waypoints[wp_id])


func get_discovered_waypoints() -> Array[StringName]:
	var out: Array[StringName] = []
	for wp in WAYPOINT_REGISTRY:
		var wid: StringName = wp["id"] as StringName
		if is_waypoint_discovered(wid):
			out.append(wid)
	return out


func discover_waypoint(wp_id: StringName, notify_toast: bool = true) -> bool:
	var info := get_waypoint_info(wp_id)
	if info.is_empty():
		return false
	if is_waypoint_discovered(wp_id):
		return false
	_discovered_waypoints[wp_id] = true
	if wp_id in [&"field_greenwind_plains", &"field_moonshade_forest", &"field_sunscorch_ruins"]:
		_check_field_explorer_achievement()
	var wp_title: String = String(info["title"])
	waypoint_discovered.emit(wp_id, wp_title)
	if notify_toast and is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		var players := get_tree().get_nodes_in_group(&"player")
		if eb and eb.has_signal("show_floating_text") and not players.is_empty() and players[0] is Node2D:
			var ppos: Vector2 = (players[0] as Node2D).global_position
			eb.show_floating_text.emit("Waypoint Baru Terbuka: %s!" % wp_title, ppos + Vector2(0.0, -28.0), Color(0.46, 0.96, 1.0))
	return true


func _reset_default_waypoints() -> void:
	_discovered_waypoints.clear()
	for wp in WAYPOINT_REGISTRY:
		if bool(wp.get("default_unlocked", false)):
			_discovered_waypoints[wp["id"] as StringName] = true


# --- Dynamic Outdoor Time-of-Day Cycle (Pagi -> Senja Emas -> Malam Berpendar) ---

func get_time_mode() -> StringName:
	return time_mode


func set_time_mode(mode: StringName) -> void:
	if not TIME_MODES.has(mode):
		return
	if time_mode != mode:
		time_mode = mode
		time_mode_changed.emit(time_mode)


func cycle_time_mode() -> StringName:
	var idx: int = TIME_MODES.find(time_mode)
	var next_mode: StringName = TIME_MODES[(idx + 1) % TIME_MODES.size()]
	set_time_mode(next_mode)
	return next_mode


func get_time_mode_label(mode: StringName = &"") -> String:
	var m: StringName = mode if mode != &"" else time_mode
	match m:
		&"morning": return "Pagi"
		&"sunset": return "Senja"
		&"night": return "Malam"
		_: return "Otomatis"


func set_world_time_hours(hours: float) -> void:
	world_time_hours = fposmod(hours, 24.0)


func get_effective_time_hours() -> float:
	match time_mode:
		&"morning": return 10.0
		&"sunset": return 17.0
		&"night": return 21.5
		_: return world_time_hours


func get_time_phase() -> StringName:
	var h: float = get_effective_time_hours()
	if h >= 6.0 and h < 15.5:
		return &"morning"
	if h >= 15.5 and h < 18.5:
		return &"sunset"
	if h >= 5.0 and h < 6.0:
		return &"dawn"
	return &"night"


func get_outdoor_lighting_state() -> Dictionary:
	var h: float = get_effective_time_hours()
	var tint: Color = TIME_TINT_MORNING
	var lamp_alpha: float = 0.14
	var lamp_scale: float = 0.85
	var fireflies: bool = false
	var phase: StringName = &"morning"
	var label: String = "Pagi"
	var badge_color: Color = Color(1.0, 0.90, 0.42)

	if h >= 6.0 and h < 15.5:
		tint = TIME_TINT_MORNING
		lamp_alpha = 0.14
		lamp_scale = 0.85
		fireflies = false
		phase = &"morning"
		label = "Pagi"
		badge_color = Color(1.0, 0.90, 0.42)
	elif h >= 15.5 and h < 17.0:
		var t: float = clampf((h - 15.5) / 1.5, 0.0, 1.0)
		tint = TIME_TINT_MORNING.lerp(TIME_TINT_SUNSET, t)
		lamp_alpha = lerpf(0.14, 0.56, t)
		lamp_scale = lerpf(0.85, 1.06, t)
		fireflies = false
		phase = &"sunset"
		label = "Senja"
		badge_color = Color(1.0, 0.66, 0.32)
	elif h >= 17.0 and h < 18.5:
		var t: float = clampf((h - 17.0) / 1.5, 0.0, 1.0)
		tint = TIME_TINT_SUNSET.lerp(TIME_TINT_NIGHT, t)
		lamp_alpha = lerpf(0.56, 0.92, t)
		lamp_scale = lerpf(1.06, 1.28, t)
		fireflies = h >= 17.8
		phase = &"sunset" if h < 18.0 else &"night"
		label = "Senja" if h < 18.0 else "Malam"
		badge_color = Color(1.0, 0.66, 0.32) if h < 18.0 else Color(0.62, 0.80, 1.0)
	elif h >= 5.0 and h < 6.0:
		var t: float = clampf(h - 5.0, 0.0, 1.0)
		if t < 0.5:
			tint = TIME_TINT_NIGHT.lerp(TIME_TINT_SUNSET, t * 2.0)
		else:
			tint = TIME_TINT_SUNSET.lerp(TIME_TINT_MORNING, (t - 0.5) * 2.0)
		lamp_alpha = lerpf(0.92, 0.14, t)
		lamp_scale = lerpf(1.28, 0.85, t)
		fireflies = h < 5.4
		phase = &"dawn"
		label = "Fajar"
		badge_color = Color(1.0, 0.78, 0.52)
	else:
		tint = TIME_TINT_NIGHT
		lamp_alpha = 0.92
		lamp_scale = 1.28
		fireflies = true
		phase = &"night"
		label = "Malam"
		badge_color = Color(0.62, 0.80, 1.0)

	return {
		"tint": tint,
		"lamp_alpha": lamp_alpha,
		"lamp_scale": lamp_scale,
		"fireflies": fireflies,
		"phase": phase,
		"label": label,
		"badge_color": badge_color,
	}


func grant_new_game_starter_pack(player: Player) -> void:
	if not player or not is_instance_valid(player):
		return
	if player.character_stats:
		player.character_stats.add_gold(30)
	if player.inventory_manager:
		var potion: ItemData = resolve_item_resource(&"health_potion")
		if potion:
			player.inventory_manager.add_item(potion, 2)


func _ensure_bank_slots_initialized() -> void:
	if _bank_storage_slots.size() == BANK_STORAGE_CAPACITY:
		return
	_bank_storage_slots.clear()
	for _i in range(BANK_STORAGE_CAPACITY):
		_bank_storage_slots.append({})


func clear_bank_storage() -> void:
	_bank_storage_slots.clear()
	for _i in range(BANK_STORAGE_CAPACITY):
		_bank_storage_slots.append({})
	bank_storage_changed.emit()


func get_bank_capacity() -> int:
	return BANK_STORAGE_CAPACITY


func get_bank_used_count() -> int:
	_ensure_bank_slots_initialized()
	var used: int = 0
	for s in _bank_storage_slots:
		if not s.is_empty() and int(s.get("quantity", 0)) > 0:
			used += 1
	return used


func get_bank_slot(slot_idx: int) -> Dictionary:
	_ensure_bank_slots_initialized()
	if slot_idx < 0 or slot_idx >= _bank_storage_slots.size():
		return {"slot_index": slot_idx, "is_empty": true, "item_id": &"", "quantity": 0, "item_data": null}
	var entry: Dictionary = _bank_storage_slots[slot_idx]
	if entry.is_empty() or int(entry.get("quantity", 0)) <= 0:
		return {"slot_index": slot_idx, "is_empty": true, "item_id": &"", "quantity": 0, "item_data": null}
	var iid: StringName = entry.get("item_id", &"") as StringName
	var qty: int = int(entry.get("quantity", 0))
	var item_res: ItemData = resolve_item_resource(iid)
	if not item_res:
		return {"slot_index": slot_idx, "is_empty": true, "item_id": &"", "quantity": 0, "item_data": null}
	return {
		"slot_index": slot_idx,
		"is_empty": false,
		"item_id": iid,
		"quantity": qty,
		"item_data": item_res,
	}


func can_store_item_in_bank(item: ItemData) -> bool:
	if not item or item.item_id == &"":
		return false
	if item.item_type == ItemData.ItemType.QUEST_ITEM or item.item_id == &"dungeon_key":
		return false
	return true


func deposit_to_bank(inv: InventoryManager, inv_slot_idx: int, quantity: int = -1) -> int:
	_ensure_bank_slots_initialized()
	if not inv or not inv.is_valid_slot(inv_slot_idx):
		return 0
	var sdata := inv.get_slot_data(inv_slot_idx)
	if sdata.is_empty() or sdata.get("is_empty", true):
		return 0
	var item := sdata.get("item_data") as ItemData
	var available: int = int(sdata.get("quantity", 0))
	if not item or available <= 0 or not can_store_item_in_bank(item):
		return 0

	var req_qty: int = available if quantity <= 0 else clampi(quantity, 1, available)
	var remaining: int = req_qty
	var moved: int = 0

	# First top up existing bank stacks if stackable
	if item.is_stackable and item.max_stack > 1:
		for i in range(_bank_storage_slots.size()):
			var b := _bank_storage_slots[i]
			if not b.is_empty() and b.get("item_id", &"") == item.item_id:
				var cur_q: int = int(b.get("quantity", 0))
				var space: int = maxi(0, item.max_stack - cur_q)
				if space > 0:
					var to_put: int = mini(remaining, space)
					b["quantity"] = cur_q + to_put
					remaining -= to_put
					moved += to_put
					if remaining <= 0:
						break

	# Then place into empty bank slots
	if remaining > 0:
		var slot_cap: int = item.max_stack if item.is_stackable else 1
		for i in range(_bank_storage_slots.size()):
			if _bank_storage_slots[i].is_empty():
				var to_put: int = mini(remaining, slot_cap)
				_bank_storage_slots[i] = {"item_id": item.item_id, "quantity": to_put}
				remaining -= to_put
				moved += to_put
				if remaining <= 0:
					break

	if moved <= 0:
		return 0

	if not inv.remove_item_from_slot(inv_slot_idx, moved):
		# Extremely rare fallback rollback: shouldn't happen since validated above
		return 0

	bank_storage_changed.emit()
	return moved


func withdraw_from_bank(inv: InventoryManager, bank_slot_idx: int, quantity: int = -1) -> int:
	_ensure_bank_slots_initialized()
	if not inv or bank_slot_idx < 0 or bank_slot_idx >= _bank_storage_slots.size():
		return 0
	var entry: Dictionary = _bank_storage_slots[bank_slot_idx]
	if entry.is_empty():
		return 0
	var iid: StringName = entry.get("item_id", &"") as StringName
	var available: int = int(entry.get("quantity", 0))
	var item: ItemData = resolve_item_resource(iid)
	if not item or available <= 0:
		_bank_storage_slots[bank_slot_idx] = {}
		bank_storage_changed.emit()
		return 0

	var req_qty: int = available if quantity <= 0 else clampi(quantity, 1, available)
	var added: int = inv.add_item(item, req_qty)
	if added <= 0:
		return 0

	var left: int = available - added
	if left <= 0:
		_bank_storage_slots[bank_slot_idx] = {}
	else:
		_bank_storage_slots[bank_slot_idx]["quantity"] = left

	bank_storage_changed.emit()
	return added


func record_fish_caught() -> void:
	total_fish_caught += 1
	if total_fish_caught >= 3:
		unlock_achievement(&"master_angler")


func record_ore_mined() -> void:
	total_ores_mined += 1
	if total_ores_mined >= 3:
		unlock_achievement(&"master_angler")


func discover_card(card_id: StringName) -> bool:
	if card_id == &"":
		return false
	if bool(_discovered_cards.get(card_id, false)):
		return false
	_discovered_cards[card_id] = true
	return true


func is_card_discovered(card_id: StringName) -> bool:
	return bool(_discovered_cards.get(card_id, false))


func get_discovered_card_count() -> int:
	var n: int = 0
	for k in _discovered_cards.keys():
		if bool(_discovered_cards[k]):
			n += 1
	return n


func get_codex_passive_bonuses() -> Dictionary:
	var cnt: int = get_discovered_card_count()
	return {
		"hp": 15 if cnt >= 3 else 0,
		"atk": 4 if cnt >= 6 else 0,
		"def": 4 if cnt >= 10 else 0,
		"crit_chance": 0.06 if cnt >= 15 else 0.0,
		"skill_power": 10 if cnt >= 15 else 0,
		"gold_mult": 0.15 if cnt >= 20 else 0.0,
		"drop_rate_bonus": 0.10 if cnt >= 20 else 0.0,
	}


func record_tower_floor_clear(floor_num: int) -> void:
	best_tower_floor = maxi(best_tower_floor, clampi(floor_num, 0, 10))
	if floor_num >= 10:
		total_tower_clears += 1


# --- Wave 18: Visual Aura & Dynamic Weather Settings ---

func set_aura_enabled(enabled: bool) -> void:
	if aura_enabled == enabled:
		return
	aura_enabled = enabled
	aura_setting_changed.emit(aura_enabled)


func toggle_aura_enabled() -> bool:
	set_aura_enabled(not aura_enabled)
	return aura_enabled


func set_world_render_mode(mode: StringName) -> void:
	var resolved: StringName = &"2d" if mode == &"2d" else &"25d"
	if world_render_mode == resolved:
		return
	world_render_mode = resolved
	world_render_mode_changed.emit(world_render_mode)


func toggle_world_render_mode() -> StringName:
	set_world_render_mode(&"2d" if world_render_mode == &"25d" else &"25d")
	return world_render_mode


func get_world_render_mode_label() -> String:
	return "2.5D Putar 360°" if world_render_mode == &"25d" else "2D Klasik"


func set_weather_mode(mode: StringName) -> void:
	var resolved: StringName = mode if WEATHER_MODES.has(mode) else &"auto"
	weather_mode = resolved
	if weather_mode == &"clear":
		_auto_weather_active = false
		current_weather = &"clear"
	elif weather_mode == &"active":
		_auto_weather_active = true
		current_weather = &"rain"
	else:
		current_weather = &"rain" if _auto_weather_active else &"clear"
	weather_changed.emit(current_weather)


func cycle_weather_mode() -> StringName:
	var idx: int = WEATHER_MODES.find(weather_mode)
	var next_mode: StringName = WEATHER_MODES[(idx + 1) % WEATHER_MODES.size()]
	set_weather_mode(next_mode)
	return next_mode


func get_weather_mode_label() -> String:
	match weather_mode:
		&"clear":
			return "Cerah"
		&"active":
			return "Efek Aktif"
		_:
			return "Otomatis"


func set_current_weather(weather_id: StringName) -> void:
	if weather_id not in [&"clear", &"rain", &"petal_mist", &"sand_breeze"]:
		return
	current_weather = weather_id
	_auto_weather_active = (weather_id != &"clear")
	weather_changed.emit(current_weather)


func get_effective_weather_for_zone(zone_id: StringName) -> StringName:
	if not WeatherOverlay.is_outdoor_zone(zone_id):
		return &"clear"
	if weather_mode == &"clear":
		return &"clear"
	if weather_mode == &"active":
		return WeatherOverlay.get_biome_weather_for_zone(zone_id)
	# Auto mode: use biome-appropriate weather whenever active!
	if _auto_weather_active:
		if current_weather in [&"rain", &"petal_mist", &"sand_breeze"]:
			return WeatherOverlay.get_biome_weather_for_zone(zone_id)
		return WeatherOverlay.get_biome_weather_for_zone(zone_id)
	return &"clear"


# --- Wave 18: Repeating Eden-Group Bounty Hunting Board ---

func get_bounty_definition(bounty_id: StringName) -> Dictionary:
	for b in BOUNTY_CATALOG:
		if (b["id"] as StringName) == bounty_id:
			return b
	return {}


func get_board_bounty_ids() -> Array[StringName]:
	return _board_bounty_ids.duplicate()


func get_active_bounties() -> Dictionary:
	return _active_bounties.duplicate()


func get_active_bounty_count() -> int:
	return _active_bounties.size()


func is_bounty_active(bounty_id: StringName) -> bool:
	return _active_bounties.has(bounty_id)


func get_bounty_progress(bounty_id: StringName) -> int:
	return int(_active_bounties.get(bounty_id, 0))


func is_bounty_ready_to_claim(bounty_id: StringName) -> bool:
	if not _active_bounties.has(bounty_id):
		return false
	var def := get_bounty_definition(bounty_id)
	if def.is_empty():
		return false
	return int(_active_bounties[bounty_id]) >= int(def.get("target_count", 1))


func accept_bounty(bounty_id: StringName) -> bool:
	var def := get_bounty_definition(bounty_id)
	if def.is_empty():
		return false
	if _active_bounties.has(bounty_id):
		return false
	if _active_bounties.size() >= MAX_ACTIVE_BOUNTIES:
		return false
	_active_bounties[bounty_id] = 0
	bounties_changed.emit()
	return true


func abandon_bounty(bounty_id: StringName) -> bool:
	if not _active_bounties.has(bounty_id):
		return false
	_active_bounties.erase(bounty_id)
	bounties_changed.emit()
	return true


func record_bounty_kill(enemy_type_id: StringName, raw_enemy_id: StringName = &"") -> void:
	if _active_bounties.is_empty():
		return
	var any_changed: bool = false
	for bid_v in _active_bounties.keys():
		var bid: StringName = bid_v as StringName
		var def := get_bounty_definition(bid)
		if def.is_empty():
			continue
		var target_cnt: int = int(def.get("target_count", 1))
		var cur: int = int(_active_bounties[bid])
		if cur >= target_cnt:
			continue
		var targets: Array = def.get("targets", []) as Array
		var matched: bool = (enemy_type_id in targets) or (raw_enemy_id != &"" and raw_enemy_id in targets)
		if not matched:
			var t_low: String = String(enemy_type_id).to_lower()
			for tg in targets:
				if String(tg).to_lower() == t_low:
					matched = true
					break
		if matched:
			cur = mini(target_cnt, cur + 1)
			_active_bounties[bid] = cur
			any_changed = true
			if cur >= target_cnt:
				bounty_completed.emit(bid)
				var eb := get_node_or_null("/root/EventBus")
				if eb and eb.has_signal("show_floating_text"):
					var pos := Vector2(320.0, 160.0)
					if is_inside_tree():
						var pls := get_tree().get_nodes_in_group(&"player")
						if not pls.is_empty() and pls[0] is Node2D:
							pos = (pls[0] as Node2D).global_position + Vector2(0.0, -34.0)
					eb.show_floating_text.emit("★ Bounty Selesai! Klaim di Papan Bounty / Kafra!", pos, Color(1.0, 0.90, 0.32))
				var am := get_node_or_null("/root/AudioManager")
				if am and am.has_method("play_sfx_by_id"):
					am.play_sfx_by_id(&"quest_complete", 0.04)
	if any_changed:
		bounties_changed.emit()


func claim_bounty_reward(bounty_id: StringName, player: Player = null) -> Dictionary:
	if not is_bounty_ready_to_claim(bounty_id):
		return {"ok": false, "reason": "not_ready"}
	var def := get_bounty_definition(bounty_id)
	var target_player: Player = player
	if not target_player and is_inside_tree():
		var pls := get_tree().get_nodes_in_group(&"player")
		if not pls.is_empty():
			target_player = pls[0] as Player

	var gold_rew: int = int(def.get("gold", 0))
	var exp_rew: int = int(def.get("exp", 0))
	var items_rew: Array = def.get("items", []) as Array
	var granted_items: Array[Dictionary] = []

	if target_player and target_player.character_stats:
		if gold_rew > 0:
			target_player.character_stats.add_gold(gold_rew)
		if exp_rew > 0:
			target_player.character_stats.add_experience(exp_rew)
	if target_player and target_player.inventory_manager:
		for entry in items_rew:
			var iid: StringName = entry["id"] as StringName
			var qty: int = int(entry["qty"])
			var res := resolve_item_resource(iid)
			if res and qty > 0:
				var added: int = target_player.inventory_manager.add_item(res, qty)
				granted_items.append({"id": iid, "qty": added})

	_active_bounties.erase(bounty_id)
	total_bounties_completed += 1
	if total_bounties_completed >= 3:
		unlock_achievement(&"bounty_veteran")
	bounties_changed.emit()

	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"quest_complete", 0.03)
	return {
		"ok": true,
		"bounty_id": bounty_id,
		"gold": gold_rew,
		"exp": exp_rew,
		"items": granted_items,
		"total_completed": total_bounties_completed,
	}


func reroll_bounty_board(player: Player = null, cost: int = BOUNTY_REROLL_COST) -> bool:
	var target_player: Player = player
	if not target_player and is_inside_tree():
		var pls := get_tree().get_nodes_in_group(&"player")
		if not pls.is_empty():
			target_player = pls[0] as Player
	if cost > 0:
		if not target_player or not target_player.character_stats:
			return false
		if not target_player.character_stats.spend_gold(cost):
			return false

	# Pick 2 contracts from each tier (E-D, C-B, A-S) cleanly!
	var by_tier: Dictionary = {"E-D": [], "C-B": [], "A-S": []}
	for b in BOUNTY_CATALOG:
		var t: String = String(b["tier"])
		if by_tier.has(t):
			(by_tier[t] as Array).append(b["id"] as StringName)
	var next_ids: Array[StringName] = []
	for t in ["E-D", "C-B", "A-S"]:
		var pool: Array = (by_tier[t] as Array).duplicate()
		pool.shuffle()
		for i in range(mini(2, pool.size())):
			next_ids.append(pool[i] as StringName)
	_board_bounty_ids = next_ids
	bounties_changed.emit()
	return true


func reset_world_flags() -> void:
	_opened_chests.clear()
	_unlocked_doors.clear()
	_defeated_bosses.clear()
	_intro_seen = false
	_bestiary_kills.clear()
	_reset_default_waypoints()
	world_time_hours = 9.0
	playtime_seconds = 0.0
	total_kills = 0
	total_parries = 0
	total_upgrades = 0
	total_fish_caught = 0
	total_ores_mined = 0
	_discovered_cards.clear()
	best_tower_floor = 0
	total_tower_clears = 0
	_active_bounties.clear()
	total_bounties_completed = 0
	_unlocked_achievements.clear()
	_victory_shown = false
	clear_bank_storage()


func export_world_state() -> Dictionary:
	var chests: Array[String] = []
	for k in _opened_chests.keys():
		if bool(_opened_chests[k]):
			chests.append(String(k))
	chests.sort()

	var doors: Array[String] = []
	for k in _unlocked_doors.keys():
		if bool(_unlocked_doors[k]):
			doors.append(String(k))
	doors.sort()

	var bosses: Array[String] = []
	for k in _defeated_bosses.keys():
		if bool(_defeated_bosses[k]):
			bosses.append(String(k))
	bosses.sort()

	var wps: Array[String] = []
	for wid in get_discovered_waypoints():
		wps.append(String(wid))

	var achs: Array[String] = []
	for k in _unlocked_achievements.keys():
		if bool(_unlocked_achievements[k]):
			achs.append(String(k))
	achs.sort()

	_ensure_bank_slots_initialized()
	var bank_saved: Array[Dictionary] = []
	for i in range(_bank_storage_slots.size()):
		var b: Dictionary = _bank_storage_slots[i]
		if not b.is_empty():
			var iid: StringName = b.get("item_id", &"") as StringName
			var qty: int = int(b.get("quantity", 0))
			if iid != &"" and qty > 0:
				bank_saved.append({
					"slot_index": i,
					"item_id": String(iid),
					"quantity": qty,
				})

	var disc_cards: Array[String] = []
	for ck in _discovered_cards.keys():
		if bool(_discovered_cards[ck]):
			disc_cards.append(String(ck))
	disc_cards.sort()

	var active_bounties_saved: Dictionary = {}
	for bid_k in _active_bounties.keys():
		active_bounties_saved[String(bid_k)] = int(_active_bounties[bid_k])

	return {
		"opened_chests": chests,
		"unlocked_doors": doors,
		"defeated_bosses": bosses,
		"intro_seen": _intro_seen,
		"bestiary_kills": _bestiary_kills.duplicate(),
		"appearance": _character_appearance.duplicate(),
		"discovered_waypoints": wps,
		"world_time_hours": snappedf(world_time_hours, 0.01),
		"achievements": achs,
		"stats_counters": {
			"playtime_seconds": snappedf(playtime_seconds, 0.1),
			"total_kills": total_kills,
			"total_parries": total_parries,
			"total_upgrades": total_upgrades,
			"total_fish_caught": total_fish_caught,
			"total_ores_mined": total_ores_mined,
		},
		"discovered_cards": disc_cards,
		"best_tower_floor": best_tower_floor,
		"total_tower_clears": total_tower_clears,
		"active_bounties": active_bounties_saved,
		"total_bounties_completed": total_bounties_completed,
		"victory_shown": _victory_shown,
		"bank_storage": bank_saved,
	}


func import_world_state(world_state: Dictionary) -> void:
	reset_world_flags()
	var chests: Variant = world_state.get("opened_chests", [])
	if chests is Array:
		for cid in chests:
			mark_chest_opened(StringName(str(cid)), true)

	var doors: Variant = world_state.get("unlocked_doors", [])
	if doors is Array:
		for did in doors:
			mark_door_unlocked(StringName(str(did)))

	var bosses: Variant = world_state.get("defeated_bosses", [])
	if bosses is Array:
		for bid in bosses:
			mark_boss_defeated(StringName(str(bid)), true)

	# Older saves without intro_seen default to true so resumed saves never replay intro
	_intro_seen = bool(world_state.get("intro_seen", true))

	var bk: Variant = world_state.get("bestiary_kills", {})
	var bestiary_sum: int = 0
	if bk is Dictionary:
		for ek in (bk as Dictionary).keys():
			var cnt: int = int((bk as Dictionary)[ek])
			if cnt > 0:
				_bestiary_kills[str(ek)] = cnt
				bestiary_sum += cnt

	var app: Variant = world_state.get("appearance", null)
	if app is Dictionary and not (app as Dictionary).is_empty():
		set_character_appearance(app as Dictionary, false)
	else:
		_character_appearance = DEFAULT_APPEARANCE.duplicate()

	_reset_default_waypoints()
	var wps_raw: Variant = world_state.get("discovered_waypoints", [])
	if wps_raw is Array:
		for wid in wps_raw:
			var sn := StringName(str(wid))
			if not get_waypoint_info(sn).is_empty():
				_discovered_waypoints[sn] = true

	world_time_hours = fposmod(float(world_state.get("world_time_hours", 9.0)), 24.0)

	var achs_raw: Variant = world_state.get("achievements", [])
	if achs_raw is Array:
		for aid in achs_raw:
			unlock_achievement(StringName(str(aid)), true)

	var sc: Variant = world_state.get("stats_counters", null)
	if sc is Dictionary:
		var scd := sc as Dictionary
		playtime_seconds = maxf(0.0, float(scd.get("playtime_seconds", 0.0)))
		total_kills = maxi(bestiary_sum, int(scd.get("total_kills", bestiary_sum)))
		total_parries = maxi(0, int(scd.get("total_parries", 0)))
		total_upgrades = maxi(0, int(scd.get("total_upgrades", 0)))
		total_fish_caught = maxi(0, int(scd.get("total_fish_caught", 0)))
		total_ores_mined = maxi(0, int(scd.get("total_ores_mined", 0)))
	else:
		total_kills = bestiary_sum

	_victory_shown = bool(world_state.get("victory_shown", false))
	best_tower_floor = clampi(int(world_state.get("best_tower_floor", 0)), 0, 10)
	total_tower_clears = maxi(0, int(world_state.get("total_tower_clears", 0)))
	_active_bounties.clear()
	total_bounties_completed = maxi(0, int(world_state.get("total_bounties_completed", 0)))
	var ab_raw: Variant = world_state.get("active_bounties", null)
	if ab_raw is Dictionary:
		for bk_s in (ab_raw as Dictionary).keys():
			var bsn := StringName(str(bk_s))
			var bdef := get_bounty_definition(bsn)
			if not bdef.is_empty() and _active_bounties.size() < MAX_ACTIVE_BOUNTIES:
				_active_bounties[bsn] = clampi(int((ab_raw as Dictionary)[bk_s]), 0, int(bdef.get("target_count", 1)))
	bounties_changed.emit()
	var dc_raw: Variant = world_state.get("discovered_cards", [])
	if dc_raw is Array:
		for dcid in dc_raw:
			var sn_c := StringName(str(dcid))
			if sn_c != &"":
				_discovered_cards[sn_c] = true

	clear_bank_storage()
	var bank_raw: Variant = world_state.get("bank_storage", [])
	if bank_raw is Array:
		for entry in bank_raw:
			if not (entry is Dictionary):
				continue
			var bidx: int = int(entry.get("slot_index", -1))
			var biid := StringName(str(entry.get("item_id", "")))
			var bqty: int = int(entry.get("quantity", 0))
			if bidx >= 0 and bidx < BANK_STORAGE_CAPACITY and biid != &"" and bqty > 0:
				var resolved := resolve_item_resource(biid)
				if resolved and can_store_item_in_bank(resolved):
					var clamped_q: int = clampi(bqty, 1, resolved.max_stack if resolved.is_stackable else 1)
					_bank_storage_slots[bidx] = {"item_id": biid, "quantity": clamped_q}
	bank_storage_changed.emit()


# --- Save Data Collection & Application ---

func collect_save_data(world: WorldBase = null) -> Dictionary:
	var target_world: WorldBase = world
	if not target_world and is_inside_tree():
		target_world = get_tree().current_scene as WorldBase

	var player: Player = target_world.player if target_world else null
	if not player and is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			player = players[0] as Player

	var scene_path: String = DEFAULT_START_SCENE
	if target_world and not target_world.scene_file_path.is_empty():
		scene_path = target_world.scene_file_path

	var player_dict: Dictionary = {
		"position": [114.0, 276.0],
		"facing": [0.0, 1.0],
		"current_health": 100,
		"current_stamina": 100.0
	}
	var stats_dict: Dictionary = {}
	var inv_dict: Dictionary = {}
	var equip_dict: Dictionary = {}
	var quest_dict: Dictionary = {}
	var class_skills_dict: Dictionary = {}
	var pet_dict: Dictionary = {}
	var merc_dict: Dictionary = {}

	if player:
		player_dict["position"] = [player.global_position.x, player.global_position.y]
		player_dict["facing"] = [player.last_movement_direction.x, player.last_movement_direction.y]
		if player.health_component:
			player_dict["current_health"] = player.health_component.current_health
		elif player.character_stats:
			player_dict["current_health"] = player.character_stats.current_health
		if "current_stamina" in player:
			player_dict["current_stamina"] = float(player.current_stamina)

		if player.character_stats:
			stats_dict = player.character_stats.export_save_data()
		if player.inventory_manager:
			inv_dict = player.inventory_manager.export_save_data()
		if player.equipment_manager:
			equip_dict = player.equipment_manager.export_save_data()
		if player.class_skill_manager:
			class_skills_dict = player.class_skill_manager.export_save_data()
		if player.pet_manager:
			pet_dict = player.pet_manager.export_save_data()
		if player.mercenary_manager:
			merc_dict = player.mercenary_manager.export_save_data()
		if player.quest_manager:
			quest_dict = player.quest_manager.export_save_data()
		else:
			var qm := QuestManager.get_instance()
			if qm:
				quest_dict = qm.export_save_data()

	var audio_dict: Dictionary = {}
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("get_audio_settings"):
		audio_dict = audio_mgr.get_audio_settings()

	return {
		"version": SAVE_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"scene_path": scene_path,
		"player": player_dict,
		"stats": stats_dict,
		"inventory": inv_dict,
		"equipment": equip_dict,
		"quests": quest_dict,
		"class_skills": class_skills_dict,
		"pet_data": pet_dict,
		"mercenary_data": merc_dict,
		"world_state": export_world_state(),
		"audio": audio_dict
	}


func apply_save_data(data: Dictionary, world: WorldBase, restore_position: bool = true) -> bool:
	if not validate_save_payload(data):
		return false
	if not world or not world.player:
		return false

	var player: Player = world.player

	# 1. Restore persistent world flags first
	var ws: Variant = data.get("world_state", {})
	if ws is Dictionary:
		import_world_state(ws)

	# 2. Restore CharacterStats (level, EXP, allocated points)
	var stats_data: Variant = data.get("stats", {})
	if player.character_stats and stats_data is Dictionary and not stats_data.is_empty():
		player.character_stats.import_save_data(stats_data)

	# 2b. Restore Class, Skill Books & Customizable Skill Tree (100% backwards-compatible with older saves!)
	var cs_data: Variant = data.get("class_skills", {})
	if player.class_skill_manager:
		player.class_skill_manager.import_save_data(cs_data as Dictionary if cs_data is Dictionary else {})

	# 2c. Restore Classic RO Pet Companion data (100% backwards-compatible!)
	var p_pet_data: Variant = data.get("pet_data", {})
	if player.pet_manager:
		player.pet_manager.import_save_data(p_pet_data as Dictionary if p_pet_data is Dictionary else {})

	# 2d. Restore AI Mercenary Party data & sync permanent Codex bonuses!
	var p_merc_data: Variant = data.get("mercenary_data", {})
	if player.mercenary_manager:
		player.mercenary_manager.import_save_data(p_merc_data as Dictionary if p_merc_data is Dictionary else {})
	if player.character_stats:
		player.character_stats.set_codex_bonuses(get_codex_passive_bonuses(), true)

	# 3. Restore Equipment (recalculates equipment bonuses & modular visuals)
	var equip_data: Variant = data.get("equipment", {})
	if player.equipment_manager and equip_data is Dictionary:
		player.equipment_manager.import_save_data(equip_data, Callable(self, "resolve_item_resource"))
	apply_appearance_to_player(player)

	# 4. Restore Inventory slots
	var inv_data: Variant = data.get("inventory", {})
	if player.inventory_manager and inv_data is Dictionary and not inv_data.is_empty():
		player.inventory_manager.import_save_data(inv_data, Callable(self, "resolve_item_resource"))

	# 5. Restore Quest states
	var quest_data: Variant = data.get("quests", {})
	var qm: QuestManager = player.quest_manager if player.quest_manager else QuestManager.get_instance()
	if qm and quest_data is Dictionary and not quest_data.is_empty():
		qm.import_save_data(quest_data)

	# 6. Restore Player HP, Stamina, Facing, and Position (after stats/equipment recalculate max_health!)
	var p_data: Variant = data.get("player", {})
	if p_data is Dictionary:
		if restore_position:
			var pos_arr: Variant = p_data.get("position", null)
			if pos_arr is Array and pos_arr.size() >= 2:
				player.global_position = Vector2(float(pos_arr[0]), float(pos_arr[1]))

		var face_arr: Variant = p_data.get("facing", null)
		if face_arr is Array and face_arr.size() >= 2:
			var face_vec := Vector2(float(face_arr[0]), float(face_arr[1]))
			if face_vec.length_squared() > 0.001:
				player.last_movement_direction = face_vec.normalized()

		if player.character_stats:
			player.character_stats.sync_with_player(player)

		var saved_hp: int = int(p_data.get("current_health", player.health_component.max_health if player.health_component else 100))
		if player.health_component:
			var clamped_hp: int = clampi(saved_hp, 1, player.health_component.max_health)
			player.health_component.current_health = clamped_hp
			player.health_component.health_changed.emit(clamped_hp, player.health_component.max_health)
			if player.character_stats:
				player.character_stats.set_health_from_component(clamped_hp, player.health_component.max_health)

		if "current_stamina" in player and "max_stamina" in player:
			var saved_sta: float = clampf(float(p_data.get("current_stamina", player.max_stamina)), 0.0, float(player.max_stamina))
			player.current_stamina = saved_sta
			var eb := get_node_or_null("/root/EventBus")
			if eb and eb.has_signal("player_stamina_changed"):
				eb.player_stamina_changed.emit(player.current_stamina, float(player.max_stamina))

		player.is_dead = false
		player.is_input_locked = false

	# 7. Restore Audio settings if present
	var audio_data: Variant = data.get("audio", {})
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("apply_audio_settings") and audio_data is Dictionary and not audio_data.is_empty():
		audio_mgr.apply_audio_settings(audio_data)

	# 8. Sync world interactable visual states (chests, dungeon doors)
	_sync_world_nodes_from_flags(world)
	return true


func _sync_world_nodes_from_flags(world: Node) -> void:
	if not world:
		return
	for child in world.get_children():
		if child is TreasureChest:
			var chest := child as TreasureChest
			if is_chest_opened(chest.chest_id) and not chest.is_opened:
				chest.is_opened = true
				if chest.interactable:
					chest.interactable.is_interactable = false
				chest._update_visuals()
		elif child is DungeonDoor:
			var d_door := child as DungeonDoor
			if is_door_unlocked(d_door.get_persistence_id()) and d_door.is_locked:
				d_door.is_locked = false
				d_door._update_prompt_text()
		if child.get_child_count() > 0:
			_sync_world_nodes_from_flags(child)


# --- Envelope, Checksum & Schema Validation ---

func _compute_payload_checksum(payload: Dictionary) -> String:
	# Normalize via JSON roundtrip so int/float representation is canonical across save and parse
	var normalized: Variant = JSON.parse_string(JSON.stringify(payload, "", true))
	var canonical_json: String = JSON.stringify(normalized, "", true)
	return canonical_json.sha256_text()


func wrap_with_checksum(payload: Dictionary) -> Dictionary:
	return {
		"payload": payload,
		"checksum": _compute_payload_checksum(payload)
	}


func unwrap_and_verify_envelope(envelope: Variant) -> Dictionary:
	if not (envelope is Dictionary):
		return {}
	var env_dict := envelope as Dictionary
	if not env_dict.has("payload") or not env_dict.has("checksum"):
		return {}
	var payload: Variant = env_dict["payload"]
	var stored_checksum: String = str(env_dict["checksum"])
	if not (payload is Dictionary) or stored_checksum.is_empty():
		return {}

	var computed: String = _compute_payload_checksum(payload as Dictionary)
	if computed != stored_checksum:
		return {}

	if not validate_save_payload(payload as Dictionary):
		return {}

	return payload as Dictionary


func validate_save_payload(payload: Dictionary) -> bool:
	if payload.is_empty():
		return false
	var ver: int = int(payload.get("version", -1))
	if ver <= 0 or ver > SAVE_VERSION:
		return false
	var scene_path: String = str(payload.get("scene_path", ""))
	if scene_path.is_empty():
		return false
	if not (payload.get("player", null) is Dictionary):
		return false
	return true


# --- File Persistence (user://savegame.json) ---

func save_game(world: WorldBase = null, save_path: String = DEFAULT_SAVE_PATH) -> bool:
	var payload: Dictionary = collect_save_data(world)
	var envelope: Dictionary = wrap_with_checksum(payload)
	var json_str: String = JSON.stringify(envelope, "  ", true)

	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if not file:
		var err_msg := "Failed to open save path '%s' for writing." % save_path
		push_error("[DataManager] %s" % err_msg)
		save_failed.emit(err_msg)
		return false

	file.store_string(json_str)
	file.flush()
	file.close()

	save_completed.emit(save_path)
	return true


func has_save_file(save_path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(save_path)


func get_save_summary(save_path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {"exists": false}
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		return {"exists": false}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {"exists": false}
	var raw_dict: Dictionary = parsed as Dictionary
	var data: Dictionary = raw_dict["payload"] as Dictionary if (raw_dict.has("payload") and raw_dict["payload"] is Dictionary) else raw_dict
	var stats_dict: Dictionary = data.get("stats", {}) if data.get("stats") is Dictionary else {}
	var scene_path: String = str(data.get("scene_path", ""))
	var zone_map: Dictionary = {
		"campus_tuguran": "Kampus Tuguran",
		"main": "Kampus Tuguran",
		"gku_interior": "GKU Suparsono",
		"rektorat_guild_interior": "Rektorat — Ruang Guild",
		"perpus_interior": "Perpustakaan UNTIDAR",
		"training_arena": "Arena Training",
		"combat_arena": "Arena Tempur",
		"dungeon_frontier": "Zona Gerbang Dungeon",
		"untidar_wilds": "Lembah Tidar (Open World)",
		"dungeon_floor_1": "Dungeon Lantai 1",
		"dungeon_floor_2": "Dungeon Lantai 2",
		"dungeon_room": "Ruang Boss Gorgon",
		"outdoor_test": "Kampus Outdoor",
		"building_test": "Gedung GKB",
	}
	var base: String = scene_path.get_file().get_basename().to_lower()
	var zone_name: String = str(zone_map.get(base, "Kampus Tuguran"))
	return {
		"exists": true,
		"level": int(stats_dict.get("level", 1)),
		"guild_rank": str(stats_dict.get("guild_rank", "E")),
		"gold": int(stats_dict.get("gold", 0)),
		"zone_name": zone_name,
		"scene_path": scene_path,
	}


func delete_save_file(save_path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(save_path):
		return true
	var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	return err == OK


func read_save_file(save_path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(save_path):
		load_failed.emit("save_file_not_found")
		return {}

	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		load_failed.emit("save_file_unreadable")
		return {}

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed == null:
		load_failed.emit("invalid_json")
		return {}

	var verified_payload: Dictionary = unwrap_and_verify_envelope(parsed)
	if verified_payload.is_empty():
		load_failed.emit("checksum_or_schema_mismatch")
		return {}

	return verified_payload


func load_game_into_world(world: WorldBase, save_path: String = DEFAULT_SAVE_PATH) -> bool:
	var payload: Dictionary = read_save_file(save_path)
	if payload.is_empty():
		return false
	var applied: bool = apply_save_data(payload, world, true)
	if applied:
		load_completed.emit(save_path)
	else:
		load_failed.emit("apply_failed")
	return applied


func load_and_transition(save_path: String = DEFAULT_SAVE_PATH, with_fade: bool = true, duration: float = 0.25) -> bool:
	var payload: Dictionary = read_save_file(save_path)
	if payload.is_empty():
		return false

	var target_scene: String = str(payload.get("scene_path", DEFAULT_START_SCENE))
	var scene_mgr := get_node_or_null("/root/SceneManager")
	if not scene_mgr or not scene_mgr.has_method("validate_scene_path"):
		load_failed.emit("scene_manager_unavailable")
		return false

	if scene_mgr.validate_scene_path(target_scene) == null:
		target_scene = DEFAULT_START_SCENE
		if scene_mgr.validate_scene_path(target_scene) == null:
			load_failed.emit("invalid_target_scene")
			return false

	_pending_load_data = payload
	_pending_session_data.clear()

	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("change_state"):
		gm.change_state(2) # GameState.PLAYING

	var on_failed := func(reason: String) -> void:
		_pending_load_data.clear()
		load_failed.emit(reason)

	var ok: bool = scene_mgr.change_scene_to_file(target_scene, with_fade, duration, Callable(), on_failed)
	if ok:
		load_completed.emit(save_path)
	else:
		_pending_load_data.clear()
	return ok


# --- Web Browser Base64 Backup / Restore ---

func export_save_base64(world: WorldBase = null) -> String:
	var payload: Dictionary = collect_save_data(world)
	var envelope: Dictionary = wrap_with_checksum(payload)
	var json_bytes: PackedByteArray = JSON.stringify(envelope, "", true).to_utf8_buffer()
	return Marshalls.raw_to_base64(json_bytes)


func decode_save_base64(base64_text: String) -> Dictionary:
	var trimmed: String = base64_text.strip_edges()
	if trimmed.is_empty():
		return {}

	var raw_bytes: PackedByteArray = Marshalls.base64_to_raw(trimmed)
	if raw_bytes.is_empty():
		return {}

	var json_str: String = raw_bytes.get_string_from_utf8()
	if json_str.is_empty():
		return {}

	var parsed: Variant = JSON.parse_string(json_str)
	if parsed == null:
		return {}

	return unwrap_and_verify_envelope(parsed)


func import_save_base64(base64_text: String, world: WorldBase = null, persist_to_file: bool = true, save_path: String = DEFAULT_SAVE_PATH) -> bool:
	var verified_payload: Dictionary = decode_save_base64(base64_text)
	if verified_payload.is_empty():
		load_failed.emit("invalid_base64_backup")
		return false

	if persist_to_file:
		var envelope: Dictionary = wrap_with_checksum(verified_payload)
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(envelope, "  ", true))
			file.flush()
			file.close()

	if world:
		var applied: bool = apply_save_data(verified_payload, world, true)
		if applied:
			load_completed.emit("base64_import")
		return applied

	load_completed.emit("base64_import")
	return true


# --- Cross-Scene Runtime Session Persistence ---

func capture_session_state(world: WorldBase) -> void:
	if not world or not world.player:
		return
	_pending_session_data = collect_save_data(world)


func has_pending_load() -> bool:
	return not _pending_load_data.is_empty()


func has_pending_session() -> bool:
	return not _pending_session_data.is_empty()


func consume_pending_state_for_world(world: WorldBase) -> bool:
	if not world or not world.player:
		return false

	if not _pending_load_data.is_empty():
		var load_copy: Dictionary = _pending_load_data.duplicate(true)
		_pending_load_data.clear()
		_pending_session_data.clear()
		return apply_save_data(load_copy, world, true)

	if not _pending_session_data.is_empty():
		var session_copy: Dictionary = _pending_session_data.duplicate(true)
		_pending_session_data.clear()
		# Cross-scene door transition: keep target SpawnPoint position!
		return apply_save_data(session_copy, world, false)

	# Even without a pending load/session, apply world flags (opened chests/doors)
	_sync_world_nodes_from_flags(world)
	return false


func clear_pending_states() -> void:
	_pending_load_data.clear()
	_pending_session_data.clear()


func start_new_game_session() -> void:
	clear_pending_states()
	reset_world_flags()


# --- Settings Persistence (user://settings.json) ---

func save_settings(settings_path: String = SETTINGS_SAVE_PATH) -> bool:
	var audio_mgr := get_node_or_null("/root/AudioManager")
	var data: Dictionary = {
		"master": 1.0,
		"bgm": 1.0,
		"sfx": 1.0
	}
	if audio_mgr and audio_mgr.has_method("get_audio_settings"):
		data = audio_mgr.get_audio_settings()
	data["time_mode"] = String(time_mode)
	data["weather_mode"] = String(weather_mode)
	data["aura_enabled"] = aura_enabled
	data["world_render_mode"] = String(world_render_mode)

	var file := FileAccess.open(settings_path, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data, "  ", true))
	file.flush()
	file.close()
	settings_changed.emit(data)
	return true


func load_settings(settings_path: String = SETTINGS_SAVE_PATH) -> Dictionary:
	var defaults: Dictionary = {"master": 1.0, "bgm": 1.0, "sfx": 1.0}
	if not FileAccess.file_exists(settings_path):
		return defaults

	var file := FileAccess.open(settings_path, FileAccess.READ)
	if not file:
		return defaults
	var raw: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return defaults

	var result: Dictionary = {
		"master": clampf(float(parsed.get("master", 1.0)), 0.0, 1.0),
		"bgm": clampf(float(parsed.get("bgm", 1.0)), 0.0, 1.0),
		"sfx": clampf(float(parsed.get("sfx", 1.0)), 0.0, 1.0),
		"time_mode": str(parsed.get("time_mode", "auto")),
		"weather_mode": str(parsed.get("weather_mode", "auto")),
		"aura_enabled": bool(parsed.get("aura_enabled", true)),
		"world_render_mode": str(parsed.get("world_render_mode", "25d")),
	}
	var saved_tm := StringName(str(result["time_mode"]))
	if TIME_MODES.has(saved_tm):
		time_mode = saved_tm
	else:
		time_mode = &"auto"
	var saved_wm := StringName(str(result["weather_mode"]))
	set_weather_mode(saved_wm if WEATHER_MODES.has(saved_wm) else &"auto")
	aura_enabled = bool(result["aura_enabled"])
	aura_setting_changed.emit(aura_enabled)
	var saved_rm := StringName(str(result["world_render_mode"]))
	world_render_mode = &"2d" if saved_rm == &"2d" else &"25d"
	world_render_mode_changed.emit(world_render_mode)
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("apply_audio_settings"):
		audio_mgr.apply_audio_settings(result)
	return result
