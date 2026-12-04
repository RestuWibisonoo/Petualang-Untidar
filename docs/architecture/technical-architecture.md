# Technical Architecture: Petualang Untidar

- **Dokumen:** Arsitektur Teknis Sistem Game
- **Target Versi Engine:** Godot Engine 4.7.2
- **Bahasa Pemrograman:** GDScript (Strict Typing 2.0)
- **Target Platform:** Web (HTML5/Wasm) & Android (APK/AAB)
- **Genre:** 2D Top-Down Action Adventure RPG
- **Status:** APPROVED BLUEPRINT (Menunggu implementasi Phase 1)

---

## 1. Overall Game Architecture

Proyek *Petualang Untidar* menerapkan pola gabungan **Composition over Inheritance (Entity-Component Lite)**, **Resource-Driven Architecture**, dan **Event-Driven Communication**.

```
┌────────────────────────────────────────────────────────────────────────┐
│                        PRESENTATION / UI LAYER                         │
│  HUD | Dynamic Virtual Joystick | Inventory UI | Dialogue | Floating FX │
└───────────────────────────────────▲────────────────────────────────────┘
                                    │ Sinyal Global / Direct Binding
┌───────────────────────────────────┴────────────────────────────────────┐
│                        GAMEPLAY ENTITIES LAYER                         │
│  PlayerEntity | EnemyEntity | NPCEntity | Interactables | Projectiles  │
│  ├─ StateMachine (FSM: Idle, Move, Attack, Roll, Hurt, Dead)          │
│  ├─ Core Components (Health, Velocity, Hitbox, Hurtbox, Interaction)   │
│  └─ Modular Visual Controller (8-Dir Synchronized Layer Rig)          │
└───────────────────────────────────▲────────────────────────────────────┘
                                    │ Membaca & Mengolah
┌───────────────────────────────────┴────────────────────────────────────┐
│                        RESOURCE / DATA LAYER                           │
│  CharacterStats.tres | ItemData.tres | EquipmentData.tres | Quests    │
└───────────────────────────────────▲────────────────────────────────────┘
                                    │ Dikelola & Disimpan oleh
┌───────────────────────────────────┴────────────────────────────────────┐
│                        AUTOLOAD / CORE MANAGERS                        │
│  EventBus | GameManager | DataManager | SceneManager | AudioManager    │
└────────────────────────────────────────────────────────────────────────┘
```

### Prinsip Utama:
1. **Node Composition:** Entity dasar (`Player`, `Enemy`) menggunakan `CharacterBody2D` tipis. Seluruh logika (darah, pergerakan, deteksi tabrakan serang) dipecah menjadi komponen Node mandiri.
2. **Ketergantungan Longgar (*Loose Coupling*):** Sinyal berjalan ke atas (*signals up*), pemanggilan fungsi langsung hanya ke bawah (*calls down*). Komunikasi lintas sistem tak bertetangga dijembatani oleh `EventBus`.
3. **Data-Driven Execution:** Semua statistik karakter, tabel loot, katalog item, dan quest disimpan sebagai Godot Custom Resource (`.tres`), bukan ditulis *hardcoded* di dalam script node.

---

## 2. Core Systems

### 2.1 Finite State Machine (FSM)
Setiap entitas yang memiliki perilaku dinamis dikendalikan oleh hierarki FSM sederhana berbasis node:

* **`State.gd` (`extends Node`):**
  * `enter(msg: Dictionary = {}) -> void`
  * `exit() -> void`
  * `physics_update(delta: float) -> void`
  * `handle_input(event: InputEvent) -> void`
* **`StateMachine.gd` (`extends Node`):**
  * Menyimpan referensi state aktif saat ini (`current_state: State`).
  * Menyediakan method `transition_to(target_state_name: StringName, msg: Dictionary = {})`.
  * Memastikan hanya satu status yang aktif mengeksekusi logika fisika per frame.

### 2.2 Reusable Core Components
Setiap komponen memiliki tanggung jawab tunggal (*Single Responsibility Principle*):

| Komponen | Tipe Node Induk | Fungsi Utama |
| :--- | :--- | :--- |
| **`HealthComponent`** | `Node` | Menyimpan HP saat ini, batas HP maksimal, sinyal pengurangan/penambahan darah, dan emisi sinyal kematian (`died`). |
| **`VelocityComponent`** | `Node` | Mengatur kalkulasi akselerasi, gesekan (*friction*), deselerasi, dan kecepatan maksimum untuk pergerakan 8 arah. |
| **`HitboxComponent`** | `Area2D` | Mengirim damage, knockback vector, tracking single-hit per target, dan verifikasi faksi lawan. |
| **`HurtboxComponent`** | `Area2D` | Menerima damage dari Hitbox lawan, menghitung pengurangan defense, memicu I-Frames, memancarkan efek hit flash & teks damage, dan memicu knockback fisik. |
| **`InteractionComponent`** | `Area2D` | Mendeteksi objek di dunia (NPC, pintu, peti, item drop) yang dapat diinteraksi dengan tombol aksi. |

### 2.3 Combat Architecture & 8-Layer Collision Matrix
Sistem pertempuran Petualang Untidar dibangun di atas matriks fisika diskrit 8-layer dan filtering faksi independen (`Faction { PLAYER = 0, ENEMY = 1, NEUTRAL = 2 }`):

