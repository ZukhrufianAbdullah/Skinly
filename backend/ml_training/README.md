# Panduan Dataset untuk Training Model Skinly

## Tentang Model
Skinly menggunakan **MobileNetV2** (default) atau **EfficientNetB0** (opsional) dengan transfer learning dari pretrained ImageNet untuk mengklasifikasikan **4 kelas**:
- **Normal** - Kulit seimbang
- **Oily** - Kulit berminyak
- **Dry** - Kulit kering
- **Combination** - Kulit kombinasi (T-zone berminyak, pipi kering)

Kelas **Combination** kini **dilatih langsung** sebagai kelas keempat. Keputusan akhir memakai **rule-v3**: argmax softmax atas keempat kelas dengan bobot yang sama, dan `confidence` = probabilitas kelas terpilih. Tidak ada `combination_score` atau aturan khusus per label.

> Backend hanya menerima model 4 kelas dengan rule-v3 (argmax softmax). Jika `class_names.json` bukan `combination/dry/normal/oily`, backend masuk mode demo agar tidak menghasilkan prediksi yang bias.

## Struktur Dataset

```
backend/dataset/
├── train/
│   ├── combination/    ← Foto kulit kombinasi untuk training
│   ├── dry/            ← Foto kulit kering untuk training
│   ├── normal/         ← Foto kulit normal untuk training
│   └── oily/           ← Foto kulit berminyak untuk training
├── val/
│   ├── combination/
│   ├── dry/
│   ├── normal/
│   └── oily/
└── test/
    ├── combination/
    ├── dry/
    ├── normal/
    └── oily/
```

Nama split `valid` juga didukung (otomatis diperlakukan sebagai `val`), dan nama kelas boleh berhuruf besar (`Combination`, `Dry`, `Normal`, `Oily`) saat masih di folder sumber — skrip persiapan akan menormalkannya.

Skrip persiapan juga mendukung **folder flat ala Roboflow**, yaitu gambar langsung berada di `train/`, `valid/`, `test/` dengan label di prefix nama file (`combination_-_xxx.jpg`, `dry_-_xxx.jpg`, dst.).

## Sumber Dataset Publik

### 1. Oily-Dry-Normal-Combination Skin Types Dataset (Kaggle)
**Direkomendasikan** - Dataset sudah diberi label dan tersedia publik.
- URL: https://www.kaggle.com/datasets/shakyadissanayake/oily-dry-and-normal-skin-types-dataset
- Berisi 4 kelas: oily, dry, normal, combination
- Struktur folder: `train/`, `valid/`, `test/` masing-masing berisi `Combination/`, `Dry/`, `Normal/`, `Oily/`

### 2. Skin Type Dataset (Roboflow)
- URL: https://universe.roboflow.com/skin-type
- Struktur flat: gambar di `train/`, `valid/`, `test/` dengan label pada prefix nama file
- Tambahan bagus untuk memperkuat kelas `combination`

### 3. ISIC Archive (dermoscopy images)
- URL: https://www.isic-archive.com/
- Dataset kulit medis dengan kualitas tinggi (butuh adaptasi)

### 4. DermNet NZ
- URL: https://dermnetnz.org/
- Gambar kondisi kulit dengan lisensi untuk penelitian

## Ketentuan Foto yang Baik

Foto yang bagus untuk training:
- ✅ Wajah menghadap depan (frontal)
- ✅ Pencahayaan alami atau indoor yang merata
- ✅ Fokus tajam pada area kulit wajah
- ✅ Tanpa filter atau efek berlebihan
- ✅ Resolusi minimal 224x224 piksel (lebih besar lebih baik)

Foto yang DIHINDARI:
- ❌ Buram atau out of focus
- ❌ Terlalu gelap atau overexposed
- ❌ Dengan makeup tebal yang menutupi kondisi kulit
- ❌ Wajah miring lebih dari 45 derajat
- ❌ Filter kamera yang mengubah tekstur kulit

## Jumlah Data yang Disarankan

| Split | Per Kelas | Total |
|-------|-----------|-------|
| Train | 500-1000+ | 1500-3000+ |
| Val   | 100-200   | 300-600   |
| Test  | 100-200   | 300-600   |

Semakin banyak data, semakin baik akurasi model. Minimal 200 gambar per kelas untuk hasil yang dapat diandalkan.

