import 'package:flutter/material.dart';
import '../domain/article.dart';

/// Jenis kulit yang didukung model Skinly dan halaman Kenali Jenis Kulit.
enum SkinTypeKind { dry, oily, normal, combination }

/// Konfigurasi visual dan konten terstruktur untuk satu jenis kulit,
/// selaras dengan desain Figma dan data `SkinTypeInfo` / `Article` backend.
class SkinTypeKnowledgeConfig {
  final SkinTypeKind kind;
  final String key;
  final String title;
  final String badgeText;
  final Color cardColor;
  final Color badgeTextColor;
  final String imageAsset;
  final String defaultDescription;
  final List<String> ciriCiri;
  final List<String> penyebab;
  final List<String> lakukan;
  final List<String> hindari;
  final List<String> rutinitasPagi;
  final List<String> rutinitasMalam;

  const SkinTypeKnowledgeConfig({
    required this.kind,
    required this.key,
    required this.title,
    required this.badgeText,
    required this.cardColor,
    required this.badgeTextColor,
    required this.imageAsset,
    required this.defaultDescription,
    required this.ciriCiri,
    required this.penyebab,
    required this.lakukan,
    required this.hindari,
    required this.rutinitasPagi,
    required this.rutinitasMalam,
  });
}

/// Warna chip Penyebab (berurutan sesuai desain Figma Detail Konten).
const List<Color> kCauseChipColors = [
  Color(0xFF5B8EE2), // Biru
  Color(0xFF6BC8BE), // Teal
  Color(0xFFA8CAFB), // Biru muda
  Color(0xFFF26D9B), // Pink
  Color(0xFFF4CE99), // Peach
];

const Color kDoCardColor = Color(0xFF6BC8BE);
const Color kAvoidCardColor = Color(0xFFF26D9B);
const Color kMorningCardColor = Color(0xFFF4CE99);
const Color kNightCardColor = Color(0xFF5B8EE2);
const Color kCtaPinkColor = Color(0xFFF46A9B);

