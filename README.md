# Petualang-Untidar

Game 2D Top-down Action Adventure RPG bertema petualangan Universitas Tidar (Untidar).

## Spesifikasi Teknis
- **Game Engine:** Godot Engine 4.7.2
- **Bahasa Pemrograman:** GDScript (Strict Typing 2.0)
- **Renderer:** GL Compatibility (OpenGL ES 3.0 / WebGL 2.0)
- **Target Platform:** Web (HTML5/Wasm) & Android (APK/AAB)
- **Gaya Visual:** 2D Pixel Art
- **Sistem Gerakan:** 8-Directional Movement
- **Karakter:** Modular Customization Rig (Body, Hair, Clothes, Armor, Accessories, Weapon)

## Dokumentasi Proyek
Seluruh dokumentasi teknis, audit, dan perencanaan proyek tersedia di direktori [`docs/`](docs/):
- **[Project Audit Report](docs/reports/2026-11-06-project-audit.md)**: Evaluasi kondisi awal konfigurasi dan engine.
- **[Technical Architecture](docs/architecture/technical-architecture.md)**: Arsitektur sistem game, hierarki scene, Autoload, data resource, dan modular rig.
- **[Development Roadmap](docs/development/roadmap.md)**: Rencana 8 fase pengembangan dari Phase 1 hingga rilis.
- **[Technical Decision Log (ADR)](docs/decisions/technical-decisions.md)**: Catatan keputusan teknis dan alasannya.
- **[Character Asset Standard](docs/art/character-asset-standard.md)**: Standar kanvas 32x32, pivot, layout spritesheet 10 layer modular.
- **[Phase 1 Implementation Report](docs/reports/2026-11-06-phase-1-project-foundation.md)**: Laporan implementasi fondasi engine, input, autoload, dan core components.
- **[Phase 2 Implementation Report](docs/reports/2026-11-06-phase-2-character-foundation.md)**: Laporan implementasi karakter utama, modular visuals, FSM, dan kontrol sentuh.
- **[Phase 3 Implementation Report](docs/reports/2026-11-06-phase-3-world-exploration.md)**: Laporan implementasi TileMapLayer, Y-Sort depth sorting, interaksi objek, dan transisi antar-level.
- **[Phase 4 Implementation Report](docs/reports/2026-11-06-phase-4-combat-system.md)**: Laporan implementasi sistem combat real-time, combo, knockback, dan AI musuh.
- **[Phase 5 Implementation Report](docs/reports/2026-11-07-phase-5-loot-and-progression.md)**: Laporan implementasi inventory, equipment, loot table, EXP, dan stat progression.
- **[Phase 6 Implementation Report](docs/reports/2026-11-08-phase-6-quest-and-dungeon-system.md)**: Laporan implementasi awal sistem quest, NPC dialogue, dungeon key, dan boss.
- **[Phase 6 Post-Review Fixes Report](docs/reports/2026-12-04-phase-6-review-fixes.md)**: Laporan perbaikan temuan audit Phase 6 (single kill event, atomic rewards, transactional dungeon door, immutable dialogue, dan Boss Phase 2 Lunge-Slam).
- **[Phase 7 Implementation Report](docs/reports/2026-12-04-phase-7-ui-and-persistence.md)**: Laporan implementasi Gameplay HUD, Minimap, Menu Flow (Main/Pause/Settings/Game Over), `DataManager` Save/Load JSON ber-checksum SHA-256, Web Base64 Backup, dan persistensi antar-scene.
- **[Phase 8 Deployment & Optimization Report](docs/reports/2026-12-04-phase-8-deployment-and-optimization.md)**: Laporan konfigurasi export Web/Android, optimasi lifecycle & kebocoran sinyal, verifikasi `.pck`, dan benchmark runtime.
- **[Export & Release Guide](docs/deployment/export-and-release-guide.md)**: Panduan build Web (HTML5) & Android (APK/AAB) serta checklist QA perangkat nyata.

## Lisensi & Hak Cipta
Hak Cipta (c) 2026 Tim Pengembang Petualang Untidar.

