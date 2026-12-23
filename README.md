# Petualang Untidar

**Petualang Untidar** adalah game **2D Top-Down Action-RPG Pixel Art** bertema petualangan fantasi di lingkungan **Kampus Tuguran Universitas Tidar (UNTIDAR)**, Magelang, hingga medan terbuka luas bergaya *Ragnarok Online Classic*. Jelajahi 14 gedung ikonik kampus dan 6 interior interaktif, nikmati kuliner buff khas Magelang di Kantin, simpan harta di Brankas Bank & Pos Kafra, berburu monster, Monster Card, dan Field MVP di 3 field besar terhubung (*Greenwind Plains*, *Moonshade Forest*, *Sunscorch Ruins*), tempa senjata di Bengkel Fakultas Teknik, hingga menaklukkan Labirin Bawah Tanah & Boss Gorgon!

---

## Spesifikasi Teknis
- **Game Engine:** Godot Engine `4.7.2`
- **Bahasa Pemrograman:** GDScript 2.0 (Strict Typing)
- **Renderer:** `GL Compatibility` (OpenGL ES 3.0 / WebGL 2.0, optimal 60 FPS di Web & Android)
- **Visual & Kamera:** **Hybrid HD-2D Live Projection (`World25DStage`)** — dirender tajam **1:1 Native HD (`1280×720`–`1920×1080` + `MSAA_4X`, `CONTENT_SCALE_MODE_CANVAS_ITEMS` otomatis saat mode 2.5D tanpa blur 360p!)**, kamera **zoom-out lega (`FOV 30°`, default `27m`, zoom `14m–50m` via Scroll / `-` / `=` / tombol HUD `-`/`+`)** yang bisa diputar **360° bebas** ala *Ragnarok Online Classic (2002)*, lantai **Exact TileSet Atlas-UV** yang mempertahankan 100% seni pixel-art asli (*zebra crossing*, paving, karpet, sungai cekung ber-shader), 14 gedung kampus **1:1 collider** beratap limas 4-sisi (*Hip Roof*) dengan proyeksi fasad pixel-art asli (`bldg_*.png`) + Masjid berkubah zamrud & emas + 4 gazebo kayu terbuka + auto-occlusion fade, pepohonan pixel-art **Octopath-style (`Sprite3D`)** bergoyang angin, pencahayaan hangat `TONE_MAPPER_LINEAR` ala *Eastward*, serta opsi **`Mode Dunia: 2.5D Putar 360° / 2D Klasik`** di Pengaturan!
- **Target Platform:** Web (HTML5/Wasm), Android (APK/AAB), Desktop (macOS/Windows/Linux)
- **Karakter:** Modular Character Rig 10-layer dengan kustomisasi nama, kulit, rambut, dan seragam/almamater secara *real-time* (`modular_recolor.gdshader`)

---

## Dunia & 19+ Zona Eksplorasi

