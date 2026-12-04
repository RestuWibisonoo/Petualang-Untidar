# Development Roadmap: Petualang Untidar

- **Dokumen:** Peta Jalan Pengembangan Proyek
- **Target Engine:** Godot Engine 4.7.2
- **Arsitektur:** 2D Top-Down Pixel Art Action RPG
- **Status Roadmap:** ACTIVE
- **Terakhir Diperbarui:** 2026-12-04

---

## Ringkasan Status Fase Pengembangan

| Fase | Nama Fase | Status | Estimasi Urutan |
| :---: | :--- | :---: | :---: |
| **Phase 1** | Project Foundation | **APPROVED** | 1 |
| **Phase 2** | Character Foundation | **APPROVED** | 2 |
| **Phase 3** | World & Exploration | **APPROVED** | 3 |
| **Phase 4** | Combat System | **APPROVED** | 4 |
| **Phase 5** | Loot & Progression | **APPROVED** | 5 |
| **Phase 6** | Quest & Dungeon | **APPROVED** | 6 |
| **Phase 7** | UI & Persistence | **APPROVED** | 7 |
| **Phase 8** | Deployment & Optimization | **TESTED (Pending Device QA)** | 8 (Ready for Art & Device QA) |

---

## Phase 1: Project Foundation

* **Tujuan:** Membangun fondasi engine, konfigurasi pixel-perfect, sistem input cross-platform, struktur direktori terstandarisasi, dan Autoload manajer inti.
* **Status Pekerjaan:** **COMPLETED** (Tervalidasi via automated test suite, 45/45 assertions pass)
* **Dependencies:** Tidak ada.
* **Daftar Pekerjaan:**
  1. Standarisasi `project.godot`:
     - Resolusi dasar `640x360`, mode `viewport`, aspect `keep`.
     - Pixel snapping: `snap_2d_transforms_to_pixel` & `snap_2d_vertices_to_pixel`.
     - Texture filtering: `Nearest` (`default_texture_filter=0`).
     - Konfigurasi Input Action mapping lengkap (8 arah, aksi, interaksi, pause).
  2. Pembuatan struktur direktori proyek lengkap (`assets/`, `scenes/`, `scripts/`, `resources/`, `docs/`, `tests/`).
  3. Pembuatan Autoload inti dengan interface dasar:
     - `EventBus.gd`
     - `GameManager.gd`
     - `AudioManager.gd`
     - `SceneManager.gd`
  4. Pembuatan base framework:
     - `State.gd` dan `StateMachine.gd`
     - `HealthComponent.gd`
     - `VelocityComponent.gd`
     - `HitboxComponent.gd` dan `HurtboxComponent.gd`
* **Expected Deliverables:**
  - File `project.godot` yang telah dikonfigurasi pixel-perfect.
  - Struktur folder bersih di `scenes/`, `scripts/`, `resources/`, dan `assets/`.
  - Autoload terdaftar dan aktif di scene tree.
  - Komponen inti siap pakai.
* **Acceptance Criteria:**
  - Game dapat dijalankan (`F5`) tanpa error script atau missing reference.
  - Input event mendeteksi tombol keyboard, game controller, dan event sentuh.
  - Tekstur pixel art yang diimpor tidak mengalami blur atau distorsi pixel saat window di-resize.

---

## Phase 2: Character Foundation

* **Tujuan:** Mengimplementasikan pergerakan 8 arah pemain yang responsif, visual controller modular (tubuh, rambut, pakaian, senjata), serta kontrol sentuh (Virtual Joystick).
* **Status Pekerjaan:** **COMPLETED** (Tervalidasi via automated test suite, 73/73 assertions pass)
* **Dependencies:** Phase 1 (Project Foundation & Core Components).
* **Daftar Pekerjaan:**
  1. Implementasi entity `player.tscn` dan `player.gd` berbasis `CharacterBody2D`.
  2. Implementasi FSM Player: `PlayerIdleState`, `PlayerMoveState`, `PlayerRollState`.
  3. Pembangunan `ModularVisuals` (10 layer sprite tersinkronisasi) dengan 1 master `AnimationPlayer`.
  4. Logika mapping vektor input 8 arah ke nama animasi (`down`, `down_right`, `right`, dll.).
  5. Pembuatan komponen `VirtualJoystick.tscn` (dynamic floating touch joystick) untuk Web & Android.
  6. Integrasi `Camera2D` dengan batas viewport dan smoothing.
