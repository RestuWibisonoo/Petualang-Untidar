# MASTER CONTEXT --- PETUALANG UNTIDAR

**Dokumen handoff untuk Antigravity (AG)**\
**Tujuan:** Menyediakan konteks proyek, keputusan arsitektur, status
implementasi, riwayat fase, temuan review, aturan kerja, dan arah
pengembangan agar Antigravity dapat melanjutkan pekerjaan tanpa
mengulang keputusan atau merusak sistem yang sudah ada.

> **Penting:** Dokumen ini disusun dari konteks proyek dan hasil review
> yang tersedia sampai 4 Desember 2026. Untuk kondisi repository yang
> benar-benar terkini, selalu periksa branch dan commit GitHub sebelum
> mengubah kode. Status test yang disebut sebagai "dilaporkan AG" belum
> tentu telah dijalankan secara independen oleh reviewer.

------------------------------------------------------------------------

# 1. Identitas Proyek

  -----------------------------------------------------------------------------------------
  Aspek                               Detail
  ----------------------------------- -----------------------------------------------------
  Nama                                Petualang Untidar

  Repository                          https://github.com/RestuWibisonoo/Petualang-Untidar

  Branch utama                        `main`

  Engine                              Godot 4.7.2

  Bahasa                              GDScript 2.0

  Renderer                            GL Compatibility

  Target platform                     Web dan Android

  Genre                               2D Top-Down Action Adventure RPG

  Gaya visual                         Pixel art

  Mode                                Single-player terlebih dahulu; multiplayer dapat
                                      dipertimbangkan di masa depan

  Pengembang menggunakan              Antigravity (AG) untuk implementasi; ChatGPT sebagai
                                      reviewer/technical lead
  -----------------------------------------------------------------------------------------

## 1.1 Konsep Game

Petualang Untidar adalah game 2D top-down Action Adventure RPG yang
mengambil inspirasi mekanik dari game seperti CrossCode, The Legend of
Zelda, dan Terraria. Dunia game merupakan versi fantasi/open-world dari
lingkungan Universitas Tidar.

Fokus utama: - Eksplorasi area dan penemuan lokasi. - Pertarungan
real-time melawan enemy. - Loot hunting dan pencarian equipment. -
Character progression, EXP, level, dan stat. - Quest dari NPC. -
Dungeon, locked door, key, dan boss encounter. - Pengembangan dunia dan
konten secara modular.

**Bukan life simulation.** Jangan menggeser game menjadi simulasi
kehidupan/kampus. Setting kampus adalah identitas dunia dan narasi,
sedangkan gameplay utamanya tetap action-adventure RPG.

## 1.2 Pilar Desain

1.  **Exploration:** pemain menjelajahi area, menemukan NPC, peti,
    dungeon, dan rahasia.
2.  **Combat:** sistem pertarungan responsif, dodge, combo, enemy AI,
    dan boss.
3.  **Loot & Progression:** item, equipment, inventory, EXP, level, dan
    stat.
4.  **Quest & Dungeon:** objective berbasis event, NPC, dungeon key,
    boss, dan reward.
5.  **Cross-platform:** kontrol keyboard/mouse dan touch harus
    dipertimbangkan sejak desain awal.

------------------------------------------------------------------------

# 2. Aturan Kerja untuk Antigravity

Antigravity bertindak sebagai **implementer dan engineer**, bukan
sekadar generator kode. ChatGPT bertindak sebagai reviewer/technical
lead ketika pengguna meminta audit.

## 2.1 Sebelum Mengubah Kode

Wajib: 1. Periksa repository aktual, branch, dan commit terbaru. 2. Baca
`README`, roadmap, technical architecture, technical decisions/ADR, dan
laporan fase terkait. 3. Periksa implementasi aktual sebelum
mengasumsikan struktur file atau API. 4. Cari penggunaan signal, method,
class, autoload, dan resource yang akan disentuh. 5. Identifikasi
dependency dan potensi regression. 6. Buat rencana perubahan ringkas
sebelum melakukan refactor besar. 7. Pertahankan kompatibilitas Phase
1--fase terakhir yang telah disetujui.

Jangan mengandalkan dokumen ini sebagai pengganti source code terbaru.
Jika dokumentasi dan kode berbeda, laporkan perbedaannya dan jadikan
implementasi aktual sebagai dasar audit, lalu perbarui dokumentasi.

## 2.2 Aturan Implementasi

-   Gunakan GDScript 2.0 dengan static typing yang konsisten.
-   Hindari `Variant` implisit bila tipe dapat dinyatakan.
-   Gunakan `class_name` sesuai pola proyek.
-   Gunakan Resource (`.tres`) untuk data statis.
-   Pisahkan data statis dari runtime state.
-   Gunakan stable IDs (`StringName`/ID konsisten), bukan display name
    sebagai identifier.
