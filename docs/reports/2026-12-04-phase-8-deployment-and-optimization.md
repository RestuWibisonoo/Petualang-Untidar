# Phase 8 Implementation Report — Deployment & Optimization

**Tanggal:** 2026-12-04  
**Engine:** Godot 4.7.2.stable.official (`ed1daf0bf`)  
**Branch:** `main`  
**Base Commit:** `0582a47`  
**Status:** **TESTED (Pending Device & Export-Template QA)** — 1,068/1,068 headless assertions PASS across 14 suites; `.pck` export terverifikasi 427 KB.

---

## A. Summary

- **Tujuan:** Menyiapkan pipeline rilis Web (HTML5/WebGL 2.0) dan Android (APK/AAB), menerapkan proteksi lifecycle mobile/Web (auto-pause panggilan telepon, 60 FPS cap, audio auto-unlock), membersihkan kebocoran koneksi sinyal UI, serta menambahkan utilitas profiling & benchmark memori.
- **Hasil Utama:**
  1. **Export Presets (`export_presets.cfg`):** 3 preset siap rilis (`Web`, `Android (APK)`, `Android (AAB)`), single-threaded WebGL tanpa syarat COOP/COEP, `exclude_filter` memisahkan file dev/test/docs, tanpa hardcoded keystore secret. Terverifikasi langsung oleh Godot CLI `godot --headless --export-pack "Web"` menghasilkan bundle `.pck` **427 KB**.
  2. **Mobile/Web Lifecycle & Optimization:**
     - `GameManager`: `Engine.max_fps = 60` di mobile + auto-pause aman saat `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_WM_GO_BACK_REQUEST`, dan `NOTIFICATION_APPLICATION_FOCUS_OUT`.
     - `AudioManager`: Auto-unlock audio Web/Mobile pada input pertama user (`_input` → `unlock_audio()`).
     - `InventoryUI`: Perbaikan kebocoran sinyal lambda anonim berulang saat `open_ui()` dipanggil berkali-kali.
     - `RuntimeProfiler`: Utilitas telemetri memori statis, node count, orphan count, dan draw calls.
     - `project.godot` & `.gitignore`: Aktivasi `import_etc2_astc=true` dan proteksi ignore untuk `builds/`, `*.apk`, `*.aab`, `*.keystore`, `*.jks`.
  3. **Tooling & Panduan Rilis:** `scripts/tools/build_release.sh` dan `docs/deployment/export-and-release-guide.md`.

---

## B. Testing (Headless Godot 4.7.2)

- **CLI PCK Verification:** `godot --headless --export-pack "Web" /tmp/petualang_untidar_verify.pck` → Exit Code `0`, ukuran paket **427 KB**.
- **Automated Regression (14 Suites, Phase 1–8):**
  - Phase 1–7 (12 suites): **1,011 / 1,011 PASS**
  - `tests/test_phase_8.gd`: **44 / 44 PASS**
  - `tests/runtime_validation_phase_8.gd`: **13 / 13 PASS**
  - **Total Kumulatif:** **1,068 / 1,068 assertions PASS (0 failures, 0 script errors)**

---

## C. Pending Manual QA (Jujur & Belum Diklaim Selesai)

- Export Templates Godot 4.7.2 belum terpasang pada mesin lokal (`~/Library/Application Support/Godot/export_templates/` kosong), sehingga binary final `.html/.wasm` dan `.apk/.aab` belum dibangkitkan.
- Uji fisik perangkat Android (60 FPS profiling, touch controls, notch/cutout, panggilan telepon) dan uji browser Web nyata belum dijalankan — seluruh checklist pengujian tersedia pada `docs/deployment/export-and-release-guide.md`.