| Zona / Map | Deskripsi |
|---|---|
| **Kampus Tuguran UNTIDAR** | Hub utama berdasar denah asli: 14 gedung kampus, **Pos Kafra Gerbang Kampus**, Halte Bus Fast Travel, Bengkel FT, Pos Satpam, lapangan, taman, serta pintu masuk ke 6 interior kampus, Dojo, Lembah Tidar, dan Zona Dungeon. |
| **GKU dr. H. R. Suparsono** | Interior aula kuliah umum dengan papan informasi, Dr. Hendra, dan peti rahasia. |
| **Rektorat — Ruang Guild** | Markas Guild Petualang UNTIDAR: resepsionis Luna, Papan Misi & Peringkat Guild (E–S), **Cermin Gaya** (kustomisasi karakter), dan **Lemari Trofi & Pencapaian**. |
| **Perpustakaan UNTIDAR** | Interior ruang baca & **Arsip Bestiary** hidup yang mencatat monster yang telah dikalahkan beserta tips tempurnya. |
| **Kantin Kampus (Tavern)** | Interior kantin hangat bernuansa *tavern*: **Mbak Sari** (Toko + Quest *Resep Spesial Kantin*), **Pak Jono** (Kuliner Buff Magelang: *Kupat Tahu Magelang*, *Es Kopi Susu Kampus*, *Nasi Rames Komplit*), papan menu, & mahasiswa pembawa rumor petualangan. |
| **Bank Kampus (Brankas 20 Slot)** | Interior loket teller **Mbak Dewi**, ATM indoor, dan **Brankas Penyimpanan 20 Slot** persisten untuk menyimpan kelebihan equipment, bahan tempa, dan bekal makanan. |
| **Masjid Kampus (Sanctuary)** | Ruang ibadah & peristirahatan tenang dengan saf karpet hijau, Mihrab berpendar, **Ustadz Hasan**, serta **Shrine Pemulihan** (100% HP & Stamina + Auto-Save + segar kembali ke pagi). |
| **Arena Training (Dojo) & Arena Tempur** | Zona latihan aman dekat gerbang utama serta Arena Tempur lengkap dengan **Mode Tantangan 3 Gelombang (*Wave Survival Trial*)** yang dapat diulang untuk farming Koin, EXP, dan Guild Points. |
| **Lembah & Hutan Tidar** | Peta **Open-World** di timur-selatan kampus untuk eksplorasi bebas & berburu Slime, Slime Peludah, dan **Babi Hutan Tidar** (`WildCharger`), lengkap dengan sungai berjembatan, kemah pengembara Bima, api unggun, Halte Bus, dan **Warp Portal Timur** menuju 3 Medan RO Classic! |
| **Greenwind Plains (Lv.1–5)** | Medan padang rumput luas `96×64` (`1536×1024 px`) dengan kincir angin, sungai berjembatan, **Pos Kafra Greenwind**, 3 Warp Portal terhubung (Barat/Utara/Timur), monster pasif/agresif (*Meadow Blob*, *Fluffy Hopper*, *Silk Larva*, *Meadow Cricket*), serta **Field MVP `King Poring`**! |
| **Moonshade Forest (Lv.5–10)** | Medan hutan bambu & kuil lumut luas `96×64` dengan **Pos Kafra Moonshade**, 3 Warp Portal (termasuk akses ke **Moonshade Crypt**!), *Shroomling*, kawanan *Timber Wolf* (**Pack-Assist 115px**!), *Moss Treant*, *Forest Grizzly*, serta **Field MVP `Moonlight Fox`**! |
| **Moonshade Crypt (Lv.8–15)** | **RO Field Dungeon** bawah tanah luas `72×52` (`1152×832 px`) berhias lentera roh biru & stupa kuil: **Pos Kafra Crypt**, 3 peti Oridecon/Elunium/Holy Scroll, *Crypt Zombie*, *Bone Archer*, *Phantom Wisp*, *Ember Nine-Tail*, serta **Dungeon MVP `Empress Kitsune`**! |
| **Sunscorch Ruins (Lv.9–15)** | Medan gurun reruntuhan emas & oasis luas `96×64` dengan **Pos Kafra Sunscorch**, 3 Warp Portal (termasuk akses ke **Sunscorch Pyramid**!), *Sand Strider*, *Ember Scorpion*, *Ruin Mummy*, *Sand Golem*, serta **Field MVP `Pharaoh Guardian`**! |
| **Sunscorch Pyramid (Lv.13–20)** | **Endgame RO Field Dungeon** piramida 4-sayap luas `72×52` lengkap patung Anubis & obor menyala: **Pos Kafra Piramida**, *Tomb Hound* (Pack-Assist), *Gilded Serpent*, *Obsidian Minotaur*, *Jackal Warden*, serta **Endgame MVP `Sovereign Osiris`**! |
| **Endless Spire (10-Floor Tower)** | **Menara Endgame 10 Lantai** (`44×32` reusable 1-scene-10-floor) terhubung dari Zona Gerbang Dungeon & World Atlas `[M]`: *Checkpoint* Lantai 1/4/7 via Tower Guide, Boss di F3 (*King Poring*), F6 (*Moonlight Fox*), F9 (*Double MVP*), dan puncak F10 melawan **`Valkyrie Sovereign [MVP]`** berhadiah Legendary **`Aether Valkyrie Wings`** & **Card #21**! |
| **Zona Gerbang Dungeon** | Pos ekspedisi Guild di timur-laut kampus: Pengintai Kael, api unggun pemulihan, Halte Bus, dan Gerbang Rift menuju Labirin. |
| **Dungeon Lantai 1** | Ruang labirin bawah tanah dengan tembok fisik solid, peti harta, dan penjaga Slime. |
| **Dungeon Lantai 2** | Labirin lanjutan berisi jebakan duri lantai, puzzle saklar kristal untuk **Arcane Bolt `[R]`**, dan **Mini-Boss Ksatria Penjaga Labirin** (`DungeonSentinel`). |
| **Ruang Boss Gorgon** | Ruang terdalam melawan **Boss Gorgon** (2 fase + Enraged Lunge-Slam 360°), memicu **Layar Victory/Epilog**, membuka Portal Cepat ke Kampus, dan mengaktifkan **Altar Rematch** untuk tantangan ulang post-game. |