* **Expected Deliverables:**
  - Karakter pemain dapat bergerak ke 8 arah secara halus di keyboard dan layar sentuh.
  - Visual pemain dapat mengganti layer baju/rambut/senjata secara runtime tanpa bug visual.
  - Roll/Dash state berfungsi dengan i-frames awal.
* **Acceptance Criteria:**
  - Tidak ada frame tearing antar layer saat karakter berjalan ke segala arah.
  - Virtual joystick otomatis muncul saat sentuhan layar terdeteksi dan tidak mengganggu area tombol aksi.

---

## Phase 3: World & Exploration

* **Tujuan:** Membangun pipeline level dengan `TileMapLayer`, pengelompokan Y-Sort, pintu gerbang/transisi level, dan sistem interaksi objek lingkungan.
* **Status Pekerjaan:** **COMPLETED** (Tervalidasi via automated test suites: Unit 91/91 PASS, Runtime 78/78 PASS; Total proyek 287/287 assertions PASS tanpa galat)
* **Testing Coverage Breakdown:**
  1. **Automated Unit & Component Tests (`tests/test_phase_3.gd`):** 91 assertions pass (struktur node, bitmask layer, interactable queue, panel dialog modal, input keyboard/touch, routing spawn, spawn ID guard pada transisi ditolak).
  2. **Runtime Integration & Physics Tests (`tests/runtime_validation_phase_3.gd`):** 78 assertions pass (multi-frame `move_and_slide()` collision, corner sliding, recursive Y-sort chain & footprint math, siklus produksi `SceneManager.change_scene_with_spawn()`, pencegahan race condition spawn ID pada pemanggilan ganda dan path tidak valid, pembersihan spawn ID, pencegahan duplikasi instans).
  3. **Manual Visual Tests:** Verifikasi rendering karakter di balik kanopi pohon, di depan batang pohon, di bawah `OverheadLayer`, kelancaran transisi fade, dan keterbacaan teks modal.
  4. **Android Physical-Device Tests:** **PENDING** (Emulasi sensor landscape & sentuh terverifikasi; pengujian hardware fisik smartphone dijadwalkan pada Phase 8).
* **Dependencies:** Phase 1, Phase 2.
* **Daftar Pekerjaan:**
  1. Setup arsitektur level menggunakan `TileMapLayer` bertingkat (GroundLayer, WallDecorationLayer, YSortEntities [SolidObjectsLayer, Player, Interactables], OverheadLayer, WorldBoundaries).
  2. Pengaturan Y-Sort layer pada semua entitas dinamis (pemain, NPC, objek pohon/peti/papan) dengan anchor pivot di alas/kaki.
  3. Pembuatan `InteractionComponent` dan `Interactable` (Area2D layer 8) untuk peti, pintu, papan pengumuman.
  4. Pembuatan `Door` yang terhubung ke `SceneManager.change_scene_with_spawn` untuk perpindahan map/ruangan dengan spawn point.
  5. Setup test level prototype kampus Untidar (`outdoor_test.tscn`, `building_test.tscn`, dan integrasi `main.tscn`).
* **Expected Deliverables:**
  - Template level fungsional dengan tabrakan dinding dan sorting kedalaman yang presisi.
  - Pemain dapat berinteraksi dengan objek dunia via tombol `E` / Touch Interact.
  - Transisi antar level berjalan mulus dengan efek fade-in/fade-out dan penempatan spawn point yang akurat.
* **Acceptance Criteria:**
  - Karakter dapat berjalan di depan dan di belakang pohon/bangunan dengan kedalaman visual yang benar.
  - Pemain tidak tembus dinding atau terjepit di sudut sempit.
  - Objek interaktif menampilkan prompt teks kontekstual dan tombol sentuh bereaksi secara instan.