-   Gunakan EventBus untuk komunikasi antar-sistem bila sesuai
    arsitektur.
-   Hindari circular dependency.
-   Hindari singleton/autoload baru tanpa kebutuhan kuat.
-   Hindari magic number; gunakan konstanta atau konfigurasi.
-   Jangan membuat sistem kedua jika sistem yang sudah ada dapat
    diperluas.
-   Jangan melakukan refactor besar di luar scope fase.
-   Jangan menghapus test lama hanya untuk membuat suite lulus.
-   Jangan menurunkan jumlah assertion tanpa alasan yang terdokumentasi.
-   Jangan menyatakan fitur selesai jika baru berupa placeholder.
-   Jangan menyatakan Web/Android sudah tervalidasi secara fisik bila
    belum diuji pada perangkat sebenarnya.

## 2.3 Aturan Git

-   Repository: `RestuWibisonoo/Petualang-Untidar`.
-   Branch kerja utama: `main`, kecuali pengguna menentukan lain.
-   Jangan push, commit, merge, atau mengubah remote tanpa instruksi
    eksplisit pengguna.
-   Jika pengguna meminta implementasi dan commit, berikan commit hash
    dan ringkasan perubahan.
-   Hindari force push.
-   Jangan menghapus perubahan pengguna yang belum di-commit.
-   Sebelum commit, periksa `git status`, diff, test, dan file yang
    berubah.

## 2.4 Definisi "Selesai"

Sebuah fase belum selesai hanya karena file dan scene telah dibuat.
Minimal harus: - Implementasi sesuai scope. - Integrasi dengan sistem
lama benar. - Error dan warning penting ditangani. - Unit test
berjalan. - Runtime test berjalan untuk perilaku yang membutuhkan
scene/physics. - Regression seluruh fase sebelumnya berjalan. -
Dokumentasi dan roadmap sinkron dengan implementasi. - Known issues
dicatat. - Test yang belum dapat dijalankan dinyatakan secara jujur.

------------------------------------------------------------------------

# 3. Konteks Pengembang dan Workflow

-   Pengembang adalah mahasiswa Teknologi Informasi Universitas Tidar.
-   Bahasa utama komunikasi: Bahasa Indonesia, gaya santai tetapi teknis
    dan terstruktur.
-   Pengembang menggunakan Antigravity untuk menganalisis dan
    mengimplementasikan kode.
-   ChatGPT diminta menjadi reviewer/technical lead: memeriksa hasil
    kerja AG, menemukan bug arsitektur, memberi verdict, dan menyiapkan
    prompt perbaikan.
-   Jika pengguna mengatakan **"cek"** dalam konteks proyek ini, artinya
    periksa repository GitHub terbaru, bukan hanya menilai ringkasan
    atau commit lama.
-   Jangan menganggap repository belum berubah. Fetch commit terbaru dan
    file relevan sebelum review.
-   Jangan meminta pengguna mengulang informasi yang sudah ada dalam
    dokumen ini jika masih relevan.

------------------------------------------------------------------------

# 4. Teknologi dan Konvensi Proyek

## 4.1 Engine dan Runtime

-   Godot 4.7.2.
-   GDScript 2.0.
-   GL Compatibility renderer.
-   Target Web dan Android.
-   Game 2D top-down.
-   Pixel-art asset pipeline.

## 4.2 Platform dan Input

Kontrol yang harus diperhatikan: - Keyboard untuk desktop. - Mouse untuk
UI desktop. - Touchscreen untuk Android. - Virtual joystick untuk
pergerakan. - Tombol touch untuk aksi seperti attack, dodge, interact,
inventory, dan quest log.

Semua UI modal harus memulihkan input pemain dengan benar saat ditutup.

## 4.3 Identitas dan Data

Gunakan ID stabil untuk: - Enemy. - Item. - Equipment. - NPC. - Quest. -
Quest objective. - Dialogue. - Spawn point. - Dungeon/scene.

Jangan memakai nama tampilan yang dapat berubah sebagai kunci data.

## 4.4 Scene dan Transisi

`SceneManager` bertanggung jawab atas transisi scene dan spawn point.
Gunakan API yang sudah ada setelah memeriksa implementasi terbaru.
Jangan membuat sistem transisi paralel.

Perhatikan: - Validasi scene target. - Penanganan kegagalan transisi. -
Spawn ID. - Fade overlay. - Transition lock agar input berulang tidak
memicu beberapa transisi. - Jangan mengonsumsi item/key sebelum
keberhasilan transisi dipastikan atau sebelum tersedia mekanisme
rollback yang aman.

