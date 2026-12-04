# Phase 6 Post-Review Critical & Medium Fixes Report

**Tanggal:** 2026-12-04  
**Engine:** Godot 4.7.2.stable.official (`ed1daf0bf`)  
**Branch:** `main`  
**Base Commit:** `8e1d9dd63d5669257ef13817939feaf9564e5d55`  
**Status:** **APPROVED** (Self-reviewed & Headless-Tested; 884/884 assertions PASS across 10 suites)

---

## A. Summary

- **Tujuan:** Menuntaskan seluruh temuan review Phase 6 pada Bagian 7 `PETUALANG_UNTIDAR_MASTER_CONTEXT_FOR_ANTIGRAVITY.md` (3 critical blockers + 2 medium findings + tambahan regression tests) serta menyinkronkan dokumentasi proyek dan memulihkan regresi working-tree pada 3 state Player.
- **Hasil Utama:**
  1. **Fix 7.1 (Critical) — Duplicate Enemy Kill Progress:** `QuestManager` kini hanya berlangganan satu sinyal kanonis `EventBus.enemy_defeated_at` (dengan cache deduplikasi bounded `MAX_PROCESSED_ENEMY_CACHE = 256` berbasis `enemy_instance_id`). Sinyal legacy `EventBus.enemy_defeated` tetap dipancarkan oleh `BaseEnemy` demi kompatibilitas Phase 4–5 tanpa menyebabkan penghitungan ganda. `QuestData.is_valid()` dan `QuestManager.register_quest()` juga kini menolak duplikasi `objective_id`.
  2. **Fix 7.2 (Critical) — Atomic Quest Reward Transaction:** Ditambahkan `InventoryManager.validate_batch_item_entry()`, `can_add_items_batch()`, dan `add_items_atomic()` dengan snapshot rollback penuh serta penundaan sinyal `item_collected` hingga seluruh batch berhasil. `QuestManager.claim_reward()` kini menolak klaim jika `InventoryManager` null (saat ada reward item), `CharacterStats` null (saat ada reward EXP), item invalid, tas penuh, atau `add_item()` gagal di tengah batch — tanpa memberikan EXP maupun mengubah status menjadi `REWARD_CLAIMED`.
  3. **Fix 7.3 (Critical) — Transactional Dungeon Key & Scene Transition:** `SceneManager` menambahkan `validate_scene_path()` (memastikan resource benar-benar `PackedScene` yang `can_instantiate()`), memeriksa `Error` dari `get_tree().change_scene_to_packed()`, memulihkan `target_spawn_point_id` saat gagal, mengembalikan `bool`, serta mendukung callback `on_committed` / `on_failed` dan sinyal `transition_succeeded` / `transition_failed`. `DungeonDoor` hanya mengonsumsi `dungeon_key` dan membuka kunci di dalam `on_committed` setelah transisi terkonfirmasi berhasil, dengan guard `_is_transition_pending` terhadap input berulang.
  4. **Fix 7.4 (Medium) — Immutable Shared `DialogueData` & `quest_to_complete` Audit:** `NPC._on_interacted()` tidak lagi menulis ke `default_dialogue.quest_to_give`; konteks quest dilewatkan via parameter runtime `DialogueUI.open_dialogue(..., override_quest_to_give, override_quest_to_complete)`. Kontrak `quest_to_complete` diimplementasikan secara aman: hanya menyelesaikan quest yang `ACTIVE` dan seluruh objektifnya benar-benar telah terpenuhi.
  5. **Fix 7.5 (Medium) — Boss Phase 2 Distinct Attack Pattern:** Ditambahkan `BossAttackState` (turunan `EnemyAttackState`) pada `BossEnemy` & `scenes/enemy/boss_enemy.tscn`. Fase 1 menjalankan `SINGLE_STRIKE` standar; Fase 2 (HP $\le 50\%$) beralih ke `ENRAGE_LUNGE_SLAM` (dash-lunge fisika aman 190 px/s via `VelocityComponent` + `move_and_slide()`, diikuti shockwave slam 360° radius 28 px, 35 damage, 200 knockback, serta pemulihan hitbox otomatis saat recovery/`exit()`).
  6. **Audit Temuan Working Tree & Minor UI Fix:** Memulihkan parameter `, delta` yang sempat terhapus (uncommitted) pada `player_idle_state.gd`, `player_move_state.gd`, dan `player_roll_state.gd` (yang sebelumnya menyebabkan 2 kegagalan di `runtime_validation_phase_4.gd`), serta memperbaiki koneksi sinyal `quest_progress_updated` dan pembacaan aman Dictionary `get()` di `QuestUI`.