| Layer | Nama Layer | Nilai Bitmask | Deteksi / Mask Target | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| **Layer 1** | World | `1` | `0` | Dinding solid, rintangan peta, batas arena. |
| **Layer 2** | Player Body | `2` | `17` (`1` + `16`) | Tubuh fisik pemain (terhalang dinding dan musuh). |
| **Layer 3** | Player Hurtbox | `4` | `64` | Area terima serang pemain (hanya mendeteksi Enemy Hitbox). |
| **Layer 4** | Player Hitbox | `8` | `32` | Area serang senjata pemain (hanya mendeteksi Enemy Hurtbox). |
| **Layer 5** | Enemy Body | `16` | `19` (`1` + `2` + `16`) | Tubuh fisik musuh (terhalang dinding, pemain, dan sesama musuh). |
| **Layer 6** | Enemy Hurtbox | `32` | `8` | Area terima serang musuh (hanya mendeteksi Player Hitbox). |
| **Layer 7** | Enemy Hitbox | `64` | `4` | Area serang musuh (hanya mendeteksi Player Hurtbox). |
| **Layer 8** | Interactables | `128` | `0` | Objek dunia interaktif (pintu, papan, peti). |

* **Kalkulasi Damage:** `final_damage = max(0, raw_damage - defense)`. Serangan dengan damage $\le 0$ diabaikan sepenuhnya.
* **Knockback Integratif:** Impuls dihitung dari vektor `(target_pos - attacker_pos).normalized() * knockback_force`, disalurkan ke `VelocityComponent.apply_knockback()`, dan dieksekusi via `CharacterBody2D.move_and_slide()` untuk menjamin 0% risiko tembus tembok.
* **I-Frames Tunggal:** `HurtboxComponent` menjadi otoritas tunggal kekebalan target setelah terkena serangan (`invulnerability_duration = 0.2s`).
* **Combo Serang 2-Tahap:** `PlayerAttackState` membagi siklus serang menjadi *Startup* (0.08s), *Active Window* (0.12s, hitbox aktif), dan *Recovery* (0.10s), dengan input buffering pada stage 1 untuk combo stage 2 (Damage 15 -> 25, Knockback 120 -> 200).

---

## 3. Scene Architecture

### 3.1 Hierarki Node Pemain (`player.tscn`)
Pemisahan visual modular, fisika, dan deteksi area:

```text
Player (CharacterBody2D) [Script: player.gd]
├── CollisionShape2D (Kapsul horizontal kecil di area kaki)
├── ModularVisuals (Node2D) [Script: modular_visuals.gd]
│   ├── Shadow (Sprite2D)
│   ├── WeaponBack (Sprite2D)
│   ├── Body (Sprite2D)
│   ├── Pants (Sprite2D)
│   ├── Clothes (Sprite2D)
│   ├── Armor (Sprite2D)
│   ├── Head (Sprite2D)
│   ├── Hair (Sprite2D)
│   ├── Accessory (Sprite2D)
│   ├── WeaponFront (Sprite2D)
│   └── AnimationPlayer (Pengendali sinkronisasi seluruh frame layer)
├── StateMachine (Node) [Script: state_machine.gd]
│   ├── Idle (Node) [Script: player_idle_state.gd]
│   ├── Move (Node) [Script: player_move_state.gd]
│   ├── Attack (Node) [Script: player_attack_state.gd]
│   ├── Roll (Node) [Script: player_roll_state.gd]
│   └── Hurt (Node) [Script: player_hurt_state.gd]
├── HealthComponent (Node) [Script: health_component.gd]
├── VelocityComponent (Node) [Script: velocity_component.gd]
├── HitboxComponent (Area2D - Collision: Layer 4: 8, Mask: Layer 6: 32) [Script: hitbox_component.gd]
│   └── CollisionShape2D
├── HurtboxComponent (Area2D - Collision: Layer 3: 4, Mask: Layer 7: 64) [Script: hurtbox_component.gd]
│   └── CollisionShape2D
├── InteractionComponent (Area2D - Collision: Layer 0, Mask: Layer 8: 128) [Script: interaction_component.gd]
│   └── CollisionShape2D
├── CharacterStats (Node) [Script: character_stats.gd]
├── InventoryManager (Node) [Script: inventory_manager.gd]
├── EquipmentManager (Node) [Script: equipment_manager.gd]
└── Camera2D (Position Smoothing, Pixel Snap, Viewport Limits)
```

### 3.2 Struktur Dunia Game (`WorldBase` / `world.tscn`)
Godot 4.3+ dan 4.7 menstandarisasi `TileMapLayer` dan pemisahan lapisan Y-Sort presisi:

```text
WorldBase (Node2D) [Script: world_base.gd]
├── GroundLayer (TileMapLayer - Rumput, jalan, lantai tanpa collision)
├── WallDecorationLayer (TileMapLayer - Dinding bawah, karpet, dekorasi tanah)
├── YSortEntities (Node2D - y_sort_enabled = true)
│   ├── SolidObjectsLayer (TileMapLayer - y_sort_enabled = true, collision layer 1)
│   ├── Player (Instanced Scene - CharacterBody2D)
│   └── Interactables (Node2D - y_sort_enabled = true)
│       ├── TreasureChest (StaticBody2D - peti interaktif, frame 0/1)
│       ├── InformationBoard (StaticBody2D - papan signpost lore kampus)
│       ├── CampusDoor / ExitDoor (Node2D - doorway transisi antar area)
│       └── Trees (StaticBody2D - pohon kampus dengan y-sort origin di alas batang)
├── OverheadLayer (TileMapLayer - z_index = 5, kanopi pohon/atap di atas entitas)
├── WorldBoundaries (StaticBody2D - Layer 1 StaticBody pembatas tepi map)
├── SpawnPoints (Node2D - Koleksi Marker2D untuk posisi masuk/keluar)
│   ├── default (Marker2D)
│   └── from_building / from_outdoor (Marker2D)
├── LootSpawner (Node - Manajemen drop loot saat enemy defeated) [Script: loot_spawner.gd]
├── TouchControls (CanvasLayer layer 10 - VirtualJoystick & Action/Interact/Inventory Buttons)
└── HUD (CanvasLayer layer 5 - State, Speed, Facing, Pause, PromptLabel, InventoryUI)
```