------------------------------------------------------------------------

# 5. Arsitektur Tingkat Tinggi

Arsitektur yang telah dibangun sampai Phase 6 mencakup beberapa
kelompok:

## 5.1 Autoload/Core

Autoload yang sudah dikenal: - `EventBus` - `GameManager` -
`AudioManager` - `SceneManager`

Jangan menambah autoload baru tanpa audit manfaat dan dampaknya.

## 5.2 Core Components

Komponen yang sudah dibangun: - `HealthComponent` -
`VelocityComponent` - `HitboxComponent` - `HurtboxComponent` - `State` -
`StateMachine` - Interaction/Interactable system

Komponen harus reusable dan tidak terlalu bergantung pada Player atau
Enemy tertentu.

## 5.3 Gameplay Systems

Sistem yang telah dikembangkan: - Player controller dan FSM. - Modular
character visuals. - World exploration dan scene transitions. - Combat
dan enemy AI. - Inventory, equipment, character stats, loot. - Quest,
NPC dialogue, dungeon key/door, boss. - UI gameplay.

## 5.4 EventBus

EventBus adalah jalur komunikasi antar-sistem. Beberapa signal yang
diketahui:

**Character** - `player_health_changed` - `player_stamina_changed` -
`player_died` - `player_leveled_up` - `exp_gained`

**Combat** - `damage_dealt` - `show_floating_text`

**Inventory/Equipment** - `item_collected` - `inventory_updated` -
`equipment_changed`

**Quest/World** - `quest_accepted` - `quest_progress_updated` -
`quest_completed` - `quest_reward_claimed` - `enemy_defeated` -
`enemy_defeated_at` - `npc_interacted`

**State/Flow** - `game_state_changed` - `scene_change_requested`

**Dialogue/UI** - `dialogue_started` - `dialogue_ended` -
`info_panel_requested` - `info_panel_closed`

Daftar ini merupakan konteks historis. Periksa
`scripts/autoload/event_bus.gd` aktual sebelum mengubah atau menggunakan
signal.

------------------------------------------------------------------------

# 6. Riwayat Implementasi per Fase

## 6.1 Phase 1 --- Project Foundation

Status terakhir: **COMPLETED / APPROVED**.

Fondasi yang dibuat: - Autoload EventBus, GameManager, AudioManager,
SceneManager. - Core components: Health, Velocity, Hitbox, Hurtbox. -
State dan StateMachine. - InputMap dan konfigurasi dasar. - Main
scene/dashboard.

Catatan historis: - Test yang dilaporkan: 45 assertions. - Pernah ada
technical debt terkait roadmap yang masih menyebut path `src/`, overlap
test yang belum menguji physics sebenarnya, browser audio unlock yang
baru berupa flag, export yang belum diverifikasi, dan Jolt 3D physics
yang kemungkinan tidak dibutuhkan. - Jangan menganggap catatan lama
masih berlaku; audit kondisi terkini.

## 6.2 Phase 2 --- Character Foundation

Status terakhir: **COMPLETED / APPROVED**.

Implementasi: - `Player.tscn` berbasis `CharacterBody2D`. - Player FSM:
Idle, Move, Roll. - `ModularVisuals` dengan 10 layer tersinkron melalui
satu AnimationPlayer. - Animasi 8 arah. - VirtualJoystick dinamis untuk
touch. - Camera2D mengikuti Player dengan smoothing. - Standar aset
karakter: `docs/art/character-asset-standard.md`.

Catatan: - Standar pivot yang pernah digunakan adalah bottom-center
`(16, 28)` untuk sprite 32×32. - Ada catatan Player origin di kaki
`(0,0)` pada laporan berikutnya. Periksa implementasi aktual sebelum
mengubah pivot atau posisi sprite. - Android hardware test pernah
ditunda ke tahap validasi perangkat.

Test yang dilaporkan: 73 assertions.

## 6.3 Phase 3 --- World & Exploration

Status terakhir: **COMPLETED / APPROVED**.

Implementasi: - Modular TileMapLayer. - Y-Sort hierarchy. - Collision
matrix. - InteractionComponent dan Interactable. - TreasureChest. -
InformationBoard dengan InfoDialogPanel. - Door. - Outdoor dan Building
test scenes. - Touch Interact dan contextual prompt. - SceneManager
spawn transitions. - Main scene membuka outdoor test level.

Collision layer historis: - Layer 1: World. - Layer 2: Player Body. -
Layer 8: Interactables.

Commits historis: - `c6205d9` --- feat(world): implement Phase 3 -
`656b5e7` --- fix(world): information board and interactions - `f1da892`
--- test(world): runtime validation - `1e8831a` --- fix(world): preserve
spawn target on rejected transitions