---

## Fitur Utama Gameplay & RPG

- **Sistem Combat Action-RPG Responsif (*CrossCode × RO Classic*):**
  - **360° Mouse Cursor Aiming & Kiting** di bidang tanah 3D (lengkap 3D Ground Aim Reticle — bisa mundur sambil menembak panah/sihir!), **Hold-to-Auto-Combo** (tahan `Klik Kiri` / `[J]`), **Heavy Cleave `[L]` / Klik Kanan cepat**, **Dash / Dodge Roll `[Spasi]`** dengan *i-frame*, **Sprint `[Shift]`**, serta **3D Slash Arcs & Directional Hit-Sparks**.
  - **Guard & Perfect Parry `[F]` + 3D Red Ground Danger Telegraphs**: musuh menampilkan *wind-up* `0.36s` dan cincin bahaya merah 3D di tanah sebelum menyerang agar *Dodge* & *Perfect Parry* (0 damage, *hitstop*, refund stamina, langsung **STUN** musuh!) terasa super taktis dan memuaskan!
  - **4 Active Skill Slots Bebas (`[R]`, `[V]`, `[1]`, `[2]`):** terpasang di **Bottom-Center Active Skill Bar** pada HUD (dengan *auto-fade* saat pemain mendekat) dan dapat diisi bebas dengan **18 Active Skill** dari pohon mana pun maupun Buku Skill yang telah dipelajari (termasuk *Arcane Bolt*, *Whirlwind Slash*, *Sword Wave*, *Shadow Step*, *Phantom Flurry*, *Arcane Nova*, *Flame Cleave*, *Aegis Shockwave*, *Venom Kunai*, *Mirage Strike*, *Meteor Flare*, *Frost Lance*, *Second Wind*, *Brave Aura*, *Swift Aura*, *Barrier Aura*, *Lucky Strike*, dan *Execution Slash*).
  - **Efek Status & Buff Tempur (`Burn`, `Poison`, `Slow`, `Aura Buffs`):** DoT api/racun berkala, perlambatan es, aura buff `+ATK` / `+SPD` / `+DEF` + Heal, serta serangan *Execute* & *Jackpot Gold*.
- **Sistem Skill Tree Bebas ala Toram Online (Classless Free-Build) `[T]`:**
  - **8 Pohon Skill Terbuka Sejak Awal (`1 Shared SP Pool`, mulai 2 SP di Lv.1 & +2 SP tiap naik level):** `Attack Arts`, `Magic Arts`, `Defense Arts`, `Agility Arts`, `Vitality Arts`, `Battle Arts`, `Support Arts`, dan `Fortune Arts` (meningkatkan Gold/EXP sekaligus **Luck Drop Bonus (`LUCKY DROP!`)**).
  - **Point-Threshold Progression & Leveling `Lv.0 → Lv.5`:** setiap pohon memiliki 6 node across 3 tier (*Tier 1 = 0 SP*, *Tier 2 = 3 SP di pohon*, *Tier 3 = 6 SP di pohon*) yang dapat ditingkatkan hingga `Lv.5` (menskalakan pasif serta `+10%` damage / `-4%` cooldown skill aktif tiap level).
  - **4 Alternate Secret Tree Tomes (`Pyromancer Arts`, `Cryomancer Arts`, `Nightblade Arts`, `Vanguard Arts`):** diperoleh lewat Toko (`BUKU & TOME`), Quest, dan Peti Rahasia Perpustakaan; memberikan bonus `+1 SP` saat dipelajari dan dapat mengganti slot pohon dasar kompatibel kapan saja dengan **auto-refund 100% SP**!
  - **15 Collectible Skill Books (Grimoire) & `[SWAP]` Socket Nodes:** tersebar di Toko, Peti Rahasia (GKU, Lembah Tidar, Zona Gerbang Dungeon, Dungeon Lt. 1 & Lt. 2), Ujian 3 Wave Arena, Mini-Boss Sentinel, dan Boss Gorgon; bebas ditukar ke **Socket `[SWAP]`** lintas pohon mana pun sambil **mempertahankan level node (`Lv.1..5`)**, lengkap dengan **Dynamic Build Title** otomatis (*Adventurer*, *Spellblade*, *Iron Paladin*, *Wind Ranger*, *Archmage*, *Iron Juggernaut*, *Shadow Assassin*, *Arcane Archer*, *Grand Freelancer*, dll.) dan tombol **Respec Semua Pohon (50 Koin)**.