- **Status:** **APPROVED**. Seluruh Phase 6 Approval Gate terpenuhi. Siap melanjutkan ke Phase 7 (UI & Persistence).

---

## B. Repository State

- **Branch:** `main`
- **Commit Sebelum Perubahan:** `8e1d9dd63d5669257ef13817939feaf9564e5d55` (`feat(quest): implement quest system, dungeon key, boss, and dialogue`)
- **Commit Sesudah Perubahan:** Belum di-commit (sesuai aturan Git Bagian 2.3 & 15.8).
- **Working Tree:** Terdapat perubahan Phase 6 fixes (belum di-stage/commit), perubahan trailing newline/UID bawaan editor sebelumnya, serta file untracked milik pengguna (`PETUALANG_UNTIDAR_MASTER_CONTEXT_FOR_ANTIGRAVITY.md`, `node_2d.tscn`) yang tidak disentuh.

---

## C. Files Changed

### File Baru
- `scripts/enemy/states/boss_attack_state.gd` (+ `.uid`): State serangan khusus Boss dengan pola Fase 1 `SINGLE_STRIKE` dan Fase 2 `ENRAGE_LUNGE_SLAM`.
- `docs/reports/2026-12-04-phase-6-review-fixes.md`: Laporan perbaikan ini.

### File Dimodifikasi
- `scripts/resources/quest_data.gd`: Penolakan duplikasi `objective_id` pada `is_valid()`.
- `scripts/systems/quest_manager.gd`: Berlangganan satu event kanonis `enemy_defeated_at`, cache deduplikasi bounded `MAX_PROCESSED_ENEMY_CACHE = 256`, validasi `register_quest()`, dan klaim hadiah atomik penuh.
- `scripts/systems/inventory_manager.gd`: Penambahan `validate_batch_item_entry()`, `can_add_items_batch()`, `add_items_atomic()` dengan rollback penuh & penundaan side-effect `item_collected`, serta guard non-stackable `max_stack != 1`.
- `scripts/autoload/scene_manager.gd`: Penambahan `validate_scene_path()`, return `bool`, pengecekan `Error` dari `change_scene_to_packed()`, pemulihan `target_spawn_point_id`, sinyal `transition_succeeded`/`transition_failed`, dan callback `on_committed`/`on_failed`.
- `scripts/objects/dungeon_door.gd`: Validasi `PackedScene` nyata, guard `_is_transition_pending`, konsumsi kunci & unlock hanya pada `on_committed`.
- `scripts/resources/dialogue_data.gd`: Dokumentasi kontrak immutability, `quest_to_give`, dan `quest_to_complete`.
- `scripts/entities/npc.gd`: Penghapusan mutasi `default_dialogue.quest_to_give`, pengiriman konteks quest runtime ke `DialogueUI`, dan guard anti double-interact saat dialog sedang aktif.
- `scripts/ui/dialogue_ui.gd`: Konteks quest runtime terpisah di `open_dialogue()` & `close_dialogue()`, guard anti double-open, dan implementasi konsisten `quest_to_complete`.
- `scripts/enemy/boss_enemy.gd` & `scenes/enemy/boss_enemy.tscn`: Integrasi `BossAttackState`, enum `AttackPattern`, parameter Phase 2 Lunge-Slam, sinyal `attack_pattern_started` & `slam_shockwave_triggered`.
- `scripts/ui/quest_ui.gd`: Perbaikan sinyal `quest_progress_updated` dan akses aman `item_rew.get(...)`.
- `scripts/player/states/player_idle_state.gd`, `player_move_state.gd`, `player_roll_state.gd`: Pemulihan argumen `, delta` pada `apply_to_body(player, delta)`.
- `tests/test_phase_6.gd` & `tests/runtime_validation_phase_6.gd`: Penambahan regression unit & runtime tests untuk seluruh item Bagian 7.1–7.6.
- `docs/development/roadmap.md`, `docs/architecture/technical-architecture.md`, `docs/decisions/technical-decisions.md`, `README.md`: Sinkronisasi status, arsitektur, ADR-023–025, dan indeks laporan.

