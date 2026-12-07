# Petualang Untidar

**Petualang Untidar** adalah game **2D Top-Down Action-RPG Pixel Art** bertema petualangan fantasi di lingkungan **Kampus Tuguran Universitas Tidar (UNTIDAR)**, Magelang. Jelajahi 14 gedung ikonik kampus dan 6 interior interaktif, nikmati kuliner buff khas Magelang di Kantin, simpan harta di Brankas Bank, berburu monster di alam terbuka Lembah & Hutan Tidar, tempa senjata di Bengkel Fakultas Teknik, hingga menaklukkan Labirin Bawah Tanah & Boss Gorgon!

---

## Spesifikasi Teknis
- **Game Engine:** Godot Engine `4.7.2`
- **Bahasa Pemrograman:** GDScript 2.0 (Strict Typing)
- **Renderer:** `GL Compatibility` (OpenGL ES 3.0 / WebGL 2.0, optimal 60 FPS di Web & Android)
- **Resolusi & Visual:** `640×360` pixel-crisp (`Nearest` texture filter, Y-Sort depth sorting, auto-transparency `OcclusionFader`)
- **Target Platform:** Web (HTML5/Wasm), Android (APK/AAB), Desktop (macOS/Windows/Linux)
- **Karakter:** Modular Character Rig 10-layer dengan kustomisasi nama, kulit, rambut, dan seragam/almamater secara *real-time* (`modular_recolor.gdshader`)

---

## Dunia & 14+ Zona Eksplorasi

| Zona / Map | Deskripsi |
|---|---|
| **Kampus Tuguran UNTIDAR** | Hub utama berdasar denah asli: 14 gedung kampus, Halte Bus Fast Travel, Bengkel FT, Pos Satpam, lapangan, taman, serta pintu masuk ke 6 interior kampus, Dojo, Lembah Tidar, dan Zona Dungeon. |
| **GKU dr. H. R. Suparsono** | Interior aula kuliah umum dengan papan informasi, Dr. Hendra, dan peti rahasia. |
| **Rektorat — Ruang Guild** | Markas Guild Petualang UNTIDAR: resepsionis Luna, Papan Misi & Peringkat Guild (E–S), **Cermin Gaya** (kustomisasi karakter), dan **Lemari Trofi & Pencapaian**. |
| **Perpustakaan UNTIDAR** | Interior ruang baca & **Arsip Bestiary** hidup yang mencatat monster yang telah dikalahkan beserta tips tempurnya. |
| **Kantin Kampus (Tavern)** | Interior kantin hangat bernuansa *tavern*: **Mbak Sari** (Toko + Quest *Resep Spesial Kantin*), **Pak Jono** (Kuliner Buff Magelang: *Kupat Tahu Magelang*, *Es Kopi Susu Kampus*, *Nasi Rames Komplit*), papan menu, & mahasiswa pembawa rumor petualangan. |
| **Bank Kampus (Brankas 20 Slot)** | Interior loket teller **Mbak Dewi**, ATM indoor, dan **Brankas Penyimpanan 20 Slot** persisten untuk menyimpan kelebihan equipment, bahan tempa, dan bekal makanan. |
| **Masjid Kampus (Sanctuary)** | Ruang ibadah & peristirahatan tenang dengan saf karpet hijau, Mihrab berpendar, **Ustadz Hasan**, serta **Shrine Pemulihan** (100% HP & Stamina + Auto-Save + segar kembali ke pagi). |
| **Arena Training (Dojo) & Arena Tempur** | Zona latihan aman dekat gerbang utama serta Arena Tempur lengkap dengan **Mode Tantangan 3 Gelombang (*Wave Survival Trial*)** yang dapat diulang untuk farming Koin, EXP, dan Guild Points. |
| **Lembah & Hutan Tidar** | Peta **Open-World** di timur-selatan kampus untuk eksplorasi bebas & berburu Slime, Slime Peludah, dan **Babi Hutan Tidar** (`WildCharger`), dilengkapi sungai berjembatan, kemah pedagang pengembara Bima, api unggun pemulihan, dan Halte Bus. |
| **Zona Gerbang Dungeon** | Pos ekspedisi Guild di timur-laut kampus: Pengintai Kael, api unggun pemulihan, Halte Bus, dan Gerbang Rift menuju Labirin. |
| **Dungeon Lantai 1** | Ruang labirin bawah tanah dengan tembok fisik solid, peti harta, dan penjaga Slime. |
| **Dungeon Lantai 2** | Labirin lanjutan berisi jebakan duri lantai, puzzle saklar kristal untuk **Arcane Bolt `[R]`**, dan **Mini-Boss Ksatria Penjaga Labirin** (`DungeonSentinel`). |
| **Ruang Boss Gorgon** | Ruang terdalam melawan **Boss Gorgon** (2 fase + Enraged Lunge-Slam 360°), memicu **Layar Victory/Epilog**, membuka Portal Cepat ke Kampus, dan mengaktifkan **Altar Rematch** untuk tantangan ulang post-game. |

---

## Fitur Utama Gameplay & RPG