Temuan review terdahulu: - SceneManager sempat menetapkan spawn ID
sebelum memvalidasi transisi; telah diperbaiki pada `1e8831a`. - Potensi
debt: `ResourceLoader.exists()` tidak membuktikan PackedScene valid dan
return `change_scene_to_file()` perlu ditangani. - Test yang dilaporkan:
Unit 91/91, Runtime 78/78. - Runtime Y-sort test memeriksa
hierarchy/matematika, bukan raster output aktual.

## 6.4 Phase 4 --- Combat System

Status terakhir: **COMPLETED / APPROVED**.

Implementasi: - Player Attack State. - Combo dua tahap. -
Hitbox/Hurtbox. - Damage calculation. - Enemy AI: Idle, Chase, Attack,
Hurt. - Knockback. - Invulnerability frames. - Death lifecycle. - Combat
Arena scene.

Collision layer historis: - 1 World/Obstacles. - 2 Player Body. - 3
Player Hurtbox. - 4 Player Hitbox. - 5 Enemy Body. - 6 Enemy Hurtbox. -
7 Enemy Hitbox. - 8 Interactables.

Nilai combat historis: - Attack stage 1: damage 15, knockback 120. -
Attack stage 2: damage 25, knockback 200. - Startup 0.08s, active 0.12s,
recovery 0.10s. - Enemy HP 50, defense 2, speed 50 px/s, aggro 120 px,
deaggro 180 px, attack range 24 px, cooldown 1s, damage 10.

Masalah awal yang telah diperbaiki: 1. VelocityComponent mencampur
velocity normal dan knockback. 2. State Player tidak mengirim delta
sehingga decay knockback tidak berjalan. 3. Player belum memiliki Hurt
State. 4. Runtime test belum menguji decay knockback Player.

Fix commit historis: - `b657fcc8732b75dffad7425773203bb2158564c3` -
`fix(combat): correct knockback velocity integration`

Solusi yang dilaporkan: - Velocity dan knockback velocity dipisahkan. -
`apply_to_body(body, delta)` menangani decay knockback dan collision
projection. - PlayerHurtState berdurasi 0.15s, menonaktifkan hitbox
serangan, mereset target, memainkan hurt animation, mengintegrasikan
knockback, mendukung dodge-cancel, lalu kembali Move/Idle. - Player
menerima hurt signal kecuali sedang Roll/Hurt. - Runtime test menguji
damage, i-frames, Hurt state, knockback decay, velocity isolation,
obstacle collision, dan kemampuan Roll/Attack setelahnya.

Test yang dilaporkan: Unit 97/97, Runtime 47/47.

## 6.5 Phase 5 --- Loot & Progression

Status terakhir: **COMPLETED / APPROVED**.

Scope dan implementasi: - ItemData. - EquipmentData. - CharacterStats. -
InventoryManager. - EquipmentManager. - LootSpawner. - EXP dan level
up. - Stat point allocation. - Equipment visual sync ke ModularVisuals.

Desain yang dituju: - Stable item IDs. - EquipmentData mewarisi
ItemData. - Jangan mengubah shared `.tres` untuk quantity runtime. -
Inventory slot menyimpan runtime record. - Character stats = base +
equipment + allocated points. - Loot table menggunakan weighted/random
logic yang dapat diuji dengan injected RNG. - Inventory operations harus
transactional. - Test mencakup stacking, capacity, partial pickup, full
inventory, move/split, equip/unequip, visual sync, stats, RNG, XP/level
thresholds.

Nilai dan aturan historis: - EXP threshold: `int(100 * level^1.4)`. -
Stat points: +10 Max HP, +2 ATK, +1 DEF. - Equipment slots: WEAPON,
HEAD, BODY, ACCESSORY.

Commit awal: - `50f854101eefd496a7d5aeec052e057398b1b22e` -
`fix(progression): harden loot rewards and inventory integrity`

Fix commit: - `9a51034347afdb9d000cc43df848e4e1fdfc7102` -
`fix(progression): finalize health sync and data integrity`

Temuan review yang telah diperbaiki: - Health Potion sebelumnya hanya
memperbarui CharacterStats, bukan combat HealthComponent. - Inventory
validation belum lengkap. - Drop chance menggunakan `<=`, berpotensi
membuat chance 0 tetap drop pada edge case.

Solusi yang dilaporkan: - HealthComponent menjadi sumber kebenaran HP
combat. - Player menyinkronkan CharacterStats dari HealthComponent. -
`Player.heal()` mengutamakan HealthComponent. - Inventory
`validate_item_state()` memeriksa item ID, max stack, quantity, dan
non-stackable. - Snapshot dan slot accessor mengembalikan deep copy. -
LootDropEntry memvalidasi chance, quantity, weight. - LootTable
memvalidasi konfigurasi dan menggunakan `< drop_chance`. -
EquipmentManager menangani equip/unequip dan sinkronisasi visual.