/// Data 4 jenis kulit sesuai urutan pada Figma `knowledge`:
/// Kulit Kering, Kulit Berminyak, Kulit Normal, Kulit Kombinasi.
const List<SkinTypeKnowledgeConfig> kSkinTypeConfigs = [
  SkinTypeKnowledgeConfig(
    kind: SkinTypeKind.dry,
    key: 'dry',
    title: 'Kulit Kering',
    badgeText: 'dry',
    cardColor: Color(0xFF5B8EE2),
    badgeTextColor: Color(0xFF5B8EE2),
    imageAsset: 'assets/images/skin_dry.png',
    defaultDescription:
        'Kulit kering terjadi ketika kulit tidak menghasilkan cukup sebum atau kehilangan kelembapan terlalu cepat. Fokus perawatannya adalah hidrasi berlapis dan memperkuat skin barrier.',
    ciriCiri: [
      'Terasa kencang setelah cuci muka',
      'Permukaan kasar atau bersisik',
      'Garis halus terlihat lebih jelas',
      'Mudah kemerahan dan iritasi',
      'Pori-pori kecil hampir tak terlihat',
      'Kulit tampak kusam dan kering',
    ],
    penyebab: [
      'Produksi sebum rendah',
      'Skin barrier melemah',
      'Cuaca dingin & AC berlebih',
      'Sabun pembersih ber-SLS',
      'Kurang asupan cairan',
    ],
    lakukan: [
      'Pakai pembersih lembut',
      'Layering serum Hyaluronic Acid',
      'Kunci lembap dengan Ceramide',
      'Gunakan pelembap bertekstur krim',
      'Oleskan sunscreen tiap pagi',
    ],
    hindari: [
      'Sabun berbusa keras (SLS)',
      'Cuci muka dengan air panas',
      'Toner berkadar alkohol tinggi',
      'Eksfoliasi fisik terlalu sering',
      'Menggosok wajah terlalu keras',
    ],
    rutinitasPagi: [
      'Milk / cream cleanser',
      'Toner hydrating',
      'Serum Hyaluronic Acid',
      'Pelembap krim ceramide',
      'Sunscreen creamy SPF 30+',
    ],
    rutinitasMalam: [
      'Cleansing oil / micellar',
      'Essence bernutrisi',
      'Serum peptide / ceramide',
      'Face oil pengunci lembap',
      'Krim malam shea butter',
    ],
  ),
  SkinTypeKnowledgeConfig(
    kind: SkinTypeKind.oily,
    key: 'oily',
    title: 'Kulit Berminyak',
    badgeText: 'oily',
    cardColor: Color(0xFF6BC8BE),
    badgeTextColor: Color(0xFF4CA89E),
    imageAsset: 'assets/images/skin_oily.png',
    defaultDescription:
        'Kulit berminyak dipicu kelenjar sebaceous yang terlalu aktif menghasilkan sebum berlebih. Wajah tampak mengkilap terutama di T-zone dan rentan pori tersumbat.',
    ciriCiri: [
      'Wajah mengkilap di area T-zone',
      'Pori-pori besar dan terlihat',
      'Rentan komedo & jerawat',
      'Riasan mudah cepat luntur',
      'Tekstur kulit terasa lebih tebal',
      'Cepat kusam meski baru dicuci',
    ],
    penyebab: [
      'Kelenjar sebum terlalu aktif',
      'Faktor genetik & hormon',
      'Cuaca panas dan lembap',
      'Melewatkan pelembap wajah',
      'Produk skincare komedogenik',
    ],
    lakukan: [
      'Gunakan cleanser BHA lembut',
      'Pakai serum Niacinamide 5-10%',
      'Pilih pelembap gel oil-free',
      'Eksfoliasi AHA/BHA 2-3x/minggu',
      'Gunakan sunscreen matte SPF 50',
    ],
    hindari: [
      'Melewatkan pelembap harian',
      'Krim berbahan mineral oil berat',
      'Mencuci muka terlalu sering',
      'Alkohol tinggi yang mengeringkan',
      'Memencet komedo atau jerawat',
    ],
    rutinitasPagi: [
      'Pembersih Salicylic Acid',
      'Toner niacinamide bebas alkohol',
      'Serum Niacinamide 10%',
      'Pelembap gel oil-free',
      'Sunscreen matte SPF 50',
    ],
    rutinitasMalam: [
      'Double cleansing lembut',
      'Toner eksfoliasi (3x/minggu)',
      'Serum retinol / treatment',
      'Clay mask (1-2x/minggu)',
      'Pelembap gel non-komedogenik',
    ],
  ),
  SkinTypeKnowledgeConfig(
    kind: SkinTypeKind.normal,
    key: 'normal',
    title: 'Kulit Normal',
    badgeText: 'Normal',
    cardColor: Color(0xFFA8CAFB),
    badgeTextColor: Color(0xFF5A8BE0),
    imageAsset: 'assets/images/skin_normal.png',
    defaultDescription:
        'Kulit normal memiliki keseimbangan sebum dan kelembapan yang baik, pori-pori kecil, tekstur halus, serta jarang mengalami jerawat atau iritasi.',
    ciriCiri: [
      'Permukaan kulit halus & lembut',
      'Pori-pori tampak kecil merata',
      'Warna kulit cerah & seimbang',
      'Jarang mengalami jerawat',
      'Tidak mudah mengalami iritasi',
      'Kelembapan alami terjaga baik',
    ],
    penyebab: [
      'Keseimbangan sebum & air optimal',
      'Skin barrier kuat dan sehat',
      'Faktor genetik yang mendukung',
      'Pola hidup & hidrasi terjaga',
      'Perawatan rutin yang konsisten',
    ],
    lakukan: [
      'Pertahankan pembersih gentle',
      'Gunakan pelembap ringan harian',
      'Pakai antioksidan Vitamin C',
      'Lindungi dengan sunscreen SPF 30+',
      'Jaga hidrasi & tidur cukup',
    ],
    hindari: [
      'Over-eksfoliasi bahan keras',
      'Gonta-ganti produk terlalu cepat',
      'Tidur tanpa membersihkan wajah',
      'Paparan UV tanpa sunscreen',
      'Produk dengan pewangi menyengat',
    ],
    rutinitasPagi: [
      'Pembersih gentle glycerin',
      'Toner hydrating',
      'Serum Vitamin C / niacinamide',
      'Pelembap lotion ringan',
      'Sunscreen SPF 30+',
    ],
    rutinitasMalam: [
      'Pembersih wajah lembut',
      'Toner penyeimbang pH',
      'Serum niacinamide / retinol',
      'Pelembap ceramide / peptide',
      'Istirahat cukup untuk regenerasi',
    ],
  ),
  SkinTypeKnowledgeConfig(
    kind: SkinTypeKind.combination,
    key: 'combination',
    title: 'Kulit Kombinasi',
    badgeText: 'Combination',
    cardColor: Color(0xFFF4CE99),
    badgeTextColor: Color(0xFFF26D9B),
    imageAsset: 'assets/images/skin_combination.png',
    defaultDescription:
        'Kulit kombinasi memiliki dua kondisi sekaligus: area T-zone (dahi, hidung, dagu) cenderung berminyak, sedangkan area pipi terasa normal hingga kering.',
    ciriCiri: [
      'T-zone berminyak & mengkilap',
      'Area pipi normal atau kering',
      'Pori besar di hidung dan dahi',
      'Rentan jerawat di area T-zone',
      'Pipi terasa kencang usai cuci muka',
      'Makeup cepat luntur di T-zone',
    ],
    penyebab: [
      'Distribusi kelenjar sebum tak merata',
      'Faktor genetik alami kulit',
      'Perubahan cuaca & kelembapan',
      'Pemakaian produk yang tak seimbang',
      'Stres dan fluktuasi hormon',
    ],
    lakukan: [
      'Pilih cleanser gentle seimbang',
      'Pakai pelembap tekstur gel-cream',
      'Gunakan serum Niacinamide 5-10%',
      'Terapkan teknik multi-masking',
      'Targeted treatment per zona',
    ],
    hindari: [
      'Produk anti-minyak di seluruh muka',
      'Krim tebal di area T-zone',
      'Melewatkan pelembap harian',
      'Eksfoliasi kasar di area pipi',
      'Sunscreen lengket & berat',
    ],
    rutinitasPagi: [
      'Pembersih centella / glycerin',
      'Toner balancing niacinamide',
      'Serum Niacinamide 5-10%',
      'Pelembap gel-cream ringan',
      'Sunscreen fluid SPF 50',
    ],
    rutinitasMalam: [
      'Micellar + pembersih gentle',
      'Toner BHA T-zone / AHA pipi',
      'Serum retinol / niacinamide',
      'Multi-masking (1-2x/minggu)',
      'Gel-cream + ekstra krim di pipi',
    ],
  ),
];