- **Sistem Combat Action-RPG Responsif:**
  - **3-Hit Combo `[J]` / Klik Kiri**, **Heavy Cleave `[L]` / Klik Kanan**, **Dash / Dodge Roll `[Spasi]`** dengan *i-frame*, **Sprint `[Shift]`**.
  - **Guard & Perfect Parry `[F]`**: menahan serangan (~70% reduksi) atau menangkis tepat waktu (0 damage, *hitstop*, refund stamina, langsung **STUN** musuh!).
  - **Active Skill Slot 1 `[R]` & Slot 2 `[V]`**: secara dinamis mengikuti Class aktif & kustomisasi Skill Tree/Grimoire (termasuk *Arcane Bolt*, *Whirlwind Slash 360°*, *Sword Wave*, *Shadow Step*, *Phantom Flurry*, *Arcane Nova*, serta 7 skill aktif dari Buku Skill!).
  - **Efek Status Tempur (`Burn`, `Poison`, `Slow`):** DoT api/racun berkala dan efek perlambatan gerak es pada musuh maupun `TrainingDummy`.
- **Sistem Class (Job), 10 Buku Skill (Grimoire) & Customizable Skill Tree `[T]`:**
  - **4 Class RPG Klasik:** `Novice` (All-Rounder), `Swordsman` (Vanguard Pedang & Parry), `Assassin` (High-Speed Crit & Shadow Blink), dan `Mage` (Arcane Caster — memakai *Staff* mengubah serangan dasar menjadi proyektil *Magic Bolt* jarak jauh!). Buka Class baru dengan menggunakan **Class Emblem** dari Tas `[I]`.
  - **10 Collectible Skill Books (Grimoire Tomes):** tersebar di Toko (`CLASS & BUKU`), Peti Rahasia (Lembah Tidar, Zona Gerbang Dungeon, Dungeon Lt. 1 & Lt. 2), Ujian 3 Wave Arena, Mini-Boss Sentinel, dan Boss Gorgon (`Flame Cleave`, `Aegis Shockwave`, `Venom Kunai`, `Mirage Strike`, `Meteor Flare`, `Frost Lance`, `Second Wind`, `Vampiric Edge`, `Overcharge Mastery`, `Fortune Seeker`).
  - **Skill Tree 3-Tier dengan `[SWAP]` Socket Nodes:** setiap Class lanjutan memiliki diagram Skill Tree 3-tier berisi node pasif & **3 Socket `[SWAP]`** (Active Socket + 2 Passive Socket) yang dapat ditukar bebas dengan skill kompatibel dari Buku Skill yang sudah dipelajari, lengkap dengan tombol **Respec (50 Koin)** dan **Class Badge** hidup di HUD.
  - **4 Senjata Khusus Class:** *Twin Daggers* & *Apprentice Staff* (Toko) serta *Shadow Fang* & *Astral Grimoire* (crafting di Bengkel Fakultas Teknik).
- **Progresi RPG, Kuliner Buff, Ekonomi & Crafting:**
  - Leveling EXP, alokasi stat (`HP`, `ATK`, `DEF`), **Guild Rank E → D → C → B → A → S**, dan 6 rangkaian Quest utama & sampingan.
  - **Kantin Mbak Sari & Pak Jono (Kuliner Khas Magelang)**: jual-beli perlengkapan Guild, loot monster, serta 3 makanan/minuman buff temporer (*Kupat Tahu Magelang* `+5 ATK`, *Es Kopi Susu Kampus* `+20% SPD & +50% Regen STA`, *Nasi Rames Komplit* `+4 ATK & +4 DEF`) dengan pill timer aktif di HUD & persisten lintas scene/save!
  - **Bank Kampus**: brankas penyimpanan **20 slot** persisten (aman di Save Data & menjaga level upgrade `+1..+3`).
  - **Bengkel Fakultas Teknik (Mas Bima)**: tempa upgrade equipment aktif (`+1` → `+2` → `+3`) serta crafting senjata/aksesori langka (*Pedang Kristal Tidar*, *Cincin Pemburu Tidar*).
- **Kustomisasi Karakter & Transportasi:**
  - **Cermin Gaya** di Ruang Guild untuk mengganti Nama Petualang, warna kulit, warna rambut anime, dan warna almamater/outfit secara permanen.
  - **Fast Travel Halte Bus Kampus** antar titik yang telah ditemukan (`Gerbang Utama`, `Rektorat`, `Zona Dungeon`, `Lembah Tidar`).
- **Atmosfer Dinamis, Achievement & Post-Game:**
  - **Siklus Waktu Pagi → Senja Emas → Malam Berpendar**: pencahayaan outdoor halus, lampu jalan & lentera berpendar di malam hari, kunang-kunang keemasan, opsi `Mode Waktu` di Pengaturan, serta istirahat malam-ke-pagi di Shrine/Api Unggun.
  - **8 Pencapaian (Achievement) & Statistik Petualangan** dengan notifikasi toast emas HUD dan **Lemari Trofi Ruang Guild**.
  - **Layar Victory / Epilog & Credits** usai menaklukkan Boss Gorgon pertama kali, dilanjutkan eksplorasi **Post-Game** dan **Altar Rematch Boss Gorgon** untuk mengejar Rank A & S.