---

## Phase 4: Combat System

* **Tujuan:** Membangun sistem pertarungan top-down real-time: serangan jarak dekat/jauh, kalkulasi damage/defense, knockback, efek flash darah, dan AI dasar musuh.
* **Status Pekerjaan:** **COMPLETED** (Tervalidasi via automated unit suite 97/97 assertions dan runtime physics suite 47/47 assertions, 100% PASS)
* **Dependencies:** Phase 2 (Character FSM), Phase 3 (World).
* **Daftar Pekerjaan Selesai:**
  1. State `PlayerAttackState` dengan sistem 2-stage combo, timing window (Startup 0.08s, Active 0.12s, Recovery 0.10s), input buffering, dan orientasi hitbox 8 arah.
  2. Matriks 8-layer collision dan faction filtering (`HitboxComponent` & `HurtboxComponent` enum `Faction { PLAYER, ENEMY, NEUTRAL }`):
     - Layer 1: World / Obstacles
     - Layer 2: Player Body (2) [Mask: 17 = 1|16]
     - Layer 3: Player Hurtbox (4) [Mask: 64 = Enemy Hitbox]
     - Layer 4: Player Hitbox (8) [Mask: 32 = Enemy Hurtbox]
     - Layer 5: Enemy Body (16) [Mask: 19 = 1|2|16]
     - Layer 6: Enemy Hurtbox (32) [Mask: 8 = Player Hitbox]
     - Layer 7: Enemy Hitbox (64) [Mask: 4 = Player Hurtbox]
     - Layer 8: Interactables (128)
  3. Pembuatan `scenes/enemy/base_enemy.tscn` & `scripts/enemy/base_enemy.gd` dengan FSM: `EnemyIdleState`, `EnemyChaseState`, `EnemyAttackState`, `EnemyHurtState`.
  4. Sistem reaksi terkena serang: Red Flash tween, knockback physics integratif pada `VelocityComponent` & `move_and_slide()` (zero wall clipping), dan floating combat text via `EventBus.show_floating_text`.
  5. Sinyal kematian single-emission (`EventBus.enemy_defeated`), fade feedback, dan pembersihan aman entitas musuh (`queue_free`).
  6. Pembuatan test arena `scenes/world/combat_arena.tscn` & `scripts/world/combat_arena.gd` terhubung door transition dua arah dengan `outdoor_test.tscn`.
  7. Post-Implementation Audit Fix: Isolasi vektor knockback pada `VelocityComponent` (bebas pencemaran velocity normal pasca collision), integrasi delta fisika di seluruh state, dan penambahan `PlayerHurtState`.
* **Verified Deliverables & Acceptance Criteria:**
  - Pemain dapat menyerang ke 8 arah hadap karakter dengan combo 2 tahap (Stage 1: 15 dmg, 120 kb; Stage 2: 25 dmg, 200 kb).
  - Musuh mendeteksi dan mengejar pemain saat masuk radius aggro (120 px) serta melancarkan serangan telegraphed saat dalam jangkauan (24 px).
  - Friendly fire diblokir oleh collision mask dan filtering faksi.
  - Invulnerability frames (i-frames 0.2s) pada `HurtboxComponent` mencegah damage beruntun instan (anti multi-tick).
  - Knockback tidak menyebabkan clipping atau menembus dinding batas.

---

## Phase 5: Loot & Progression