/// Detail hero card untuk kombinasi menggunakan warna pink seperti Figma Detail Konten.
Color detailHeroColor(SkinTypeKnowledgeConfig config) {
  if (config.kind == SkinTypeKind.combination) {
    return const Color(0xFFF26D9B);
  }
  return config.cardColor;
}

/// Mencocokkan `Article` dari API backend ke salah satu dari 4 jenis kulit.
SkinTypeKnowledgeConfig? matchConfigFromArticle(Article article) {
  final t = article.title.toLowerCase();
  if (t.contains('kering') || t.contains('dry')) {
    return kSkinTypeConfigs[0];
  }
  if (t.contains('berminyak') || t.contains('oily')) {
    return kSkinTypeConfigs[1];
  }
  if (t.contains('kombinasi') || t.contains('combination')) {
    return kSkinTypeConfigs[3];
  }
  if (t.contains('normal') || t.contains('4 jenis kulit')) {
    return kSkinTypeConfigs[2];
  }
  return null;
}

/// Mencocokkan key (`dry`, `oily`, `normal`, `combination`) ke konfigurasi UI.
SkinTypeKnowledgeConfig? findConfigByKey(String key) {
  final lower = key.toLowerCase();
  for (final c in kSkinTypeConfigs) {
    if (c.key == lower) return c;
  }
  return null;
}

/// Normalisasi nilai `skin_type` (bisa berupa key Inggris maupun label Indonesia)
/// menjadi key konfigurasi yang dikenal halaman detail.
String? normalizeSkinTypeKey(String value) {
  final lower = value.toLowerCase().trim();
  final direct = findConfigByKey(lower);
  if (direct != null) return direct.key;

  if (lower.contains('kering') || lower.contains('dry')) return 'dry';
  if (lower.contains('berminyak') || lower.contains('oily')) return 'oily';
  if (lower.contains('kombinasi') || lower.contains('combination')) {
    return 'combination';
  }
  if (lower.contains('normal')) return 'normal';
  return null;
}

/// Mengambil ringkasan atau paragraf pembuka yang bersih dari `Article` backend
/// agar teks pada kartu / hero card berasal dari backend jika tersedia.
String extractDescriptionForConfig(
  SkinTypeKnowledgeConfig config,
  Article? article,
) {
  if (article == null) return config.defaultDescription;

  final content = article.content ?? '';
  if (config.kind == SkinTypeKind.normal && content.isNotEmpty) {
    final match = RegExp(
      r'###\s*1\.\s*Kulit Normal\s*\n([^\n#]+)',
      caseSensitive: false,
    ).firstMatch(content);
    if (match != null) {
      final line = match.group(1)?.trim() ?? '';
      if (line.isNotEmpty) return line;
    }
  }

  if (article.summary.trim().isNotEmpty) {
    return article.summary.trim();
  }
  return config.defaultDescription;
}
