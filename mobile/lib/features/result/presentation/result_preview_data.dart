import '../../scan/domain/scan_result.dart';

/// Data contoh untuk melihat desain layar Result tanpa scan (hanya debug).
ScanResult dummyScanResult() => const ScanResult(
  skinType: 'oily',
  confidence: 0.82,
  probabilities: {
    'normal': 0.06,
    'oily': 0.82,
    'dry': 0.04,
    'combination': 0.08,
  },
  description:
  'Kulit berminyak menghasilkan sebum berlebih sehingga wajah tampak '
      'mengilap, terutama di area T-zone.',
  routineMorning: [
    RoutineStep(
      step: '1',
      name: 'Pembersih wajah',
      detail: 'Gunakan gentle cleanser berbasis gel.',
    ),
    RoutineStep(
      step: '2',
      name: 'Pelembap ringan',
      detail: 'Pilih tekstur gel yang oil-free.',
    ),
    RoutineStep(
      step: '3',
      name: 'Tabir surya',
      detail: 'SPF 30+ yang tidak lengket.',
    ),
  ],
  routineNight: [
    RoutineStep(
      step: '1',
      name: 'Pembersih wajah',
      detail: 'Bersihkan sisa sebum dan debu.',
    ),
    RoutineStep(
      step: '2',
      name: 'Serum niacinamide',
      detail: 'Membantu mengontrol minyak.',
    ),
  ],
  products: [
    ProductRecommendation(
      name: 'Gel Cleanser',
      note: 'Bebas alkohol, tidak mengeringkan.',
    ),
    ProductRecommendation(
      name: 'Oil-free Moisturizer',
      note: 'Tekstur ringan untuk kulit berminyak.',
    ),
  ],
);