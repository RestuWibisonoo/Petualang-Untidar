# Deployment & Export Guide — Petualang Untidar

**Engine:** Godot 4.7.2 (`GL Compatibility`)  
**Target Platform:** Web (HTML5/WebGL 2.0) & Android (APK / AAB)  
**Preset File:** `export_presets.cfg`

---

## 1. Prasyarat Export Templates (Godot 4.7.2)

Sebelum menjalankan export release, pasang Export Templates resmi Godot 4.7.2:
1. Buka **Godot Editor 4.7.2** → **Editor** → **Manage Export Templates...** → **Download and Install**.
2. Template akan tersimpan di:
   - macOS: `~/Library/Application Support/Godot/export_templates/4.7.2.stable/`
   - Linux: `~/.local/share/godot/export_templates/4.7.2.stable/`
   - Windows: `%APPDATA%\Godot\export_templates\4.7.2.stable\`

---

## 2. Export Web (HTML5 / itch.io / Server Kampus)

Preset `Web` di `export_presets.cfg` dikonfigurasi agar kompatibel luas tanpa memerlukan header khusus server:
- `variant/thread_support=false` (Single-threaded WASM — berjalan langsung di itch.io, GitHub Pages, maupun web server standar tanpa COOP/COEP).
- `html/canvas_resize_policy=2` (Responsif menyesuaikan ukuran jendela browser sambil menjaga rasio 640×360 pixel-perfect).
- `progressive_web_app/enabled=true` (mendukung mode PWA).
- `exclude_filter` membuang `tests/*`, `docs/*`, dan skrip dev agar ukuran `.pck` ringan dan waktu muat awal cepat (< 10 detik).

### Build via CLI:
```bash
chmod +x scripts/tools/build_release.sh
./scripts/tools/build_release.sh web
```

### Uji Lokal di Browser:
```bash
python3 -m http.server 8080 --directory builds/web
# Buka http://localhost:8080 di Chrome / Firefox / Safari
```

### Checklist Verifikasi Web Browser (Manual):
- [ ] Waktu muat awal < 10 detik.
- [ ] Audio terbuka otomatis saat klik/ketuk pertama (`AudioManager.unlock_audio()`).
- [ ] Save & Load bekerja via IndexedDB (`user://savegame.json`).
- [ ] Fitur **Cadangan Web (Base64)** di Pause Menu berhasil Ekspor, Salin, dan Impor ulang setelah reload halaman.
- [ ] Tidak ada error WebGL 2.0 pada Developer Console.

---

## 3. Export Android (APK & AAB)

Preset `Android (APK)` (untuk uji sideload/QA) dan `Android (AAB)` (untuk Google Play Store):
- Package ID: `com.untidar.petualanguntidar`
- Arsitektur: `arm64-v8a` & `armeabi-v7a`
- SDK: `min_sdk=24` (Android 7.0+), `target_sdk=35`
- Orientasi: `sensor_landscape`, immersive mode & edge-to-edge aktif, dengan safe-area cutout padding di `GameplayHUD`.
- Frame rate cap otomatis `Engine.max_fps = 60` di Android untuk mencegah thermal throttling.
- Auto-pause otomatis saat aplikasi di-background atau menerima panggilan telepon (`NOTIFICATION_APPLICATION_PAUSED`).

### Prasyarat Android Build:
1. Pasang Android SDK (API 35) & OpenJDK 17, lalu atur path pada **Editor Settings → Export → Android**.
2. Buat keystore release lokal (**JANGAN pernah commit file `.keystore` / `.jks` ke Git**, sudah diabaikan di `.gitignore`):
   ```bash
   keytool -genkey -v -keystore release.keystore -alias petualang_untidar \
     -keyalg RSA -keysize 2048 -validity 10000
   ```
3. Build via CLI:
   ```bash
   ./scripts/tools/build_release.sh android-apk
   # atau untuk Play Store:
   ./scripts/tools/build_release.sh android-aab
   ```

### Checklist Verifikasi Perangkat Fisik Android (Manual):
- [ ] Stabil di 60 FPS pada ponsel Android mid-range (profil via Godot Profiler).
- [ ] Virtual joystick dinamis dan tombol aksi sentuh (`Attack`, `Dodge`, `Interact`, `Inventory`, `Quest`, `Potion`, `Pause`) responsif dan tidak tertutup notch/cutout.
- [ ] Teks HUD, DialogueUI, InventoryUI, dan QuestUI terbaca jelas.
- [ ] Menekan tombol Home / menerima panggilan telepon memicu auto-pause (`GameState.PAUSED`) dan game dapat dilanjutkan dengan mulus.
- [ ] Save game tetap tersimpan setelah aplikasi ditutup paksa dan dibuka kembali.