* **Tujuan:** Mengembangkan sistem inventaris, equipment, drop loot berbobot persentase, dan peningkatan status karakter berbasis resource.
* **Status Pekerjaan:** **COMPLETED** (Tervalidasi via automated unit suite 182/182 assertions dan runtime physics suite 58/58 assertions, 100% PASS)
* **Dependencies:** Phase 4 (Combat System), Phase 1 (Data Resources).
* **Daftar Pekerjaan Selesai:**
  1. Implementasi Resource `ItemData` dan turunan `EquipmentData` (4 slot terdedikasi: `WEAPON`, `HEAD`, `BODY`, `ACCESSORY`) dengan rarity, stacking, dan icon pixel-art terdedikasi.
  2. Sistem `InventoryManager` terpusat: kapasitas 20 slot, validator status terpusat `validate_item_state()`, penolakan mutasi invalid tanpa duplikasi/kehilangan item, stack merging otomatis, penanganan kapasitas parsial, dan mutasi atomik resmi (`replace_slot_item`, `set_slot`, `clear_slot`).
  3. Sistem `EquipmentManager` dengan pertukaran atomic (in-place inventory swap), penolakan aman saat inventaris penuh, pembersihan visual layer sprite saat unequip/resync (`ModularVisuals.set_layer_texture(layer, null)`), dan sinkronisasi atribut karakter.
  4. Komponen `CharacterStats`: perhitungan dinamis Base Stats + Equipment Bonuses + Allocated Stat Points, kurva EXP progresif $\text{int}(100 \times \text{level}^{1.4})$, otoritas HP tempur terpusat di `HealthComponent` dengan sinkronisasi dua arah bebas recursive loop, pembatasan Max HP, dan pencegahan auto-heal saat equip armor.
  5. Sistem EXP dan Leveling: penambahan EXP saat musuh dikalahkan, level up otomatis (multi-level overflow), formula ambang level adaptif, dan alokasi poin status (+HP, +ATK, +DEF).
  6. Sistem `LootTable` dan `LootDropEntry`: evaluasi probabilitas drop independen ($< \text{drop\_chance}$, 0.0 never drops, 1.0 always drops) dan weighted raffle selection dengan RNG terinjeksi untuk uji deterministik, serta validasi invariant `is_valid()`.
  7. Komponen `LootSpawner` dan scene `WorldItem`: animasi floating bobbing, pickup fisik otomatis & interaksi tombol E, proteksi pengambilan ganda (single-pickup lock), penolakan aman saat inventaris penuh, dan pengambilan parsial.
  8. Antarmuka Pengguna `InventoryUI`: panel grid 20 slot, detail barang terpilih, tombol aksi pasang/gunakan/buang, tampilan 4 slot perlengkapan, sinkronisasi pemulihan potion 30 HP ke `HealthComponent` & `CharacterStats`, EXP bar, display status tempur, tombol alokasi stat point, kompatibel 640x360, serta integrasi tombol sentuh mobile `%InventoryButton`.
* **Verified Deliverables & Acceptance Criteria:**
  - Item dapat dijatuhkan dari musuh yang mati dan dipungut masuk ke inventaris secara mulus.
  - Memasang senjata atau zirah secara langsung dan akurat meningkatkan nilai serang/tahan di hitboxes dan kalkulasi damage pertempuran nyata.
  - Tidak ada duplikasi atau kehilangan item pada seluruh skenario pemindahan, pertukaran, maupun operasi gagal karena inventaris penuh.
  - Potion menyembuhkan HP secara sinkron antara `HealthComponent` dan `CharacterStats` tanpa melebihi Max Health dan tanpa auto-heal saat equip armor.
  - Seluruh sistem lulus uji regresi 671/671 assertions pada 8 test suites (100% PASS).

---

## Phase 6: Quest & Dungeon