Catatan polish yang pernah disarankan: - Potion sebaiknya tidak
dikonsumsi ketika HP sudah penuh. - LootDropEntry idealnya memvalidasi
juga item ID dan max_stack sebelum spawn. - Ini bukan blocker
persetujuan Phase 5 pada review saat itu.

Test yang dilaporkan: - Unit 182/182. - Runtime 58/58. - Total kumulatif
Phase 1--5: 671/671.

## 6.6 Phase 6 --- Quest & Dungeon

Status implementasi: **IMPLEMENTED, REVIEW PENDING FIXES**. Jangan
menganggap fase ini approved.

Commit implementasi yang pernah direview: -
`8e1d9dd63d5669257ef13817939feaf9564e5d55` -
`feat(quest): implement quest system, dungeon key, boss, and dialogue`

Implementasi yang dilaporkan: - QuestData. - QuestObjectiveData. -
QuestRuntimeState. - QuestManager. - DialogueData. - DialogueUI. -
NPC. - Dungeon key item. - DungeonDoor. - Dungeon room. - BossEnemy
Gorgon dua fase. - QuestUI. - Quest resources dan loot table boss.

### Quest Data

Objective types: - KILL_ENEMY. - COLLECT_ITEM. - TALK_TO_NPC.

QuestData memuat: - quest_id. - title/description. - quest_giver_id. -
objectives. - reward_exp. - reward_items. - prerequisite_quest_ids.

QuestRuntimeState memisahkan state runtime dari shared Resource: -
NOT_STARTED. - ACTIVE. - COMPLETED. - REWARD_CLAIMED. - objective
progress dictionary. - serialisasi `to_dict()` / `from_dict()`.

Contoh quest: 1. `quest_first_steps` --- Langkah Pertama Petualang. -
Pemberi: `npc_guide`. - Kalahkan 2 `dummy_slime`. - Kumpulkan 2
`slime_jelly`. - Bicara dengan `npc_guide`. - Reward historis: 150 EXP,
1 Health Potion, 1 Dungeon Key. 2. `quest_dungeon_boss` --- Penjaga
Labirin Bawah Tanah. - Prasyarat: `quest_first_steps`. - Kalahkan
`boss_gorgon`. - Reward historis: 500 EXP dan Iron Sword.

### Event-driven Quest Progress

QuestManager menggunakan EventBus untuk event: - `enemy_defeated_at`. -
`item_collected`. - `npc_interacted`.

QuestManager tidak seharusnya bergantung langsung pada BaseEnemy,
InventoryUI, atau node UI untuk menghitung progress.

Satu event dapat memajukan beberapa quest aktif. Objective yang selesai
tidak boleh bertambah lagi.

### NPC dan Dialogue

NPC memiliki stable NPC ID dan menggunakan Interactable. DialogueUI
mendukung beberapa baris, keyboard dan touch. Saat dialogue dibuka,
GameManager masuk state DIALOGUE dan input Player dikunci. Saat dialogue
ditutup, input Player harus dipulihkan.

NPC dapat memilih dialog sesuai status quest: - Belum diterima. - Sedang
aktif. - Selesai.

### Dungeon

DungeonDoor menggunakan InventoryManager dan dungeon key. Transisi
menggunakan SceneManager dan spawn ID. Key dapat dikonfigurasi untuk
dikonsumsi atau tidak.

Dungeon room historis: - `scenes/dungeon/dungeon_room.tscn` - Spawn
`dungeon_entrance`. - Exit kembali ke outdoor pada spawn
`from_dungeon`. - Boss Gorgon. - Boss treasure chest.

### Boss Gorgon

BossEnemy mewarisi BaseEnemy. Nilai historis: - ID `boss_gorgon`. - HP
200. - Defense 4. - Speed 50. - Attack range 36. - Cooldown 1.2s. -
Damage 20. - Knockback 140. - EXP reward 500.

Phase 2 pada HP \<= 50%: - Speed 75. - Damage 30. - Cooldown 0.7s. -
Visual modulation merah. - `phase_changed(2)` dan `enraged`.

**Catatan:** implementasi yang direview pada commit tersebut terutama
mengubah statistik dan visual ketika enrage. Variasi attack pattern fase
2 perlu diverifikasi/ditambahkan bila belum ada.

### Quest UI

Fitur yang dilaporkan: - Tab Quest Aktif dan Quest Selesai. - Objective
checklist dan progress. - Reward preview. - Claim reward. - Toast
notification. - Shortcut `Q` melalui `quest_log`. - Tombol mobile Quest.