- **Audio & Persistensi Andal:**
  - BGM khusus per zona (Kampus, Lembah Tidar, Dungeon/Boss) dan efek suara khusus (Parry Clang, Arcane Bolt, Whirlwind, Crate Break, Forge, UI).
  - Save/Load lokal JSON ber-checksum **SHA-256** (`user://savegame.json`) + ekspor/impor **Base64 Backup** untuk peramban Web.

---

## Panduan Kontrol

### Keyboard & Mouse (Desktop / Web)

| Aksi | Tombol |
|---|---|
| Bergerak (8 arah) | `W A S D` atau Tombol Panah |
| Serangan Kombo 3-Hit | `J` atau `Klik Kiri` |
| Heavy Cleave | `L` atau `Klik Kanan` |
| Dash / Dodge Roll | `Spasi` |
| Sprint | Tahan `Shift` |
| Guard / Perfect Parry | Tahan / Tap `F` |
| Active Skill Slot 1 (Default: Arcane Bolt / Skill Class) | `R` |
| Active Skill Slot 2 (Default: Whirlwind / Ultimate Class) | `V` *(Lv.2 / Rank D / Class)* |
| Quick Health Potion | `K` |
| Quick Stamina Tonic | `G` |
| Interaksi (NPC / Pintu / Peti / Altar) | `E` atau `Enter` |
| Inventaris & Equipment (Emblem / Buku Skill / Makanan) | `I` atau `C` |
| Skill Tree, Ganti Class & Socket `[SWAP]` | `T` |
| Jurnal Quest | `Q` |
| Peta Penuh / Minimap | `M` |
| Pause / Pengaturan | `ESC` |

### Layar Sentuh (Android / Mobile Web)
- `TouchControls` otomatis aktif pada perangkat layar sentuh dengan tata letak aman (*safe-area padding* untuk layar 16:9 hingga 20:9 ber-notch):
  - **Kiri bawah:** Virtual Joystick 8-arah.
  - **Kanan bawah (2 baris):** Baris atas (`Skill [V]`, `Skill [R]`, `Guard/Parry`, `Heavy Cleave`) dan baris utama (`Attack`, `Interact`, `Dodge`), dengan indikator opasitas cooldown/stamina langsung.
  - **Kanan atas:** Tombol cepat `SKILL`, `QUEST`, `TAS`, dan tombol `Pause` di samping Minimap.

---

## Cara Menjalankan & Pengujian

### Menjalankan Game
1. Buka proyek di **Godot Engine 4.7.2** (`project.godot`), lalu tekan **F5** (atau jalankan lewat CLI):
   ```bash
   godot --path .
   ```

### Menjalankan Seluruh Test Suite (Phase 1–8 + Class & Skill Tree)
Proyek dilengkapi 15 skrip uji otomatis (Unit Test & Multi-Frame Runtime Physics Simulation):
```bash
for t in \
  tests/test_phase_1.gd tests/test_phase_2.gd tests/test_phase_3.gd \
  tests/test_phase_4.gd tests/test_phase_5.gd tests/test_phase_6.gd \
  tests/test_phase_7.gd tests/test_phase_8.gd \
  tests/runtime_validation_phase_3.gd tests/runtime_validation_phase_4.gd \
  tests/runtime_validation_phase_5.gd tests/runtime_validation_phase_6.gd \
  tests/runtime_validation_phase_7.gd tests/runtime_validation_phase_8.gd \
  tests/test_class_and_skill_tree.gd; do
  godot --headless --path . --script "$t" || exit 1
done
```

### Build & Export (Web & Android)
Skrip rilis tersedia di [`scripts/tools/build_release.sh`](scripts/tools/build_release.sh) dengan konfigurasi preset di [`export_presets.cfg`](export_presets.cfg). Pastikan Godot Export Templates versi `4.7.2.stable` telah terpasang sebelum mengekspor ke Web HTML5 atau Android APK/AAB.

---

## Dokumentasi Proyek
Seluruh arsitektur, ADR, roadmap, dan laporan fase pengembangan tersedia di direktori [`docs/`](docs/):
- **[Technical Architecture](docs/architecture/technical-architecture.md)** — Arsitektur sistem, Autoload, hierarki scene, dan modular character rig.
- **[Development Roadmap](docs/development/roadmap.md)** — Roadmap 8 fase pengembangan dari fondasi hingga rilis.
- **[Technical Decision Log (ADR)](docs/decisions/technical-decisions.md)** — Catatan keputusan teknis utama.
- **[Character Asset Standard](docs/art/character-asset-standard.md)** — Standar kanvas 32×32, pivot, dan layout spritesheet 10-layer.
- **[Export & Release Guide](docs/deployment/export-and-release-guide.md)** — Panduan export Web (HTML5) & Android (APK/AAB) serta checklist QA perangkat nyata.
- **Laporan Fase 1–8:** Tersimpan lengkap di [`docs/reports/`](docs/reports/).

---

## Lisensi & Hak Cipta
Hak Cipta (c) 2026 Tim Pengembang Petualang Untidar.