## Cara Membagi Dataset

Jika kamu hanya memiliki satu folder data (belum terbagi):

```python
# Script helper untuk membagi dataset
import os, shutil, random
from pathlib import Path

def split_dataset(source_dir, output_dir, ratios=(0.7, 0.15, 0.15), seed=42):
    random.seed(seed)
    splits = ["train", "val", "test"]
    
    for class_name in os.listdir(source_dir):
        class_path = Path(source_dir) / class_name
        if not class_path.is_dir():
            continue
            
        images = list(class_path.glob("*.jpg")) + list(class_path.glob("*.png"))
        random.shuffle(images)
        
        n = len(images)
        n_train = int(n * ratios[0])
        n_val = int(n * ratios[1])
        
        splits_data = {
            "train": images[:n_train],
            "val": images[n_train:n_train+n_val],
            "test": images[n_train+n_val:],
        }
        
        for split, split_images in splits_data.items():
            out_dir = Path(output_dir) / split / class_name
            out_dir.mkdir(parents=True, exist_ok=True)
            for img in split_images:
                shutil.copy(img, out_dir / img.name)

# Penggunaan:
# split_dataset("raw_dataset", "dataset")
```

## Cara Menjalankan Training

```bash
# 1. Aktifkan environment
conda activate skinly

# 2. Install TensorFlow (tidak termasuk requirements.txt)
pip install tensorflow==2.21.0

# 3. Pergi ke folder backend
cd backend

# 4. Siapkan dataset: normalisasi, buang duplikat, tulis leak report
#    (Jika --source diabaikan, skrip otomatis memakai ../Oily-Dry-Normal-Combination-Skin-Types)
python ml_training/prepare_dataset.py --source "../Oily-Dry-Normal-Combination-Skin-Types" --dest dataset --clean

# 4b. Periksa ulang kebocoran (opsional, prioritas test > val > train)
python ml_training/prepare_dataset.py --check-leak --dest dataset

# 5. Jalankan training (default MobileNetV2)
python ml_training/train.py

# Opsional: atur durasi training
python ml_training/train.py --epochs-phase1 5 --epochs-phase2 3

# Opsional: coba backbone EfficientNetB0
python ml_training/train.py --backbone efficientnetb0

# Opsional: lewati kalibrasi temperature scaling
python ml_training/train.py --no-calibration

# Opsional: training eksperimen ke folder terpisah dengan augmentasi lebih kuat
python ml_training/train.py --output-dir app/ml_v2 \
  --epochs-phase1 10 --epochs-phase2 18 --fine-tune-layers 60 \
  --label-smoothing 0.08 --mixup-alpha 0.20

# Opsional: control learning rate, dropout, dan regularization secara manual
python ml_training/train.py --output-dir app/ml_v3 \
  --lr-phase2 1e-5 --dropout 0.35 --label-smoothing 0 --mixup-alpha 0 \
  --fine-tune-layers 60

# Opsional: lanjutkan fine-tuning dari model produksi yang sudah ada.
# Baseline macro-F1 val dari model awal disimpan; checkpoint baru hanya dipakai
# bila metrik val benar-benar membaik. Aman untuk eksperimen dataset baru.
python ml_training/train.py --output-dir app/ml_v6_finetune \
  --init-from app/ml/skin_model.keras --epochs-phase1 0 --epochs-phase2 12 \
  --fine-tune-layers 30 --lr-phase2 5e-6 --label-smoothing 0 --mixup-alpha 0

# 6. Model akan disimpan otomatis ke:
#    backend/app/ml/skin_model.keras
#    backend/app/ml/class_names.json
#    backend/app/ml/model_meta.json      (backbone, preprocessing, rule_version)
#    backend/app/ml/calibration.json     (temperature, ECE sebelum/sesudah)
#    backend/app/ml/evaluation_report_*.txt
#    backend/app/ml/training_summary_*.json
```

Training berjalan dua fase:
1. **Fase 1** — base model dibekukan, hanya head klasifikasi yang dilatih.
2. **Fase 2** — fine-tuning `60` layer terakhir dengan learning rate kecil. BatchNormalization tetap dibekukan agar stabil.