### 3.3 Struktur Entitas Musuh (`base_enemy.tscn`)
Entitas musuh turunan `CharacterBody2D` dengan State Machine AI, komponen modular, dan visual y-sort:

```text
BaseEnemy (CharacterBody2D) [Script: base_enemy.gd] - Layer: 5 (16), Mask: 19 (1|2|16)
├── CollisionShape2D (Lingkaran fisik kaki r = 7)
├── Sprite2D (Sprite pixel art musuh, misal: dummy_slime.png)
├── HealthComponent (Node - HP musuh) [Script: health_component.gd]
├── VelocityComponent (Node - Max speed 50, knockback friction 800) [Script: velocity_component.gd]
├── HurtboxComponent (Area2D - Layer 6: 32, Mask 4: 8, Faction: ENEMY) [Script: hurtbox_component.gd]
│   └── CollisionShape2D
├── HitboxComponent (Area2D - Layer 7: 64, Mask 3: 4, Faction: ENEMY) [Script: hitbox_component.gd]
│   └── CollisionShape2D
└── StateMachine (Node) [Script: state_machine.gd]
    ├── Idle (Node - Deteksi aggro_radius) [Script: enemy_idle_state.gd]
    ├── Chase (Node - Pengejaran target & deaggro) [Script: enemy_chase_state.gd]
    ├── Attack (Node - Siklus serang & cooldown) [Script: enemy_attack_state.gd]
    └── Hurt (Node - Durasi stagger & knockback) [Script: enemy_hurt_state.gd]
```

---

## 4. Autoload / Singleton Design

Hanya terdapat **5 Autoload inti** yang diizinkan untuk mencegah ketergantungan yang rumit (*spaghetti state*):

```
┌─────────────────────────────────────────────────────────────┐
│                           AUTOLOAD                          │
├─────────────────┬───────────────────────────────────────────┤
│ EventBus        │ Pusat sinyal global antar modul UI & game │
│ GameManager     │ State siklus permainan (Play, Pause, Menu)│
│ DataManager     │ Save / Load / Profil Pemain ke Storage    │
│ SceneManager    │ Transisi scene dan loading asynchronous   │
│ AudioManager    │ Manajemen BGM, SFX, dan Web Audio Unlock  │
└─────────────────┴───────────────────────────────────────────┘
```

### Rincian Sinyal & Tanggung Jawab:

1. **`EventBus.gd`**
   * `player_health_changed(current: int, max_val: int)`
   * `player_stamina_changed(current: float, max_val: float)`
   * `player_leveled_up(new_level: int, stat_points: int)`
   * `exp_gained(amount: int, current_exp: int, required_exp: int)`
   * `inventory_updated()`
   * `item_equipped(slot: StringName, item: EquipmentData)`
   * `quest_status_changed(quest_id: StringName, status: int)`
   * `enemy_defeated(enemy_id: StringName)`
   * `enemy_defeated_at(enemy_id: StringName, world_pos: Vector2, exp_reward: int, loot_table: LootTable, enemy_instance_id: int)`
   * `show_floating_text(text: String, world_position: Vector2, color: Color)`

2. **`GameManager.gd`**
   * Mengatur enum status game: `STATE_BOOT`, `STATE_MAIN_MENU`, `STATE_PLAYING`, `STATE_PAUSED`, `STATE_DIALOGUE`, `STATE_GAME_OVER`.
   * Mengatur `get_tree().paused` secara aman saat menu atau dialog terbuka tanpa mematikan animasi UI.

3. **`DataManager.gd`**
   * Mengatur serialisasi status pemain ke file `user://savegame.json`.
   * Menyediakan fungsi verifikasi checksum sederhana untuk mencegah file korup.

4. **`SceneManager.gd`**
   * Menggunakan `ResourceLoader.load_threaded_request()` untuk memuat level baru tanpa *screen freezing*.
   * Memiliki layer `ColorRect` independen untuk efek fade-to-black.

5. **`AudioManager.gd`**
   * Mengelola Audio Bus (`Master`, `BGM`, `SFX`).
   * Mengatasi batasan browser Web: Menahan pemutaran BGM otomatis sampai pengguna melakukan sentuhan atau klik pertama di kanvas.

---

## 5. Modular Character Architecture & Animation

### 5.1 Urutan Penumpukan Layer Visual (Z-Order)
Visual karakter disusun dalam 10 layer berurutan (dari paling belakang ke paling depan):