### Test Phase 6 yang dilaporkan

-   Unit: 93/93.
-   Runtime: 44/44.
-   Regression kumulatif: 708/708, 10 suites.

Angka ini adalah hasil yang dilaporkan Antigravity pada laporan commit.
Reviewer belum menjalankan Godot secara independen.

------------------------------------------------------------------------

# 7. Hasil Review Phase 6 --- WAJIB DITUNTASKAN

Pada review commit `8e1d9dd63d5669257ef13817939feaf9564e5d55`, ditemukan
tiga blocker utama dan beberapa temuan tambahan. Perbaikan ini harus
diselesaikan sebelum Phase 6 dinyatakan approved.

## 7.1 Critical: Duplicate Enemy Kill Progress

File terkait: - `scripts/enemy/base_enemy.gd` -
`scripts/autoload/event_bus.gd` - `scripts/systems/quest_manager.gd`

Temuan: `BaseEnemy._on_died()` memancarkan: - `enemy_defeated_at` -
`enemy_defeated`

QuestManager pada implementasi yang direview mendengarkan kedua event.
Satu kematian dapat dihitung dua kali.

Fallback deduplication menggunakan key berbasis enemy ID dan timestamp,
bukan identitas event yang stabil.

Perbaikan yang diminta: - Tentukan satu event kanonis untuk
QuestManager. - Pertahankan event lama hanya untuk kompatibilitas
consumer lain bila diperlukan. - Jangan menghitung satu kematian dari
kedua signal. - Gunakan enemy instance ID atau event ID stabil. - Cache
deduplication bounded. - Satu event dapat memajukan beberapa quest. -
Test harus memicu siklus kematian BaseEnemy sebenarnya dan memastikan
progress tepat satu.

## 7.2 Critical: Reward Transaction Tidak Atomic Saat Inventory Null

File: - `scripts/systems/quest_manager.gd` -
`scripts/systems/inventory_manager.gd`

Temuan: Jika InventoryManager tidak tersedia, reward item dapat dilewati
sementara EXP tetap diberikan dan quest berubah menjadi REWARD_CLAIMED.

Perbaikan: - Jika quest memiliki item reward, InventoryManager wajib
tersedia. - Validasi semua item, ID, quantity, max_stack, dan kapasitas
sebelum transaksi. - Periksa hasil setiap add operation. - Jika satu
item gagal, jangan berikan EXP. - Jangan ubah status menjadi
REWARD_CLAIMED. - Gunakan batch transaction/rollback yang benar-benar
aman. - Klaim ulang setelah kegagalan harus aman. - Tidak boleh ada
double reward setelah transaksi berhasil.

Test wajib: - InventoryManager null. - Inventory penuh. - Banyak jenis
reward. - Item invalid. - Kegagalan add_item. - Retry setelah gagal. -
Double claim setelah berhasil.

## 7.3 Critical: Dungeon Key Dikonsumsi Sebelum Transisi Terbukti Berhasil

File: - `scripts/objects/dungeon_door.gd` -
`scripts/autoload/scene_manager.gd`

Temuan: DungeonDoor memeriksa `ResourceLoader.exists()`, mengonsumsi
key, membuka pintu, kemudian memanggil SceneManager.
ResourceLoader.exists() tidak menjamin PackedScene valid dan API
SceneManager yang direview tidak memberikan hasil transisi yang dapat
digunakan untuk rollback.

Perbaikan: - Validasi PackedScene yang sebenarnya. - SceneManager harus
memberi hasil yang dapat diketahui pemanggil atau menyediakan transaksi
transisi yang aman. - Key tidak hilang bila scene invalid atau transisi
gagal. - Pintu tidak berubah unlocked sebelum transaksi berhasil. -
Input berulang tidak mengonsumsi key berkali-kali. - Spawn ID harus
benar. - Uji kegagalan transisi.

## 7.4 Medium: Shared Dialogue Resource Mutation

File: - `scripts/entities/npc.gd` - `scripts/resources/dialogue_data.gd`

Temuan: NPC diduga mengubah `DialogueData` shared `.tres` pada runtime,
misalnya menulis `quest_to_give` pada Resource yang dipakai bersama.

Perbaikan: - Jangan memutasi shared DialogueData. - Gunakan runtime
selection/context terpisah atau duplicate yang benar. - Pastikan quest
diberikan pada timing yang tepat dan hanya satu kali. - Audit
`quest_to_complete`; implementasikan secara konsisten atau
dokumentasikan sebagai deferred feature.

## 7.5 Medium: Boss Phase 2

