# Laporan Evaluasi Model Skinly

Dokumen ini dihasilkan otomatis oleh `ml_training/make_report.py` dari
artefak training. Jangan diedit manual; jalankan ulang skrip setelah training.

## Ringkasan

Model aktif: **app/ml** (MobileNetV2), dibuat `20261119_233639`.

Model mengklasifikasikan **4 kelas** (`combination`, `dry`, `normal`, `oily`) secara langsung. Keputusan akhir memakai **rule-v3**: argmax softmax atas
keempat kelas dengan bobot yang sama. Tidak ada rule-v2, threshold kombinasi,
atau penurunan `combination` dari `P(dry)`/`P(oily)`.

## Model: app/ml

- **Backbone**: MobileNetV2 (`mobilenetv2`)
- **Kelas**: combination, dry, normal, oily
- **Ukuran input**: 224 × 224 piksel
- **Aturan keputusan**: `argmax(softmax) atas kelas 4 kelas` (rule-v3)
- **Artefak**: `app/ml/training_summary_20261119_233639.json`

### Metrik test

| Metrik | Nilai |
| --- | --- |
| Accuracy | 0.5750 |
| Macro-F1 | 0.5768 |
| Loss | 1.0709 |
| Macro-F1 val terbaik | 0.4796 |

### Kalibrasi

| Metrik | Nilai |
| --- | --- |
| Metode | temperature_scaling |
| Temperature | 1.35 |
| ECE sebelum | 0.0544 |
| ECE sesudah | 0.0143 |

### Metrik per kelas

| Kelas | Precision | Recall | F1 | Support |
| --- | --- | --- | --- | --- |
| combination | 0.6264 | 0.7125 | 0.6667 | 80 |
| dry | 0.5255 | 0.4865 | 0.5053 | 148 |
| normal | 0.6147 | 0.6147 | 0.6147 | 218 |
| oily | 0.5207 | 0.5207 | 0.5207 | 121 |

### Confusion matrix

| Aktual \ Prediksi | combination | dry | normal | oily |
| --- | --- | --- | --- | --- |
| **combination** | 57 | 7 | 6 | 10 |
| **dry** | 10 | 72 | 45 | 21 |
| **normal** | 19 | 38 | 134 | 27 |
| **oily** | 5 | 20 | 33 | 63 |

### Komposisi dataset

| Split | combination | dry | normal | oily | Total |
| --- | --- | --- | --- | --- | --- |
| train | 492 | 1884 | 2001 | 1578 | 5955 |
| val | 107 | 328 | 369 | 238 | 1042 |
| test | 80 | 148 | 218 | 121 | 567 |

### Status target

| Target | Ambang | Hasil | Status |
| --- | --- | --- | --- |
| Macro-F1 test | >= 0.6 | 0.5768 | FAIL |
| Recall kelas dry | >= 0.45 | 0.4865 | PASS |
| ECE setelah kalibrasi | < 0.1 | 0.0143 | PASS |

## Keterbatasan & catatan

- Dataset test berisi ratusan gambar (lihat komposisi dataset di atas). Selisih beberapa poin persentase belum tentu signifikan secara statistik.
- Foto berasal dari dataset publik dengan kondisi pencahayaan dan kamera terbatas; performa pada foto pengguna nyata bisa berbeda.
- Kelas `combination` kini dilatih sebagai kelas terpisah, tetapi batas visual dengan `dry`/`normal`/`oily` tetap bisa ambigu. Hasil model adalah **kecenderungan**, bukan diagnosis medis.
- Target awal (macro-F1 ≥ 0.60, recall dry ≥ 0.45) mungkin belum tercapai. Jika status `FAIL`, lihat tabel status target di atas dan bagian "Penyebab & rencana perbaikan" di bawah.

## Penyebab target belum tercapai (jika ada)

1. **Kualitas label dataset**: gambar `dry`/`normal` sering sulit dibedakan secara visual (sama-sama tidak berminyak), sehingga batas kelas kabur.
2. **Domain foto**: dataset berisi foto close-up wajah dengan variasi pencahayaan besar; model harus memisahkan tekstur halus.
3. **Ukuran test kecil**: jumlah gambar test terbatas membuat metrik berfluktuasi.
4. **Kemiripan kelas**: `combination` dan `dry`/`normal`/`oily` saling tumpang tindih secara visual, sehingga butuh data dan augmentasi memadai.

Rencana perbaikan lanjutan (di luar cakupan iterasi ini):

- Uji backbone lain (EfficientNetB0/B3) dan bandingkan pada test set yang sama.
- Tambah data `dry`/`normal` yang benar-benar ambigu (mis. kulit kombinasi).
- Terapkan label smoothing atau mixup untuk meredam label noise.
- Kumpulkan test set lokal dari pengguna nyata dengan label dermatologis.

## Penggunaan yang disarankan

Skinly adalah alat bantu edukasi perawatan kulit, **bukan** pengganti diagnosis dokter. Tampilkan selalu probabilitas per kelas dan ingatkan pengguna bahwa hasil dapat salah. Jangan gunakan untuk keputusan medis.