1. **`Shadow`**: Bayangan oval semi-transparan di tanah.
2. **`WeaponBack`**: Senjata dua tangan / busur / tameng saat disarungkan di punggung.
3. **`Body`**: Tekstur kulit dan tubuh dasar.
4. **`Pants`**: Celana pendek / celana panjang / rok.
5. **`Clothes`**: Pakaian dasar / kemeja dalam.
6. **`Armor`**: Rompi zirah / jubah / pakaian luar.
7. **`Head`**: Ekspresi wajah dan mata.
8. **`Hair`**: Rambut atau helm pelindung kepala.
9. **`Accessory`**: Kacamata, syal, ransel, atau aksesoris wajah.
10. **`WeaponFront`**: Senjata utama di tangan (pedang, tongkat sihir, pisau).

### 5.2 Standarisasi Grid Sprite
* Seluruh tekstur modular wajib menggunakan rasio kanvas dan tata letak frame yang **100% seragam** (misalnya grid 32x32 atau 48x48 pixel per frame).
* **Mekanisme Sinkronisasi:** Hanya ada **1 node `AnimationPlayer`** pada node `ModularVisuals`. Node ini mengontrol nilai properti `frame` atau baris/kolom sprite. Ketika `AnimationPlayer` berpindah ke frame berikutnya, seluruh `Sprite2D` di layer tubuh, pakaian, dan senjata berganti serentak tanpa perlu script individual di tiap pakaian.

### 5.3 Sistem 8-Arah Gerakan (8-Directional Mapping)
Vektor input kontinu dari keyboard atau joystick (`Vector2`) dipetakan ke 8 sektor arah diskrit (masing-masing 45°):

```
       [up]
 [up_left]   [up_right]
[left]           [right]
 [down_left] [down_right]
      [down]
```

Nama animasi disusun secara standar dengan format: `<action>_<direction>`
Contoh:
* `idle_down`, `idle_up`, `idle_right`, `idle_up_right`...
* `walk_down`, `walk_up`, `walk_right`, `walk_up_right`...
* `attack_down`, `attack_up`, `attack_right`...
* `roll_down`, `roll_up`, `roll_right`...

*(Arah kiri dapat menggunakan flip horizontal atau menggunakan frame gambar terdedikasi untuk menjaga konsistensi arah pencahayaan dan bayangan pixel art).*

---

## 6. Resource / Data Architecture

Seluruh data permainan didefinisikan menggunakan Godot Custom Resource berorientasi tipe data ketat:

### 6.1 Hirarki Resource
```
Resource
 ├── ItemData (ID, nama, deskripsi, icon, item_type, rarity, max_stack, sell_value) [scripts/resources/item_data.gd]
 │    └── EquipmentData (equipment_slot, attack_bonus, defense_bonus, health_bonus, movement_speed_bonus, visual_layer) [scripts/resources/equipment_data.gd]
 ├── LootDropEntry (item_data, min_quantity, max_quantity, drop_chance, weight) [scripts/resources/loot_drop_entry.gd]
 ├── LootTable (entries: Array[LootDropEntry], use_weighted_pool) [scripts/resources/loot_table.gd]
 ├── EnemyData (ID, nama, base_stats, ai_behavior, drop_table, exp_reward)
 └── QuestData (ID, judul, objectives, rewards, prerequisite_quests)
```

### 6.2 Enums Standar
* **`ItemType`**:
  * `ItemType.CONSUMABLE` (Item sekali pakai pemulih HP/Stamina)
  * `ItemType.EQUIPMENT` (Senjata dan zirah pelindung)
  * `ItemType.MATERIAL` (Bahan mentah monster/crafting)
  * `ItemType.QUEST` (Item cerita/tugas kampus)
* **`EquipmentSlot`**:
  * `EquipmentSlot.WEAPON` ("weapon")
  * `EquipmentSlot.HEAD` ("head")
  * `EquipmentSlot.BODY` ("body")
  * `EquipmentSlot.ACCESSORY` ("accessory")
* **`Rarity`**:
  * `COMMON` (Warna `#FFFFFF` / Putih)
  * `UNCOMMON` (Warna `#4CAF50` / Hijau)
  * `RARE` (Warna `#2196F3` / Biru)
  * `EPIC` (Warna `#9C27B0` / Ungu)
  * `LEGENDARY` (Warna `#FF9800` / Oranye Emas)

### 6.3 Inventory Architecture (`InventorySlot` & `InventoryManager`)
* **Slot Model (`InventorySlot`):** Menggunakan `RefCounted` ringan untuk menampung referensi `ItemData` dan integer kuantitas `quantity`. Menyediakan helper `is_empty()`, `can_add()`, `add_quantity()`, dan `remove_quantity()`.
* **Manager (`InventoryManager`):** Komponen dengan kapasitas tetap (20 slot).
  * **Stack Merging & Overflow:** Menambah item stackable mencari slot eksisting terlebih dahulu hingga `max_stack`; sisa overflow dialokasikan ke slot kosong baru. Item non-stackable diisolasi 1 per slot.
  * **Partial Insertion:** Menghitung total kapasitas tersisa terlebih dahulu; item dimasukkan sebanyak mungkin dan mengembalikan sisa yang gagal masuk tanpa merusak state internal.
  * **Atomic Move & Swap:** Operasi pemindahan antar slot bersifat atomik (`swap_slots(from, to)`). Penggabungan stack sejenis terjadi otomatis jika tipe item identik dan kapasitas slot target mencukupi.
  * **Snapshot & Reading Safety:** Method `get_inventory_snapshot()` dan `get_slot_data()` menduplikasi resource `ItemData` (`duplicate(true)`) dan mengekspor struktur dictionary/slot terisolasi, sehingga UI dan sistem luar tidak dapat memutasi data inventory maupun resource internal secara tidak sengaja.
  * **Official Mutation API:** Modifikasi eksternal dilakukan melalui API resmi `InventoryManager` (`replace_slot_item`, `set_slot`, `clear_slot`, `add_item`, `remove_item`).
  * **Event Notification:** Memancarkan sinyal `inventory_changed`, `item_added`, dan `item_removed`.