### File Dihapus
- Tidak ada file yang dihapus.

---

## D. Architecture & Compatibility

- **Backward Compatibility:** 100% kompatibel dengan seluruh API Phase 1–5 (`EventBus.enemy_defeated` tetap dipancarkan untuk consumer lama; `SceneManager.change_scene_with_spawn()` & `DialogueUI.open_dialogue()` hanya menambah parameter opsional dengan default value; return `bool` dari `SceneManager` aman diabaikan oleh pemanggil lama).
- **Decoupling:** `QuestManager` tidak lagi mengakses `InventoryManager._slots` secara langsung; seluruh logika batch kapasitas dan rollback dikelola oleh `InventoryManager`.

---

## E. Testing (Headless Godot 4.7.2)

- **Versi Godot:** `4.7.2.stable.official.ed1daf0bf`
- **Mode Pengujian:** Headless CLI (`godot --headless -s <suite>`)
- **Command:**
  ```bash
  for f in \
    tests/test_phase_1.gd tests/test_phase_2.gd \
    tests/test_phase_3.gd tests/runtime_validation_phase_3.gd \
    tests/test_phase_4.gd tests/runtime_validation_phase_4.gd \
    tests/test_phase_5.gd tests/runtime_validation_phase_5.gd \
    tests/test_phase_6.gd tests/runtime_validation_phase_6.gd; do
    godot --headless -s "$f"
  done
  ```
- **Hasil Pengujian Lengkap (10 Suites):**

| Suite | Passed | Failed | Exit Code |
| :--- | :---: | :---: | :---: |
| `tests/test_phase_1.gd` | 45 | 0 | 0 |
| `tests/test_phase_2.gd` | 73 | 0 | 0 |
| `tests/test_phase_3.gd` | 91 | 0 | 0 |
| `tests/runtime_validation_phase_3.gd` | 78 | 0 | 0 |
| `tests/test_phase_4.gd` | 97 | 0 | 0 |
| `tests/runtime_validation_phase_4.gd` | 47 | 0 | 0 |
| `tests/test_phase_5.gd` | 182 | 0 | 0 |
| `tests/runtime_validation_phase_5.gd` | 58 | 0 | 0 |
| `tests/test_phase_6.gd` | 149 | 0 | 0 |
| `tests/runtime_validation_phase_6.gd` | 64 | 0 | 0 |
| **Total Kumulatif (Phase 1–6)** | **884** | **0** | **ALL 0** |

- **Catatan Warning Non-Fatal:** Warning eksisting `Animation 'attack_right'/'hurt_down' not found` pada placeholder `ModularVisuals` dan log expected `push_warning`/`push_error` saat uji negative-path (invalid quest, invalid scene, simulated `ERR_CANT_CREATE`). Tidak ada parse error maupun script error.
- **Test Belum Dijalankan:** Uji perangkat fisik Android, uji Web export di browser nyata, dan inspeksi visual manual animasi/VFX Boss Phase 2.

---

## F. Known Issues & Limitations

- Belum ada VFX partikel/ring shockwave khusus untuk `BossEnemy.slam_shockwave_triggered` (sinyal sudah tersedia untuk dihubungkan ke efek visual/audio di tahap polish).
- `OutdoorTest` masih menampilkan beberapa file working-tree trailing newline & UID dari editor sebelumnya serta file untracked `node_2d.tscn`.
- Uji fisik Android, WebGL browser export, dan persistence save/load (Phase 7) belum dijalankan dan belum boleh diklaim selesai.

---

## G. Git

- **Branch:** `main`
- **Commit Message:** `fix(quest): harden Phase 6 kill tracking, atomic rewards, dungeon transitions, dialogue immutability, and boss phase 2`
- **Approval Status:** **APPROVED** — seluruh Phase 6 Approval Gate terpenuhi (884/884 assertions PASS). Siap memasuki Phase 7 (UI & Persistence).
