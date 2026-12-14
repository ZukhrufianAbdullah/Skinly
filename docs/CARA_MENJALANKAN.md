# Cara Menjalankan Skinly (HP Android & Chrome)

Panduan ringkas. Detail troubleshooting ada di [`mobile/README.md`](../mobile/README.md).

---

## 0. Prasyarat yang sudah dipakai proyek

- Backend: Python conda environment `skinly` (TensorFlow 2.21, FastAPI).
- Frontend: Flutter SDK (>= 3.13.2).
- Database: MySQL (Laragon/XAMPP) sudah berjalan dan tabel sudah di-migrate.
- Model aktif: `backend/app/ml/skin_model.keras` + `class_names.json` + `model_meta.json` + `calibration.json`.

---

## 1. Jalankan Backend

### Untuk HP fisik (wajib `0.0.0.0`)
```powershell
cd C:\Users\Lenovo\StudioProjects\Skinly\backend
& "C:\Users\Lenovo\anaconda3\envs\skinly\python.exe" -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### Untuk Chrome di PC (`127.0.0.1` sudah cukup)
```powershell
cd C:\Users\Lenovo\StudioProjects\Skinly\backend
& "C:\Users\Lenovo\anaconda3\envs\skinly\python.exe" -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

Cek: buka `http://localhost:8000/api/v1/health`.
Pastikan `model_loaded: true`, `demo_mode: false`.
Detail model: `http://localhost:8000/api/v1/ml/info`.

> Jangan tutup jendela terminal backend selama aplikasi dipakai.

---

## 2A. Jalankan di HP Android (Wi-Fi sama dengan PC)

1. Cek IP PC:
   ```powershell
   ipconfig
   ```
   Catat **IPv4 Address** (mis. `192.168.1.15`).

2. Izinkan port 8000 di Windows Firewall (centang *Private networks* saat popup muncul, atau:
   ```powershell
   New-NetFirewallRule -DisplayName "Skinly Backend 8000" -Direction Inbound -LocalPort 8000 -Protocol TCP -Action Allow
   ```
   jalankan sebagai Administrator).

3. Tes dari browser HP:
   ```
   http://192.168.1.15:8000/api/v1/health
   ```
   Harus muncul JSON. Kalau gagal: cek backend, `--host 0.0.0.0`, firewall, dan pastikan HP/PC satu jaringan (hindari *client isolation* kampus — pakai hotspot HP).

4. Pilih salah satu:

   **Opsi 1 — Wireless debugging (Android 11+, hot reload):**
   ```powershell
   $adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
   & $adb pair <IP-HP>:<port-pairing> <kode-6-digit>
   & $adb connect <IP-HP>:<port-koneksi>
   cd C:\Users\Lenovo\StudioProjects\Skinly\mobile
   flutter run --dart-define=API_BASE_URL=http://192.168.1.15:8000
   ```

   **Opsi 2 — Build APK lalu kirim ke HP:**
   ```powershell
   cd C:\Users\Lenovo\StudioProjects\Skinly\mobile
   flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.15:8000
   ```
   File: `mobile\build\app\outputs\flutter-apk\app-release.apk`.
   Kirim via Google Drive/WhatsApp, lalu install di HP (izinkan *Install unknown apps*).

> `API_BASE_URL` di-*compile* saat build. Kalau IP PC berubah, build ulang dengan IP baru.

---

## 2B. Jalankan di Chrome (Web)

Backend harus tetap berjalan di port 8000.

```powershell
cd C:\Users\Lenovo\StudioProjects\Skinly\mobile
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

Atau build statis:
```powershell
flutter build web --dart-define=API_BASE_URL=http://localhost:8000
cd build\web
python -m http.server 8080
```
Lalu buka `http://localhost:8080`.

> Di Chrome, upload file/galeri lebih reliable daripada kamera langsung. Beri izin kamera saat diminta.

---

## 3. Login uji

| Email | Password |
| --- | --- |
| `testuser@skinly.local` | `Test12345` |

Bisa juga daftar akun baru lewat aplikasi.

---

## 4. Evaluasi model (notebook `.ipynb`)

File: `backend/ml_training/evaluasi_model.ipynb`. Notebook ini **sudah dijalankan** dan grafiknya tersimpan langsung di dalam file, jadi bisa dibuka tanpa menjalankan ulang.

```powershell
cd C:\Users\Lenovo\StudioProjects\Skinly\backend
& "C:\Users\Lenovo\anaconda3\envs\skinly\python.exe" -m jupyter notebook ml_training/evaluasi_model.ipynb
```

Pilih kernel **Python (skinly)**. Jika belum terdaftar:
```powershell
& "C:\Users\Lenovo\anaconda3\envs\skinly\python.exe" -m ipykernel install --user --name skinly --display-name "Python (skinly)"
```

Visualisasi yang ada di notebook:
1. Komposisi dataset train/val/test per kelas.
2. Precision / recall / F1 per kelas.
3. Confusion matrix test set.
4. Contoh gambar yang salah diprediksi.
5. Reliability diagram sebelum/sesudah kalibrasi temperature.
6. Grafik perbandingan metrik antar eksperimen.

Kalau ingin menghitung ulang setelah mengubah `MODEL_DIR`, pilih **Run All**. Dependensi sudah terpasang; untuk environment baru jalankan
`& "C:\Users\Lenovo\anaconda3\envs\skinly\python.exe" -m pip install -r ml_training/requirements-train.txt`.

---

## 5. Catatan scan kamera

Threshold validasi sudah dilonggarkan di `backend/.env`:
```
MIN_BRIGHTNESS=25
MIN_SHARPNESS=25
FACE_DETECTION_ENABLED=true
```
Area kulit minimal juga diturunkan dari 10% menjadi 5%. Foto dengan pencahayaan rumah dan sedikit goyangan tetap diterima. Restart backend setelah mengubah `.env`.