### 6.4 Equipment Architecture (`EquipmentManager`)
* **Slot Mapping:** Mengelola 4 slot terdedikasi (`weapon`, `head`, `body`, `accessory`).
* **Atomic Equip / Unequip / Swap:**
  * `equip_item_from_inventory(slot_index)`: Memasang equipment secara atomik melalui `InventoryManager.replace_slot_item()`. Jika slot sudah terisi, equipment lama ditukar langsung ke slot inventaris asal secara in-place.
  * `unequip_item(equipment_slot)`: Melepas equipment dan mengembalikannya ke inventaris. Ditolak aman (return `false`) jika inventaris 100% penuh tanpa menghilangkan item (*zero item loss*).
* **Integrasi Modular Visuals:** Memasang atau melepas perlengkapan langsung menyinkronkan layer visual (`ModularVisuals.set_layer_texture()`) dan memicu `stats.recalculate()`.

### 6.5 Progression & Character Stats (`CharacterStats`)
* **Kalkulasi Total Stat:**
  * $\text{Attack} = \text{base\_attack} + \text{equipment\_attack} + \text{allocated\_attack}$
  * $\text{Defense} = \text{base\_defense} + \text{equipment\_defense} + \text{allocated\_defense}$
  * $\text{Max HP} = \text{base\_max\_health} + \text{equipment\_health} + \text{allocated\_health}$
  * $\text{Speed} = \text{base\_move\_speed} + \text{equipment\_speed}$
* **Max HP Clamping:** Penurunan Max HP (saat unequip) meng-clamp `current_health` agar tidak melebihi batas baru, namun peningkatan Max HP tidak menambah darah instan (*anti auto-heal exploit*).
* **EXP & Level Up Formula:**
  * Formula EXP kebutuhan: $\text{Required EXP} = \text{int}(100 \times \text{level}^{1.4})$
  * Mendukung akumulasi EXP multi-level dalam satu event pertarungan (*overflow handling*).
  * Menghadiahkan 3 Stat Point per level baru untuk dialokasikan bebas oleh pemain ke HP (+10), ATK (+2), atau DEF (+1).

### 6.6 Loot Drop & Ground Item Architecture (`LootTable`, `LootSpawner`, `WorldItem`)
* **LootTable & LootDropEntry:** Mendukung evaluasi peluang mandiri (*independent drop chance* $0.0 - 1.0$) serta evaluasi kolam berbobot (*weighted random drop pool*). Dilengkapi injeksi RNG untuk pengujian runtime yang deterministik.
* **LootSpawner:** Berada di level scene mendengarkan `EventBus.enemy_defeated_at(enemy_id, position, exp_reward, loot_table, enemy_instance_id)`. Deduplikasi didasarkan pada `enemy_instance_id` (mencegah double reward pada instance musuh yang sama, namun tetap memberikan reward penuh untuk dua musuh berbeda ber-`enemy_id` sama yang mati hampir bersamaan).
* **WorldItem (`scenes/objects/world_item.tscn`):**
  * Entitas fisik dunia turunan `Area2D` di Layer 8 (Interactables).
  * Animasi floating/bobbing sinusoidal ringan pada sprite 16x16.
  * Mendukung pengambilan otomatis saat bersentuhan (`_on_body_entered`) serta interaksi manual.
  * Mendukung pengambilan parsial (*partial pickup*): item masuk sebanyak kapasitas ransel tersisa, sisa kuantitas tetap berada di dunia, dan entitas hanya di-free jika `quantity <= 0`.
  * Dilengkapi flag `_is_processing_pickup` anti re-entrancy ganda dalam frame yang sama.
  * **Ground Rejection:** Jika inventaris pemain penuh, item tetap berada di tanah dan tidak hilang/musnah.

---

## 7. Quest, Dialogue, Dungeon & Boss Architecture

### 7.1 Quest Data & Objective Architecture (`QuestData`, `QuestObjectiveData`, `QuestRuntimeState`)
* **Resource Definitions (`QuestData` & `QuestObjectiveData`):**
  * Data statis disimpan dalam format `.tres` (`resources/quests/`).
  * `QuestObjectiveData` mendukung 3 tipe objektif utama: `KILL_ENEMY`, `COLLECT_ITEM`, `TALK_TO_NPC`.
  * Menampung `quest_id`, `title`, `description`, `quest_giver_id`, `prerequisite_quest_ids`, `reward_exp`, dan `reward_items`.
  * Validasi invarian `QuestData.is_valid()` memeriksa kelengkapan ID/judul, validitas tiap objektif, serta menolak duplikasi `objective_id` di dalam satu quest.
* **Decoupled Runtime Progress (`QuestRuntimeState`):**
  * Status quest: `NOT_STARTED = 0`, `ACTIVE = 1`, `COMPLETED = 2`, `REWARD_CLAIMED = 3`.
  * Progres tiap objektif dicatat dalam dictionary `objective_progress[objective_id]` yang terisolasi dari file resource `.tres` asli untuk mencegah pencemaran data statis.
  * Clamping progres otomatis `[0, required_amount]`.
  * Mendukung serialisasi `to_dict()` dan rekonstruksi `from_dict()` untuk save/load.