* **Tujuan:** Mengintegrasikan sistem alur cerita petualangan, dialog NPC bercabang, pelacakan tugas (quest log), kunci dungeon, dan pertempuran boss dua fase.
* **Status Pekerjaan:** **APPROVED** (Tervalidasi via automated headless unit suite 149/149 assertions dan runtime physics suite 64/64 assertions; Total regresi Phase 1–6: 884/884 assertions PASS, 0 failures; seluruh Approval Gate Phase 6 terpenuhi; uji fisik Android & Web export dijadwalkan di Phase 8)
* **Dependencies:** Phase 3 (World), Phase 4 (Combat), Phase 5 (Loot & Progression).
* **Daftar Pekerjaan Selesai (termasuk Post-Review Fixes 2026-12-04):**
  1. Resource Data-Driven `QuestObjectiveData` & `QuestData` (tipe objektif: `KILL_ENEMY`, `COLLECT_ITEM`, `TALK_TO_NPC`), chaining prerequisite quest, validasi invarian `is_valid()` yang menolak duplikasi `objective_id`, serta penolakan registrasi quest tidak valid di `QuestManager.register_quest()`.
  2. Runtime State Decoupled `QuestRuntimeState` (status: `NOT_STARTED`, `ACTIVE`, `COMPLETED`, `REWARD_CLAIMED`), progress clamping otomatis, dan serialisasi save/load dictionary.
  3. Sistem `QuestManager` terpusat: event-driven via satu event kanonis `EventBus.enemy_defeated_at` (tidak lagi double-count dari `enemy_defeated`), cache deduplikasi bounded (`MAX_PROCESSED_ENEMY_CACHE = 256`) berbasis `enemy_instance_id`, serta klaim hadiah atomik penuh melalui `InventoryManager.can_add_items_batch()` & `add_items_atomic()` dengan rollback penuh saat gagal, penolakan saat `InventoryManager`/`CharacterStats` null atau item invalid, dan bebas side-effect event saat rollback.
  4. Sistem Dialog & NPC: Resource `DialogueData` dijaga immutable saat runtime; entitas `NPC` memilih dialog stateful dan mengirim `quest_to_give`/`quest_to_complete` melalui konteks runtime `DialogueUI.open_dialogue(...)` tanpa memutasi `.tres`; `DialogueUI` (Layer 25) mengunci kendali pemain saat dialog, memulihkannya saat tutup, menerima quest sekali secara idempoten, dan memvalidasi `quest_to_complete` hanya jika seluruh objektif terpenuhi.
  5. Sistem Kunci & Pintu Dungeon: Resource `dungeon_key.tres`, validasi `PackedScene` aktual pada `SceneManager.validate_scene_path()`, penanganan `Error` dari `change_scene_to_packed()` dengan callback transaksional `on_committed`/`on_failed`, dan `DungeonDoor` yang hanya mengonsumsi kunci & membuka pintu setelah `SceneManager` mengonfirmasi transisi berhasil (kunci tetap utuh bila scene invalid/gagal, spam input dicegah).
  6. Boss Encounter 2-Fase: `BossEnemy` (`boss_gorgon`, 200 HP, 20 ATK, 4 DEF) dengan `BossAttackState` terdedikasi — Fase 1 menggunakan `SINGLE_STRIKE` standar; Fase 2 (Enrage pada HP $\le 50\%$: speed 75, damage 30, cooldown 0.7s, aura merah) beralih ke pola serangan berbeda `ENRAGE_LUNGE_SLAM` (dash-lunge fisika aman via `move_and_slide()` diikuti shockwave slam 360° radius 28 px, 35 damage, 200 knockback), memancarkan sinyal `enraged`, `phase_changed(2)`, `attack_pattern_started`, dan `slam_shockwave_triggered`.
  7. Antarmuka Pengguna `QuestUI`: CanvasLayer 24, tab Quest Aktif & Selesai, checklist objektif sinkron dengan `EventBus.quest_progress_updated`, preview hadiah aman berbasis Dictionary `get()`, tombol klaim hadiah atomik, toast notification, shortcut `Q` (`quest_log`), dan tombol sentuh `%QuestButton`.
* **Verified Deliverables & Acceptance Criteria:**
  - Kematian `BaseEnemy` aktual menambah progres kill tepat 1 kali (termasuk memajukan beberapa quest aktif secara bersamaan tanpa duplikasi).
  - Hadiah quest benar-benar atomik pada seluruh skenario: `InventoryManager` null, tas penuh, multi-item batch, item invalid, kegagalan `add_item` mid-batch dengan rollback penuh, retry aman, dan penolakan double-claim.
  - Kunci dungeon tidak hilang dan pintu tetap terkunci apabila scene tidak valid (termasuk file non-`PackedScene`) atau `SceneManager` gagal berpindah scene; input berulang hanya mengonsumsi 1 kunci saat transisi valid.
  - Resource `DialogueData` tidak dimutasi saat interaksi NPC; input pemain terkunci selama dialog dan pulih setelah dialog ditutup.
  - Boss Gorgon menggunakan pola serangan Fase 2 `ENRAGE_LUNGE_SLAM` yang berbeda secara perilaku dan fisika dari Fase 1 `SINGLE_STRIKE`.
  - Seluruh 10 test suite headless (Phase 1–6) lulus **884/884 assertions** tanpa kegagalan (unit Phase 6: 149/149, runtime Phase 6: 64/64).
  - **Batasan Belum Terverifikasi:** Uji perangkat fisik Android, uji browser Web export, dan verifikasi visual manual akhir masih pending (dijadwalkan sesuai roadmap).