Boss fase 2 pada commit yang direview terutama meningkatkan speed,
damage, cooldown, dan mengubah warna. Periksa apakah ada attack pattern
berbeda. Jika belum, tambahkan minimal satu variasi pola serangan fase 2
yang sesuai dengan combat architecture Phase 4.

## 7.6 Additional Tests

Wajib menambah: - Duplicate quest objective ID ditolak. - BaseEnemy
death hanya menambah satu kill progress. - Inventory null tidak
menyebabkan reward hilang. - Add item gagal tidak memberikan EXP. -
Dungeon transition gagal tidak mengonsumsi key. - DialogueData `.tres`
tidak berubah setelah NPC berinteraksi. - Boss phase 2 menggunakan
attack pattern berbeda.

Jangan menghapus test lama atau memalsukan hasil.

------------------------------------------------------------------------

# 8. Phase 6 Approval Gate

Phase 6 hanya dapat disetujui setelah:

1.  Duplicate kill progress diperbaiki.
2.  Reward transaction benar-benar atomic.
3.  Dungeon key aman ketika transisi gagal.
4.  Shared DialogueData tidak dimutasi.
5.  Boss phase 2 memenuhi perilaku yang dijanjikan atau batasannya
    didokumentasikan dengan jelas.
6.  Unit test dan runtime test baru lulus.
7.  Regression Phase 1--6 lulus.
8.  Dokumentasi dan roadmap sinkron.
9.  Known issues dicatat.

Status terakhir yang diketahui dari review: - Phase 1: APPROVED. - Phase
2: APPROVED. - Phase 3: APPROVED. - Phase 4: APPROVED. - Phase 5:
APPROVED. - Phase 6: PENDING CRITICAL FIXES. - Phase 7: BELUM BOLEH
DIMULAI.

------------------------------------------------------------------------

# 9. Rencana Pengembangan Berikutnya

## 9.1 Phase 6 Fixes

Prioritas pertama adalah menyelesaikan semua blocker di Bagian 7 dan
meminta review ulang.

## 9.2 Phase 7

Phase 7 belum dimulai. Nama/ruang lingkup yang pernah disebut dalam
roadmap historis adalah UI & Persistence, tetapi Antigravity harus
memeriksa roadmap aktual sebelum mengasumsikan scope final.

Kemungkinan area yang perlu dievaluasi saat Phase 7 benar-benar
dimulai: - Save/load system. - Persistent player state. -
Inventory/equipment persistence. - Quest progress persistence. - World
state persistence. - UI polish dan responsive layout. - Web/Android
platform verification.

Jangan mengimplementasikan Phase 7 tanpa instruksi pengguna dan tanpa
Phase 6 approval.

------------------------------------------------------------------------

# 10. Testing Strategy

## 10.1 Unit Test

Unit test harus memeriksa: - Validasi resource. - State transition. -
Data integrity. - Inventory invariants. - Damage/defense calculation. -
Loot probability. - Quest objective progress. - Reward transaction. -
Serialization/deserialization.

## 10.2 Runtime Test

Runtime test harus menggunakan scene/Node/physics frame ketika perilaku
membutuhkan: - Physics overlap. - Collision. - Knockback. - Enemy AI. -
Player state transition. - Interaction. - Scene transition. - Dialogue
input lock. - Boss lifecycle.

Jangan mengganti runtime test dengan hanya memeriksa property atau
keberadaan node.

## 10.3 Regression Test

Setiap perubahan fase harus menjalankan seluruh suite sebelumnya. Jangan
hanya menjalankan test fase terbaru.

Angka historis terakhir yang dilaporkan: - Phase 1: 45. - Phase 2: 73. -
Phase 3 Unit: 91. - Phase 3 Runtime: 78. - Phase 4 Unit: 97. - Phase 4
Runtime: 47. - Phase 5 Unit: 182. - Phase 5 Runtime: 58. - Phase 6 Unit:
93. - Phase 6 Runtime: 44. - Total yang dilaporkan: 708 assertions.

Jumlah tersebut merupakan baseline laporan historis, bukan target yang
harus dipertahankan secara artifisial. Jika test ditambah, total
assertion wajar meningkat.

## 10.4 Test Reporting

Laporan test wajib menyebut: - Command yang benar-benar dijalankan. -
Versi Godot. - Test suite. - Passed/failed. - Error dan warning. - Test
yang tidak bisa dijalankan. - Apakah pengujian headless atau pada
perangkat nyata.

------------------------------------------------------------------------

# 11. Dokumentasi yang Harus Dijaga

Periksa dan perbarui file yang benar-benar ada pada repository: -
`docs/development/roadmap.md` -
`docs/architecture/technical-architecture.md` -
`docs/decisions/technical-decisions.md` - `docs/reports/` -
`README.md` - Dokumentasi art/pipeline terkait.