### 7.2 Quest Management & Event-Driven Progress (`QuestManager`)
* **Scoped Singleton:** Tersedia secara global melalui `QuestManager.get_instance()` dan instans lokal pada scene tree. `register_quest()` menolak `QuestData` yang gagal `is_valid()`.
* **Canonical Event Subscription & Bounded Deduplication:**
  * Mendengarkan satu event kematian musuh kanonis `EventBus.enemy_defeated_at(enemy_id, position, exp_reward, loot_table, enemy_instance_id)` (sinyal legacy `enemy_defeated` tidak disubscribe oleh `QuestManager` agar kematian 1 `BaseEnemy` tidak pernah dihitung ganda), bersama `item_collected(item_id, quantity)` dan `npc_interacted(npc_id)`.
  * Cache `_processed_enemy_instances` dengan batas deterministik (`MAX_PROCESSED_ENEMY_CACHE = 256`) mencegah duplikasi penghitungan kill dari instance musuh yang sama tanpa memory leak.
  * Satu event dapat memajukan beberapa quest aktif yang memiliki target objektif yang sama secara simultan.
* **Atomic Reward Claiming (`InventoryManager.add_items_atomic`):**
  * Jika quest memiliki `reward_items`, `InventoryManager` wajib tersedia (null -> ditolak aman tanpa memberikan EXP atau mengubah status). Jika memiliki `reward_exp > 0`, `CharacterStats` juga wajib tersedia.
  * Validasi menyeluruh seluruh item (`item_id`, `quantity`, `max_stack`, konsistensi `is_stackable`) dan kapasitas slot simultan dilakukan melalui `InventoryManager.can_add_items_batch()`.
  * Distribusi item dijalankan via `InventoryManager.add_items_atomic()` yang memeriksa nilai balik setiap `add_item()`, melakukan rollback penuh seluruh slot bila ada item yang gagal, dan menahan sinyal `item_collected` hingga seluruh batch sukses.
  * EXP dan transisi status ke `REWARD_CLAIMED` hanya dieksekusi setelah seluruh item berhasil dimasukkan.

### 7.3 NPC & Dialogue Architecture (`DialogueData`, `DialogueUI`, `NPC`)
* **Immutable Dialogue Resource (`DialogueData`):** Menyimpan `speaker_name`, array dialog beruntun `lines`, serta trigger opsional `quest_to_give` dan `quest_to_complete`. Resource `.tres` tidak pernah dimutasi saat runtime.
* **NPC Entity (`scenes/entities/npc.tscn`):**
  * Memiliki `Interactable` (Layer 8: 128) dengan radius deteksi 24 px.
  * Memilih dialog stateful sesuai status quest (`default_dialogue`, `active_quest_dialogue`, `completed_quest_dialogue`) dan melewatkan `quest_to_give`/`quest_to_complete` sebagai parameter konteks runtime ke `DialogueUI.open_dialogue(...)` tanpa menulis ulang property `DialogueData`.
  * Memancarkan `EventBus.npc_interacted(npc_id)` saat berbicara dengan pemain.
* **Dialogue UI (`DialogueUI`):**
  * CanvasLayer 25 di atas gameplay world.
  * Menampilkan nama pembicara, teks kalimat baris per baris, dan tombol navigasi 'Lanjut [E]' / 'Selesai'.
  * Mengunci kendali pemain (`player.is_input_locked = true`) dan mengalihkan game state ke `GameState.DIALOGUE` selama percakapan berlangsung, lalu memulihkan input saat dialog ditutup.
  * Saat dialog ditutup: menjalankan `quest_to_complete` hanya jika quest sedang `ACTIVE` dan seluruh objektifnya benar-benar terpenuhi, serta menjalankan `quest_to_give` secara idempoten melalui `QuestManager.can_accept_quest()`.

### 7.4 Transactional Dungeon Door & Scene Transition (`DungeonDoor`, `SceneManager`)
* **Dungeon Key Resource (`resources/items/dungeon_key.tres`):** Item bertipe `QUEST` dengan rarity `RARE`.
* **Validated & Transactional `SceneManager`:**
  * `validate_scene_path(scene_path)` memuat resource aktual dan memverifikasi bahwa target benar-benar `PackedScene` yang dapat diinstansiasi (`can_instantiate()`).
  * `change_scene_with_spawn(...) -> bool` menerima callback `on_committed` dan `on_failed`, memeriksa kode `Error` dari `get_tree().change_scene_to_packed()`, memulihkan `target_spawn_point_id` serta `_is_transitioning` bila terjadi error, dan memancarkan `transition_succeeded` / `transition_failed`.
* **Dungeon Door (`scenes/objects/dungeon_door.tscn`):**
  * Terintegrasi dengan `InteractionComponent`, `InventoryManager`, dan `SceneManager`.
  * Validasi kepemilikan kunci dan `PackedScene` dilakukan sebelum transisi; konsumsi kunci (`remove_item`) dan perubahan `is_locked = false` hanya dieksekusi di dalam callback `on_committed` setelah perpindahan scene dikonfirmasi berhasil.
  * Guard `_is_transition_pending` dan `SceneManager.is_transitioning()` mencegah input berulang mengonsumsi kunci berkali-kali.