Pemilihan model terbaik, early stopping, dan checkpoint memakai **macro-F1 pada val set** (bukan accuracy), sehingga kelas minoritas (mis. `oily`) tidak diabaikan. Checkpoint terbaik dari kedua fase akan dimuat ulang sebelum evaluasi test. Learning rate memakai **cosine decay**, dengan opsi `label smoothing` dan **mixup** untuk meredam label noise dan batas kelas yang ambigu.

Setelah selesai, restart backend (`uvicorn app.main:app --reload`). Cek `GET /api/v1/health` dan pastikan `model_loaded: true` serta `demo_mode: false`.

Training membutuhkan waktu bervariasi:
- Tanpa GPU: 30-60 menit (tergantung ukuran dataset)
- Dengan GPU (NVIDIA): 5-15 menit

## Visualisasi Evaluasi

Skrip `visualize_evaluation.py` menghasilkan dashboard HTML, heatmap confusion matrix PNG, dan ringkasan Markdown tanpa perlu matplotlib:

```bash
# Dari folder backend, memakai training_summary terbaru di app/ml
python ml_training/visualize_evaluation.py

# Atau tentukan model/experimen tertentu
python ml_training/visualize_evaluation.py \
  --summary app/ml_v2/training_summary_20261119_203000.json \
  --out-dir ../docs
```

Output:
- `docs/visualisasi_model.html` — dashboard interaktif
- `docs/visualisasi_model.png` — heatmap confusion matrix
- `docs/visualisasi_model.md` — ringkasan Markdown

## Dependensi Tambahan (Opsional)

Untuk laporan evaluasi lengkap (confusion matrix):
```bash
pip install scikit-learn matplotlib seaborn
```

Untuk membuka notebook evaluasi (`evaluasi_model.ipynb`):
```bash
# Kernel `skinly` sudah terdaftar. Untuk environment baru:
python -m ipykernel install --user --name skinly --display-name "Python (skinly)"
jupyter notebook ml_training/evaluasi_model.ipynb
```
Pilih kernel **Python (skinly)**. Notebook ini sudah dieksekusi dan menyimpan **6 visualisasi**
langsung di file: komposisi dataset, metrik per kelas, confusion matrix, contoh gambar salah
prediksi, reliability diagram, dan grafik perbandingan eksperimen. Jalankan **Run All** hanya
jika ingin menghitung ulang setelah mengubah `MODEL_DIR`.

Dependensi (`matplotlib`, `pandas`, `scikit-learn`, `jupyter`) sudah terpasang di env `skinly`.
Untuk environment baru: `pip install -r ml_training/requirements-train.txt`.

Notebook membaca `app/ml/training_summary_*.json`, memuat ulang model, menghitung metrik test,
ECE, dan perbandingan eksperimen. `ml_v5_mobilenet` dan `ml_v6_finetune` ditolak; `app/ml`
tetap model produksi.

## Tips Training

1. **Cek kebocoran data**: selalu jalankan `--check-leak` setelah menyiapkan dataset. Gambar identik di train dan test membuat skor evaluasi palsu.
2. **Class weighting**: diterapkan otomatis dengan `class_weight_power=0.5` (akar inverse frequency) agar tidak condong ke kelas minoritas. Gunakan `--class-weight-power 1.0` hanya jika ingin inverse frequency penuh.
3. **Augmentasi data**: flip, rotasi, zoom, translasi, brightness, dan contrast diterapkan pada gambar mentah (0-255) sebelum preprocessing backbone.
4. **Transfer learning**: MobileNetV2 pretrained ImageNet cukup ringan; EfficientNetB0 bisa dicoba jika target macro-F1 belum tercapai.
5. **Early stopping & checkpoint**: monitor `val_macro_f1`, bukan `val_accuracy`.
6. **Kalibrasi**: temperature scaling dicari pada val set untuk menurunkan ECE. Nilai temperature dipakai otomatis oleh `app/ml/inference.py`.
7. **Evaluasi**: lihat `evaluation_report_*.txt` untuk classification report dan confusion matrix 4 kelas (`combination`, `dry`, `normal`, `oily`).

## Catatan Privasi

Dataset foto wajah mengandung data pribadi. Pastikan:
- Menggunakan dataset dengan lisensi yang sesuai
- Mendapat persetujuan dari subjek foto jika mengumpulkan sendiri
- Tidak menyebarkan dataset foto wajah tanpa izin