---

## Phase 7: UI & Persistence

* **Tujuan:** Merancang antarmuka pengguna lengkap (Gameplay HUD, Menu Utama, Menu Pause, Pengaturan Audio, Layar Game Over) dan sistem penyimpanan data (Save/Load JSON ber-checksum, cadangan Web Base64, serta persistensi state antar-scene).
* **Status Pekerjaan:** **APPROVED** (Tervalidasi via automated headless unit suite 74/74 assertions dan runtime simulation suite 53/53 assertions; Total regresi Phase 1–7: 1,011/1,011 assertions PASS pada 12 suites, 0 failures; uji fisik Android & browser Web export dijadwalkan pada Phase 8)
* **Dependencies:** Phase 1 s/d Phase 6.
* **Daftar Pekerjaan Selesai:**
  1. Implementasi Autoload `DataManager` (`scripts/autoload/data_manager.gd`):
     - Serialisasi & deserialisasi penuh ke `user://savegame.json` mencakup scene aktif, koordinat & arah hadap pemain, HP, Stamina, Level/EXP/Stat Points, Inventory, Equipment (+ sinkronisasi `ModularVisuals`), Quest state, World flags (peti terbuka, pintu dungeon terbuka, boss terkalahkan), dan pengaturan Audio.
     - Validasi integritas SHA-256 pada payload JSON terkanonikalisasi (tahan terhadap normalisasi int/float parser JSON dan menolak file korup/dimanipulasi).
     - Cadangan manual teks **Base64** (`export_save_base64` / `decode_save_base64` / `import_save_base64`) untuk pemain Web browser.
     - Persistensi sesi lintas-scene (`capture_session_state` / `consume_pending_state_for_world`) saat pemain berpindah lewat `Door` atau `DungeonDoor`, serta pemulihan koordinat presisi saat memuat save (`load_and_transition`).
     - Penyimpanan preferensi volume Master/BGM/SFX pada `user://settings.json` terhubung dengan `AudioManager`.
  2. Sistem Stamina, Quickslot Potion & Alur Kematian Pemain pada `Player`:
     - Stamina (max 100, biaya roll 20, regenerasi 25/s) tersinkron ke `EventBus.player_stamina_changed`.
     - Quickslot Potion (`use_quickslot_potion()`) dan pemakaian potion di `InventoryUI` menolak pemakaian sia-sia ketika HP sudah penuh.
     - Kematian pemain (`HealthComponent.died`) memicu `EventBus.player_died`, mengunci input, dan mengalihkan state ke `GameState.GAME_OVER`.
  3. Pembuatan `GameplayHUD` (Layer 12) + `MinimapWidget`:
     - Bar HP, Bar Stamina, Badge Level + Bar EXP real-time, tombol Quickslot Potion (`[K]` / tap) dengan penghitung stok, tombol Pause ramah sentuh, radar minimap toggleable (`[M]`), dan padding safe-area mobile (`DisplayServer.get_display_cutouts()`).
  4. Pembuatan Stack Menu Modal (`PROCESS_MODE_ALWAYS`, responsif 640×360 desktop & touch):
     - `PauseMenuUI` (Layer 28): Resume, Save, Load, panel Web Base64 Export/Import, Settings, Main Menu.
     - `SettingsMenuUI` (Layer 29): Slider Master, BGM, dan SFX dengan persistensi otomatis.
     - `GameOverUI` (Layer 30): Muat Save Terakhir, Ulangi Area, dan Menu Utama.
     - `MainMenuUI` (Layer 31): Mulai Baru, Lanjutkan Petualangan, Pengaturan Audio, dengan input lock aman di `MainScene`.