- **Inventaris Laci Bawah ala Growtopia (`40 → 60 Slot`) & Gear-Driven Archetype ala Terraria/Toram:**
  - **Laci Bawah Expandable (`[I]` / `[C]`):** menyisakan jendela transparan di atas layar agar **karakter terlihat LIVE** saat mengganti senjata, helm, dan zirah; dapat dilebarkan penuh (`▲ Penuh` / `▼ Laci`), lengkap **6 Tab Filter** (`Semua`, `Gear`, `Kartu`, `Buku`, `Bekal`, `Bahan`), **Double-Click Pakai Cepat**, **Auto-Sort** (0% item hilang), **Favorite Lock `★`** (anti-buang & anti-jual), **Backpack Upgrade** (`40 → 50` 150G, `50 → 60` 300G), dan tombol **`Simpan Cepat` (Quick-Stack)** di Brankas Bank!
  - **5 Gaya Senjata & Quick Weapon Swap (`[Tab]`):** *Sword*, *Dagger*, *Staff* (*Magic Bolt*), **Bow** (*Hunter Shortbow*, *Windrunner Longbow* — tembakan panah cepat + **Heavy `[L]` 3-Arrow Piercing Volley** `-12°/0°/+12°`), dan **Greatsword** (*Titan Greatsword*, *Dragonbone Halberd* — jangkauan lebar, +25% damage & knockback masif). Pasang senjata cadangan di **Slot 2 `[Tab]`** lalu tukar instan saat bertempur!
  - **3 Slot Aksesoris ala Terraria & 4 Armor Set Bonus (2/2):** pasang hingga 3 aksesoris sekaligus (*Mana Crystal Charm*, *Feather Boots Charm*, *Berserker Fang Ring*, dll.), dan aktifkan bonus **2-Piece Set** (*Arcane Robe*, *Windrunner*, *Shadowstrike*, *Iron Vanguard*) yang otomatis menyinergikan stat & **Dynamic Archetype Title**!
- **Classic RO Pet Companion System (`[P]`) & Life Skills (Fishing Mini-Game + Ore Mining):**
  - **5 Collectible RO Pets (*Pink Poring*, *Fluffy Hopper*, *Timber Wolf Pup*, *Moonlight Fox Kit*, *Golden Scarab*):** dapat diperoleh lewat **Pet Eggs** (Toko/Kafra & drop MVP) maupun **RO Classic Taming** menggunakan **`Sweet Taming Apple`** dekat monster jinak (`<=120px`)!
  - **Auto-Loot Magnet, Loyalty (`0..100`) & Feeding:** semua Pet mengikuti karakter secara ringan (tanpa tabrakan fisik!), otomatis memungut *WorldItem* jatuh di sekitar pemain (berhenti aman saat tas penuh), dapat diberi nama panggilan kustom, dan diberi makan **`Pet Food`** (`+15`) atau ikan tangkapan (`+25`) hingga mencapai tier **`Loyal ★`** (`1.5×` bonus aura pasif!). *Timber Wolf Pup* juga membantu menyerang musuh terdekat (*Combat Assist*) tiap 3.5 detik, dan *Golden Scarab* sesekali menggali `+5G` saat Auto-Loot!
  - **Mini-Game Memancing (Fishing) & Menambang Ore (Mining):**
    - **4 `FishingSpot`** berpendar riak air (*Lembah Tidar*, *Greenwind Plains*, *Moonshade Forest*, *Oasis Sunscorch Ruins*) dengan *Horizontal Timing Bar* pixel-art (`[Spasi]`/`[E]`/Klik/Tombol Sentuh `TARIK!`) — menangkap *River Carp*, *Crystal Trout*, *Golden Koi*, *Sunken Treasure Pouch* (`50–120G` + bonus Ore/Fly Wing!), *Soggy Old Boot*, serta peluang *Perfect Catch* Ore/Pet Egg!
    - **14 `MiningNode`** di alam terbuka & RO Field Dungeon (*Lembah Tidar*, *Greenwind Plains*, *Moonshade Crypt*, *Sunscorch Pyramid*) — cukup tekan `[E]` atau pukul 3× dengan senjata untuk menambang **`Iron Ore`**, *Crystal Core*, *Elunium Shard*, dan *Oridecon Shard* (respawn otomatis tiap 45 detik!).