Jangan mengarang nama/path file. Periksa tree repository terlebih
dahulu.

Setiap keputusan arsitektur penting dicatat sebagai ADR: - Context. -
Decision. - Alternatives. - Consequences. - Status.

Roadmap harus membedakan: - Planned. - In Progress. - Implemented. -
Tested. - Approved. - Deferred.

------------------------------------------------------------------------

# 12. Prinsip Kualitas Gameplay

-   Combat harus terasa responsif.
-   Knockback tidak boleh mencemari velocity normal.
-   I-frames harus konsisten.
-   Death event hanya satu kali.
-   Loot tidak boleh duplikat.
-   Inventory tidak boleh kehilangan item.
-   Equipment harus sinkron dengan stat dan visual.
-   Quest progress harus idempotent.
-   Reward tidak boleh hilang atau diklaim dua kali.
-   Dialogue harus memulihkan kontrol pemain.
-   Dungeon key tidak boleh hilang akibat transisi gagal.
-   Boss phase harus benar-benar mengubah pengalaman pertarungan.
-   UI tidak boleh mengunci gameplay secara tidak sengaja.
-   Semua sistem harus mempertimbangkan desktop dan mobile.

------------------------------------------------------------------------

# 13. Batasan dan Hal yang Belum Terverifikasi

Hal berikut tidak boleh diklaim sudah selesai tanpa bukti baru: - Uji
fisik Android. - Uji browser Web export. - Validasi performa pada
perangkat target. - Pengujian save/load lengkap. - Multiplayer. - Semua
asset final dan animasi final. - Semua level/dungeon final. - Semua
combat pattern final. - Semua scene transition failure path. - Semua
fitur accessibility/responsive UI.

Test headless bukan pengganti pengujian pada perangkat fisik.

------------------------------------------------------------------------

# 14. Format Laporan Implementasi Antigravity

Setelah menyelesaikan tugas, laporkan:

## A. Summary

-   Tujuan.
-   Hasil utama.
-   Status.

## B. Repository State

-   Branch.
-   Commit sebelum perubahan.
-   Commit sesudah perubahan.
-   Working tree status.

## C. Files Changed

-   File baru.
-   File dimodifikasi.
-   File dihapus (dengan alasan).

## D. Architecture

-   Alur data/event.
-   Dependency.
-   API baru/diubah.
-   Compatibility.

## E. Testing

-   Command.
-   Versi Godot.
-   Unit tests.
-   Runtime tests.
-   Regression tests.
-   Passed/failed.
-   Test belum dijalankan.

## F. Known Issues

-   Bug tersisa.
-   Technical debt.
-   Platform limitations.
-   Deferred work.

## G. Git

-   Commit hash.
-   Commit message.
-   Branch.
-   Push status.

Jangan menyatakan "100% selesai" tanpa menyebut batasan dan bukti
pengujian.

------------------------------------------------------------------------

# 15. Instruksi Pembuka untuk Antigravity

Gunakan dokumen ini sebagai master context proyek Petualang Untidar.

**Tugas pertama bukan langsung coding.**

1.  Baca dokumen ini sampai selesai.
2.  Audit repository GitHub aktual dan commit terbaru.
3.  Bandingkan kondisi kode dengan status fase pada dokumen.
4.  Identifikasi perbedaan antara dokumentasi dan implementasi.
5.  Laporkan status aktual setiap fase.
6.  Prioritaskan Phase 6 critical fixes yang tercantum pada Bagian 7.
7.  Jangan mulai Phase 7.
8.  Jangan commit atau push tanpa izin eksplisit pengguna.

Saat mengerjakan fix Phase 6: - Jangan membuat ulang sistem. - Jangan
menghapus fitur Phase 1--5. - Buat perubahan sekecil mungkin tetapi
benar secara arsitektur. - Tambahkan regression test untuk root cause,
bukan hanya gejala. - Jalankan seluruh test. - Perbarui dokumentasi
berdasarkan hasil aktual.

**Prinsip utama proyek: correctness \> architecture integrity \>
backward compatibility \> maintainability \> feature quantity.**

------------------------------------------------------------------------

# 16. Referensi Repository

-   GitHub: https://github.com/RestuWibisonoo/Petualang-Untidar
-   Phase 6 implementation commit yang pernah direview:
    https://github.com/RestuWibisonoo/Petualang-Untidar/commit/8e1d9dd63d5669257ef13817939feaf9564e5d55
-   Phase 5 final fix commit yang pernah direview:
    https://github.com/RestuWibisonoo/Petualang-Untidar/commit/9a51034347afdb9d000cc43df848e4e1fdfc7102

**Akhir dokumen.**