* **Verified Deliverables & Acceptance Criteria:**
  - Data HP, stamina, koordinat, level/EXP, equipment, inventaris, quest aktif, dan status peti/pintu kembali persis seperti saat disimpan maupun saat berpindah ruangan.
  - File save yang rusak atau kode Base64 yang dimanipulasi ditolak aman tanpa merusak state berjalan.
  - Seluruh 12 test suite headless (Phase 1–7) lulus **1,011/1,011 assertions** (0 failures).

---

## Phase 8: Deployment & Optimization

* **Tujuan:** Melakukan optimasi memori/sinyal, pengamanan lifecycle Web & Android, konfigurasi export Web dan Android, serta verifikasi paket rilis.
* **Status Pekerjaan:** **TESTED (Pending Device & Export-Template QA)** (Tervalidasi via automated unit suite 44/44 assertions, runtime benchmark suite 13/13 assertions, dan CLI `--export-pack "Web"` 427 KB; Total regresi Phase 1–8: **1,068/1,068 assertions PASS** pada 14 suites; uji fisik Android & browser Web penuh menunggu instalasi Export Templates 4.7.2 & perangkat fisik)
* **Dependencies:** Phase 1 s/d Phase 7.
* **Daftar Pekerjaan Selesai:**
  1. Konfigurasi `export_presets.cfg` lengkap untuk 3 target:
     - **Web (HTML5/WebGL 2.0):** `variant/thread_support=false` (kompatibel itch.io/GitHub Pages/server kampus tanpa COOP/COEP), canvas responsif (`canvas_resize_policy=2`), PWA aktif, dan `exclude_filter` membuang `tests/*` & `docs/*`. Terverifikasi via `godot --headless --export-pack "Web"` menghasilkan paket `.pck` **427 KB**.
     - **Android (APK)** & **Android (AAB):** `com.untidar.petualanguntidar`, `arm64-v8a` + `armeabi-v7a`, `min_sdk=24`, `target_sdk=35`, immersive landscape mode, tanpa hardcoded keystore secret.
  2. Optimasi Platform & Lifecycle:
     - `GameManager`: Pembatasan `Engine.max_fps = 60` pada mobile (`configure_platform_performance`) dan auto-pause aman saat `NOTIFICATION_APPLICATION_PAUSED` (panggilan telepon / background), `NOTIFICATION_WM_GO_BACK_REQUEST`, dan `NOTIFICATION_APPLICATION_FOCUS_OUT`.
     - `AudioManager`: Auto-unlock konteks audio Web/Mobile otomatis pada input sentuh/klik/keyboard pertama (`_input` → `unlock_audio()`).
     - `InventoryUI`: Eliminasi kebocoran koneksi sinyal lambda anonim berulang saat panel dibuka/tutup berkali-kali.
     - `project.godot` & `.gitignore`: Aktivasi kompresi tekstur VRAM `import_etc2_astc=true` serta proteksi `.gitignore` untuk `builds/`, `*.apk`, `*.aab`, `*.keystore`, dan `*.jks`.
  3. Utilitas Profiling & Build:
     - `RuntimeProfiler` (`scripts/core/runtime_profiler.gd`) untuk memantau memori statis, node/orphan count, dan draw calls terhadap budget mobile/Web.
     - Skrip build `scripts/tools/build_release.sh` dan panduan rilis `docs/deployment/export-and-release-guide.md`.
* **Pending Manual QA (Belum Boleh Diklaim Selesai Tanpa Perangkat Nyata):**
  - Unduh Export Templates Godot 4.7.2 untuk menghasilkan binary `.html/.wasm` dan `.apk/.aab` final.
  - Uji performa 60 FPS, kontrol sentuh, dan pause panggilan telepon pada perangkat fisik Android mid-range.
  - Uji muat WebGL (< 10 detik) dan IndexedDB/Base64 save di browser Web nyata.