- **Endgame Endless Spire (10F), AI Mercenary Party Companions & Interactive Monster/Card Codex (`[B]`):**
  - **Endless Spire (10-Floor Endless Tower):** akses lewat Warp Portal Emas di *Zona Gerbang Dungeon* atau **World Atlas `[M]`** (11 zona!). Setiap lantai mengubah bioma, musik, dan gelombang musuh hingga puncak **Lantai 10: `Valkyrie Sovereign [MVP]`** (3 pola serangan: *5-Spear Fan*, *360° Golden Nova*, *Lightning Dash*) yang memberikan **`Aether Valkyrie Wings`** (Accessory Legendary) + peluang **`Valkyrie Sovereign Card`** (Card #21 Legendary!) serta resep **`Aetherblade`** (Pedang Legendary) di Bengkel FT!
  - **3 AI Mercenary Party Companions (Kelola di Tab 2 `Companion & Pet [P]`):** rekrut lewat Kontrak di Toko/Kafra — **`Sir Aldric`** (*Shield Knight*, Tank melee + Provoke + `+4 DEF / +25 HP`), **`Lyra`** (*Wind Ranger*, Panah Angin jarak jauh + `+8% Crit / +8 SPD`), dan **`Sera`** (*High Acolyte*, **Auto-Heal** saat HP pemain `<65%` + Holy Bolt `1.35×` Undead + `+15% STA Regen / +6 Skill Power`)!
  - **Interactive Monster & Card Codex (`[B]`):** 3 tab lengkap (**Bestiary 31 Monster/MVP** lengkap kelemahan elemen & jumlah kekalahan, **Album 21 Kartu Monster** dengan **Milestone Bonus Permanen** di `3/6/10/15/20` kartu unik yang langsung menambah HP/ATK/DEF/Crit/Skill Power/Gold/Drop, serta **Profil Rekor Endless Spire & Checklist 6 MVP**)!
- **Ekspansi Ragnarok Online Classic (Field Besar, 2 Field Dungeon, Elemental Converters, Refine +1..+7, 20 Monster Cards & World Atlas):**
  - **3 Medan Luas `96×64` & 2 RO Field Dungeon `72×52` Terhubung via Glowing Auto-Trigger Warp Portal:** *Greenwind Plains*, *Moonshade Forest* → **Moonshade Crypt**, dan *Sunscorch Ruins* → **Sunscorch Pyramid**, dengan *organic periodic respawn* (monster ~20d, MVP ~65d) serta perlindungan anti-warp-loop (`0.65s` arrival grace + safe spawn spacing).
  - **25 Monster Baru & 5 Field/Dungeon MVP (`King Poring`, `Moonlight Fox`, `Pharaoh Guardian`, `Empress Kitsune`, `Sovereign Osiris`):** perilaku klasik RO (**Passive Mobs**, **Pack-Assist `115px`**, **Kelemahan Elemen `1.5×`/`1.35×`** lengkap floating text `"WEAK!"`, *nameplate* level, dan fanfare mahkota emas `"MVP!"`).
  - **Elemental Converters / Weapon Endow (90 detik):** **`Fire Converter`** (`&"fire"`, `1.5×` Earth & Undead), **`Frost Converter`** (`&"ice"`, `1.5×` Fire), dan **`Holy Scroll`** (`&"holy"`, `1.35×` Undead & Water) — melapisi serangan dasar melee, *Staff Magic Bolt*, dan skill netral lengkap pill countdown warna-warni di HUD (`[FIRE 85s]`, `[ICE 85s]`, `[HOLY 85s]`) & persisten di Save Data!
  - **Sistem Refine RO Classic `+1 → +7` (Oridecon / Elunium, Non-Destruktif!):** `+1..+4` *Safe Limit* `100%` aman, dilanjutkan **Over-Refine `+5` (80%), `+6` (65%), `+7` (50%)** memakai **`Oridecon Shard`** (Weapon) atau **`Elunium Shard`** (Armor/Head/Accessory). Jika gagal Over-Refine, equipment **TIDAK hancur** (hanya turun 1 tingkat & tidak pernah turun di bawah `+4`), plus resep craft Epic **`Oridecon Claymore`** & **`Valkyrie Circlet`** (lengkap spritesheet modular `128×128`) serta crafting Converters di Bengkel FT!
  - **20 Monster Card & Slot Kartu Non-Destruktif di Tas `[I]`:** tiap slot perlengkapan (`Weapon`, `Head`, `Body`, `Accessory`) memiliki 1 slot Kartu Monster yang bisa dipasang & dilepas kembali ke tas tanpa merusak kartu; drop kartu memunculkan **pilar cahaya emas-pink vertikal** ikonik + SFX!
  - **QoL Klasik RO & Interactive World Atlas `[M]`:** **Sit-to-Regen `[X]`** (`+7 HP/d & +42 STA/d`), **Quick Fly Wing `[3]`** (kotak cepat di HUD untuk teleport instan aman di Field & RO Dungeon), **`Butterfly Wing`** (pulang instan ke Kampus), efek **Pilar Cahaya `"LEVEL UP!"`**, **Kafra Service Outpost** di 5 zona + Kampus, serta tab **Atlas Dunia** di `[M]` yang menampilkan peta jaringan 10 zona + klik langsung **`Warp ke Sini`**!
- **Progresi RPG, Kuliner Buff, Ekonomi & Crafting:**
  - Leveling EXP, alokasi stat (`HP`, `ATK`, `DEF`), **Guild Rank E → D → C → B → A → S**, dan **11 rangkaian Quest** utama, kantin, open-world, RO Field & RO Dungeon.
  - **Kantin Mbak Sari & Pak Jono (Kuliner Khas Magelang)**: jual-beli perlengkapan Guild, loot monster, serta 3 makanan/minuman buff temporer (*Kupat Tahu Magelang* `+5 ATK`, *Es Kopi Susu Kampus* `+20% SPD & +50% Regen STA`, *Nasi Rames Komplit* `+4 ATK & +4 DEF`) dengan pill timer aktif di HUD & persisten lintas scene/save!
  - **Bank Kampus**: brankas penyimpanan **20 slot** persisten (aman di Save Data & menjaga level upgrade `+1..+3`).
  - **Bengkel Fakultas Teknik (Mas Bima)**: tempa RO Refine equipment aktif (`+1..+4` Safe, `+5..+7` Over-Refine Oridecon/Elunium non-destruktif) serta crafting senjata/helm/aksesori langka (*Pedang Kristal Tidar*, *Cincin Pemburu Tidar*, *Shadow Fang*, *Astral Grimoire*, *Oridecon Claymore*, *Valkyrie Circlet*) & *Elemental Converters*.
- **Kustomisasi Karakter & Transportasi:**
  - **Cermin Gaya** di Ruang Guild untuk mengganti Nama Petualang, warna kulit, warna rambut anime, dan warna almamater/outfit secara permanen.
  - **Fast Travel Halte Bus Kampus, Kafra Warp & World Atlas `[M]`** antar **9 titik** yang telah ditemukan (`Gerbang Utama`, `Rektorat`, `Zona Dungeon`, `Lembah Tidar`, `Greenwind Plains`, `Moonshade Forest`, `Sunscorch Ruins`, `Moonshade Crypt`, `Sunscorch Pyramid`).
- **Animasi Intro Pixel-Art Sinematik 5-Act (*"Dari Mahasiswa Beban Menjadi Pahlawan Kampus"*):**
  - Cutscene letterbox pixel-crisp 640×360 beranimasi penuh (*5 latar 320×180 + 5 spritesheet animasi 4-frame + partikel prosedural + jendela hologram `[SYSTEM]` + typewriter RPG + sinkronisasi BGM/SFX*) yang otomatis diputar saat memulai **New Game** (dan menyuntikkan nama kustom pemain!), dilanjutkan dialog sambutan kocak Pak Budi Satpam Gerbang.
  - Dilengkapi tombol **Auto: ON/OFF**, **Lewati `[ESC]`**, serta tombol **Tonton Intro** (*Replay Mode*) di **Menu Utama** dan **Menu Pause** untuk menonton ulang kapan saja.
- **Atmosfer Dinamis, Kosmetik Sayap/Aura RO, Cuaca, Papan Bounty & Achievement:**
  - **Siklus Waktu Pagi → Senja Emas → Malam Berpendar** + **Sistem Cuaca Dinamis (`WeatherOverlay`):** efek partikel ringan 60 FPS khusus area outdoor (`Hujan` di Kampus/Wilds/Plains, `Kabut Kelopak` di Moonshade Forest, `Angin Pasir` di Sunscorch Ruins) dengan indikator mikro di HUD dan opsi `Mode Waktu` & `Cuaca: Otomatis / Cerah / Efek Aktif` di Pengaturan.
  - **Kosmetik Sayap & Aura Karakter ala RO Classic:** **`Aether Valkyrie Wings`** benar-benar tampil mengepak di punggung karakter (`AccessoryBack`) baik dipasang di Slot Aksesoris #1, #2, maupun #3; ditambah **Over-Refine Weapon Sparkles (`+5` Safir, `+6` Ungu-Cyan, `+7` Emas)** serta **Aura Kaki Berputar Lv.10+ / Active 2/2 Armor Set** lengkap toggle `Aura Visual: ON/OFF` di Pengaturan!
  - **Repeating Bounty Hunting Board (Ala Eden Group RO):** diakses melalui **Pos Kafra (Opsi 6)**, **Papan Misi Aula Guild**, maupun **Menu Pause** — ambil hingga **2 kontrak berburu aktif sekaligus** dari **9 kontrak across 3 Tier (`E-D`, `C-B`, `A-S` & Field MVP)** dengan tracking kill *real-time*, klaim Koin/EXP/Ore/Wing/Converter, dapat diulang tanpa batas, serta fitur **Acak Ulang Kontrak (`20G`)**!
  - **18 Pencapaian (Achievement) & Statistik Petualangan** (termasuk *Penjelajah Tiga Medan*, *Kolektor Kartu Monster*, *Pemburu Field MVP*, *Master Over-Refine*, *Penakluk Sovereign Osiris*, *Sahabat Sejati Pet*, *Ahli Pancing & Tambang*, *Komandan Party*, *Penakluk Endless Spire*, & *Pemburu Kontrak Veteran*) dengan notifikasi toast emas HUD dan **Lemari Trofi Ruang Guild**.
  - **Layar Victory / Epilog & Credits** usai menaklukkan Boss Gorgon pertama kali, dilanjutkan eksplorasi **Post-Game** dan **Altar Rematch Boss Gorgon** untuk mengejar Rank A & S.
- **Audio & Persistensi Andal:**
  - **9 Trek BGM Khas Bioma** (Main Menu, Kampus, Lembah Tidar, Combat Arena, Boss, ditambah **4 BGM Bioma RO Classic**: *Greenwind Plains*, *Moonshade Forest/Crypt*, *Sunscorch Ruins/Pyramid*, dan *Endless Spire 10F*) serta **23 Efek Suara Retro** (termasuk *Card Drop Chime*, *Pet Happy*, *Fishing Splash*, *Parry Clang*, *Arcane Bolt*, *Whirlwind*, *Crate Break*, *Forge*, & *UI*).
  - Save/Load lokal JSON ber-checksum **SHA-256** (`user://savegame.json`) + ekspor/impor **Base64 Backup** untuk peramban Web.

---

## Panduan Kontrol

### Keyboard & Mouse (Desktop / Web)

| Aksi | Tombol |
|---|---|
| Bergerak (8 arah, relatif arah kamera 360°) | `W A S D` atau Tombol Panah |
| Putar Kamera 360° | Tahan `Klik Kanan` / `Klik Tengah` + Geser, `[` / `]`, `PgUp` / `PgDn`, atau tombol HUD `⟲` / `⟳` |
| Zoom Kamera & Reset Utara | `Scroll Mouse`, `-` / `=` (atau tombol HUD `-` / `+`) • `Home` atau klik Kompas `N` (Reset Utara) |
| Serangan Kombo 3-Hit (Hold-to-Auto-Combo & 360° Aim) | `J` atau tahan `Klik Kiri` |
| Heavy Cleave | `L` atau `Klik Kanan` |
| Dash / Dodge Roll | `Spasi` |
| Sprint | Tahan `Shift` |
| Guard / Perfect Parry | Tahan / Tap `F` |
| Active Skill Slot 1 & 2 (Kustom di `[T]`) | `R` / `V` |
| Active Skill Slot 3 & 4 (Kustom di `[T]`) | `1` / `2` |
| Quick Fly Wing (Teleport Acak Aman di Field / RO Dungeon) | `3` |
| Tukar Senjata Aktif ↔ Senjata Cadangan (Quick Weapon Swap) | `Tab` |
| Quick Health Potion | `K` |
| Quick Stamina Tonic | `G` |
| Duduk Istirahat / Sit-to-Regen (`+HP/STA`) | `X` |
| Interaksi (NPC / Pintu / Peti / Kafra / Altar) | `E` atau `Enter` |
| Inventaris, Equipment, Converter & Slot Monster Card | `I` atau `C` |
| Skill Tree 8-Pohon, Ganti Tome & Socket `[SWAP]` | `T` |
| Menu Pet Companion RO & Rekan Mercenary AI (Party) | `P` |
| Codex Monster (31), Album Kartu (21) & Rekor Endless Spire | `B` |
| Jurnal Quest | `Q` |
| Peta Zona & World Atlas Interaktif (11 Zona + Warp) | `M` |
| Pause / Pengaturan | `ESC` |

### Layar Sentuh (Android / Mobile Web)
- `TouchControls` otomatis aktif pada perangkat layar sentuh dengan tata letak aman (*safe-area padding* untuk layar 16:9 hingga 20:9 ber-notch):
  - **Kiri bawah:** Virtual Joystick 8-arah.
  - **Kanan bawah (2 baris + slot ekstra dinamis):** Baris atas (`Skill [V]`, `Skill [R]`, `Guard/Parry`, `Heavy Cleave`), slot ekstra dinamis (`Skill [1]`, `Skill [2]` muncul otomatis saat terisi di `[T]`), dan baris utama (`Attack`, `Interact`, `Dodge`), dengan indikator opasitas cooldown/stamina langsung.
  - **Kanan atas:** Tombol cepat `SKILL`, `QUEST`, `TAS`, dan tombol `Pause` di samping Minimap.

---

## Cara Menjalankan & Pengujian

### Menjalankan Game
1. Buka proyek di **Godot Engine 4.7.2** (`project.godot`), lalu tekan **F5** (atau jalankan lewat CLI):
   ```bash
   godot --path .
   ```

### Menjalankan Seluruh Test Suite (Phase 1–8 + Wave 10–21 HD-2D)
Proyek dilengkapi **23 skrip uji otomatis** (Unit Test, Multi-Frame Runtime Physics Simulation, BFS Reachability Audit, Refine/Endow, Growtopia Drawer / Archetypes, RO Pet Companions, Endless Spire / AI Mercenaries / Codex, Wave 18 Weather/Bounty, & Wave 19–21 HD-2D Zoom-Out / Architecture / Camera Audit):
```bash
for t in \
  tests/test_phase_1.gd tests/test_phase_2.gd tests/test_phase_3.gd \
  tests/test_phase_4.gd tests/test_phase_5.gd tests/test_phase_6.gd \
  tests/test_phase_7.gd tests/test_phase_8.gd \
  tests/runtime_validation_phase_3.gd tests/runtime_validation_phase_4.gd \
  tests/runtime_validation_phase_5.gd tests/runtime_validation_phase_6.gd \
  tests/runtime_validation_phase_7.gd tests/runtime_validation_phase_8.gd \
  tests/test_class_and_skill_tree.gd tests/test_intro_cutscene.gd \
  tests/test_ragnarok_expansion.gd tests/test_ro_dungeons_and_refine.gd \
  tests/test_growtopia_inventory_and_archetypes.gd \
  tests/test_pets_and_life_skills.gd \
  tests/test_endless_tower_mercenary_codex.gd \
  tests/test_wave18_polish_weather_bounty.gd \
  tests/test_world_25d_camera_and_ui.gd; do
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