### 7.5 Two-Phase Boss Encounter (`BossEnemy`, `BossAttackState`)
* **Spesifikasi Boss (`scenes/enemy/boss_enemy.tscn`):**
  * Mewarisi `BaseEnemy`, `enemy_id = &"boss_gorgon"`, 200 HP, 20 Base ATK, 4 DEF, 500 EXP.
  * Drop table khusus `boss_gorgon_loot.tres` (100% Iron Sword, 2-3x Health Potion, 3-5x Slime Jelly).
* **Two-Phase Enrage Transition & Distinct Attack Pattern:**
  * Terpicu otomatis satu kali ketika HP turun $\le 50\%$ (HP $\le 100$).
  * **Fase 1 (`AttackPattern.SINGLE_STRIKE`):** Kecepatan 50.0 px/s, damage 20, cooldown 1.2s, serangan melee arah tunggal standar melalui `EnemyAttackState`.
  * **Fase 2 (`AttackPattern.ENRAGE_LUNGE_SLAM` via `BossAttackState`):** Kecepatan gerak meningkat menjadi 75.0 px/s, base damage 30, cooldown 0.7s, aura merah (`phase_2_modulate`), dan pola serang 2 tahap:
    1. *Forward Dash-Lunge Strike* (kecepatan 190 px/s melalui `VelocityComponent` + `move_and_slide()`, bebas wall-clipping, damage 30).
    2. *360° Radial Enrage Slam* (hitbox terpusat dengan radius diperluas ke 28 px, damage 35, knockback 200, lalu seluruh properti hitbox dipulihkan bersih saat recovery atau `exit()`).
  * Memancarkan sinyal `enraged`, `phase_changed(2)`, `attack_pattern_started(pattern)`, dan `slam_shockwave_triggered(origin, radius)`.
  * Mempertahankan 100% kompatibilitas dengan siklus kematian `BaseEnemy._on_died()`, memancarkan sinyal kekalahan tunggal tanpa reward ganda.

### 7.6 Quest UI Architecture (`QuestUI`)
* **CanvasLayer 24:**
  * Toggle via keyboard shortcut 'Q' (`quest_log`) atau tombol touchscreen `%QuestButton`.
  * Sistem tab terpisah: Quest Aktif vs Quest Selesai.
  * Tersinkronisasi langsung dengan sinyal `EventBus.quest_accepted`, `quest_progress_updated`, `quest_completed`, dan `quest_reward_claimed`.
  * Tampilan rincian quest: judul, pemberi tugas, narasi deskripsi, checklist objektif status dinamis (`[✓]` hijau atau `[ ]` putih), dan preview hadiah berbasis akses aman Dictionary `get()`.
  * Tombol interaktif "Klaim Hadiah" yang otomatis aktif ketika quest berstatus `COMPLETED`.
  * Toast notification bar di bagian atas layar untuk pembaruan quest baru, quest selesai, dan klaim hadiah.

---

## 8. Input System (Cross-Platform)

Game mendukung kendali transparan antara Desktop (Keyboard/Mouse), Gamepad, dan Mobile (Touchscreen):

```
[Hardware Inputs]                                [Virtual Inputs]
WASD / Arrow Keys ────────┐              ┌──── Dynamic Touch Joystick
Gamepad Analog/D-Pad ─────┼──► Unified  ◄┼──── Touch Action Buttons
J / Space / Enter ────────┘    Input     └──── Canvas Touch Events
                               Handler
                                  │
                       Emits Normalized Vector2
                         & Standard Actions
```

* **Action Mappings di `project.godot`:**
  * `move_up`, `move_down`, `move_left`, `move_right`
  * `attack` (J / Left Click / Gamepad X / Touch Button A)
  * `roll` (Space / Gamepad B / Touch Button B)
  * `interact` (E / Gamepad Y / Touch Button X)
  * `inventory` (I / Gamepad Select)
  * `pause` (Escape / Gamepad Start)
* **Virtual Joystick Android/Web Touch:**
  * Menggunakan sistem *Dynamic Floating Joystick*: zona sentuh sisi kiri layar memunculkan analog di titik sentuh pertama jari, mencegah kelelahan tangan pemain.
  * Node UI kontrol sentuh secara otomatis mendeteksi ketersediaan layar sentuh (`DisplayServer.is_touchscreen_available()`) dan menyembunyikan dirinya jika dijalankan di PC dengan mouse/keyboard murni.

---

## 8. Save / Load, Cross-Scene Persistence & Menu Architecture

### 8.1 `DataManager` Autoload (`scripts/autoload/data_manager.gd`)
* **Lokasi Penyimpanan:** `user://savegame.json` (data permainan) dan `user://settings.json` (pengaturan audio Master/BGM/SFX).
* **Item Resource Registry:** Memetakan `StringName` `item_id` stabil ke path `.tres` agar serialisasi JSON murni menyimpan ID stabil tanpa referensi objek engine.
* **Strategi Serialisasi (Schema v1):**
  * `CharacterStats`, `InventoryManager`, `EquipmentManager`, dan `QuestManager` masing-masing menyediakan pasangan method `export_save_data()` & `import_save_data()`.
  * `DataManager.collect_save_data(world)` mengumpulkan:
    1. Info Pemain (`scene_path`, `position`, `facing`, `current_health`, `current_stamina`).
    2. Statistik & Progresi (`level`, `current_exp`, `available_stat_points`, alokasi HP/ATK/DEF).
    3. Inventaris (`slot_capacity`, daftar slot terisi `slot_index`/`item_id`/`quantity`) & Equipment terpasang.
    4. Status Quest (`QuestManager.export_save_data()`).
    5. World Flags (`opened_chests`, `unlocked_doors`, `defeated_bosses`).
    6. Pengaturan Audio (`master`, `bgm`, `sfx`).
