# Visualisasi Evaluasi Model Skinly

- Model: `mobilenetv2`
- Dibuat: `20261119_233639`
- Kelas: combination, dry, normal, oily
- Aturan: `rule-v3`
- Sumber: `app/ml/training_summary_20261119_233639.json`

## Metrik Utama

| Metrik | Nilai |
| --- | --- |
| Accuracy | 57.5% |
| Macro-F1 | 0.5768 |
| Test Loss | 1.0709 |
| ECE setelah kalibrasi | 0.0143 |

## Confusion Matrix

![Confusion matrix](visualisasi_model.png)

## Metrik per Kelas

| Kelas | Precision | Recall | F1 | Support |
| --- | --- | --- | --- | --- |
| combination | 0.6264 | 0.7125 | 0.6667 | 80 |
| dry | 0.5255 | 0.4865 | 0.5053 | 148 |
| normal | 0.6147 | 0.6147 | 0.6147 | 218 |
| oily | 0.5207 | 0.5207 | 0.5207 | 121 |

Dashboard interaktif: [visualisasi_model.html](visualisasi_model.html)