* **Keamanan & Integritas Data (SHA-256):**
  * Payload dibungkus dalam envelope `{ "payload": {...}, "checksum": "<sha256_hex>" }`.
  * Hash SHA-256 dihitung atas representasi JSON terkanonikalisasi (normalisasi roundtrip int/float) sehingga validasi deterministik dan langsung menolak file korup maupun hasil manipulasi.
* **Web Browser Base64 Backup:**
  * `export_save_base64()` menyandikan envelope JSON ber-checksum ke Base64; `decode_save_base64()` dan `import_save_base64()` memverifikasi UTF-8, JSON, checksum, dan versi skema sebelum menerapkan state.
* **Cross-Scene Runtime Persistence:**
  * Saat berpindah scene via `Door` atau `DungeonDoor`, callback `on_committed` memanggil `DataManager.capture_session_state(source_world)`.
  * Saat `WorldBase._ready()` di scene tujuan dijalankan, `DataManager.consume_pending_state_for_world(self)` memulihkan seluruh status pemain sambil mempertahankan posisi `SpawnPoints/<spawn_id>` (sedangkan `load_and_transition()` memulihkan koordinat save presisi).

### 8.2 Layered Gameplay HUD & Modal Menu Stack
* **CanvasLayer Hierarchy:**
  * Layer 10: `TouchControls` (VirtualJoystick & tombol aksi sentuh).
  * Layer 12: `GameplayHUD` (HP Bar, Stamina Bar, EXP/Level Bar, Quickslot Potion `[K]`, Minimap Radar `[M]`, tombol Pause, safe-area padding).
  * Layer 24: `QuestUI`.
  * Layer 25: `InventoryUI` & `DialogueUI`.
  * Layer 28: `PauseMenuUI` (`PROCESS_MODE_ALWAYS`, termasuk sub-panel Web Base64 Backup).
  * Layer 29: `SettingsMenuUI` (`PROCESS_MODE_ALWAYS`, slider Master/BGM/SFX).
  * Layer 30: `GameOverUI` (`PROCESS_MODE_ALWAYS`, otomatis terbuka saat `GameState.GAME_OVER`).
  * Layer 31: `MainMenuUI` (`PROCESS_MODE_ALWAYS`, overlay layar judul di `MainScene` tanpa mematahkan pewarisan `WorldBase`).
  * Layer 100: `SceneManager` fade overlay.

---

## 9. Platform Architecture (Web & Android)

| Tantangan Teknis | Spesifikasi Solusi |
| :--- | :--- |
| **WebGL 2.0 Shader Limit** | Menggunakan renderer `gl_compatibility`. Hindari fitur komputasi shader (*compute shaders*) dan post-processing berat. |
| **Penyimpanan Web Browser** | Memanfaatkan IndexedDB via `user://` bawaan engine. Ditambahkan opsi export teks base64 untuk cadangan manual pengguna. |
| **Android Notch / Safe Area** | Menggunakan API `DisplayServer.get_display_cutouts()` untuk menambahkan padding otomatis pada UI CanvasLayer. |
| **Kinerja Baterai Android** | Batasi target framerate maksimum ke 60 FPS (`Engine.max_fps = 60`) untuk mencegah panas berlebih (*thermal throttling*). |
| **Pixel Art Aspect Ratio** | Resolusi viewport dasar integer `640x360` dengan black bars (*pillarbox/letterbox*) jika rasio layar ponsel melebihi 16:9. |

---

## 10. Standard Directory Hierarchy

Proyek mengadopsi struktur modular tingkat atas langsung tanpa wrapper `src/` untuk menyederhanakan path referensi `res://`:

```text
petualang-untidar/
├── assets/                  # Seluruh berkas biner/aset game
│   ├── audio/ (bgm, sfx)
│   ├── characters/
│   ├── environments/
│   ├── enemies/
│   ├── items/
│   ├── weapons/
│   ├── tilesets/
│   ├── effects/
│   └── ui/
├── scenes/                  # Seluruh berkas scene Godot (.tscn)
│   ├── main/
│   ├── player/
│   ├── world/
│   ├── enemies/
│   ├── dungeon/
│   ├── objects/
│   └── ui/
├── scripts/                 # Seluruh skrip GDScript (.gd)
│   ├── autoload/            # Core singletons (EventBus, GameManager, dll)
│   ├── core/                # Utility & fundamental types
│   ├── components/          # Reusable components (Health, Velocity, dll)
│   ├── entities/            # Logika entitas
│   ├── states/              # State & StateMachine
│   ├── systems/             # Logika gameplay global
│   ├── player/              # Skrip spesifik pemain
│   ├── world/               # Skrip level & tilemaps
│   ├── combat/              # Skrip kalkulasi pertarungan
│   └── ui/                  # Skrip antarmuka
├── resources/               # Godot Custom Resources (.tres)
│   ├── characters/
│   ├── items/
│   ├── equipment/
│   ├── enemies/
│   ├── skills/
│   └── quests/
├── tests/                   # Automated headless test suites
├── docs/                    # Dokumentasi arsitektur, laporan, dan keputusan
└── project.godot            # Konfigurasi engine terstandarisasi
```

