// lib/features/home/presentation/home_screen.dart
// Homepage Skinly – mengikuti desain Figma.
// - Belum pernah scan  : sapaan → banner → jenis kulit → tips
// - Sudah pernah scan  : sapaan → KARTU HASIL SCAN TERAKHIR → banner → ...
//
// Catatan: tombol "Lebih Lengkap" di kartu artikel membuka link artikel di
// browser (butuh package url_launcher di pubspec.yaml).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/skinly_mascot.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../history/data/history_repository.dart';
import '../../history/domain/scan_history.dart';
import '../../knowledge/data/knowledge_repository.dart';
import '../../knowledge/domain/article.dart';

// ──────────────────────────────────────────────────────────
// Data
// ──────────────────────────────────────────────────────────

/// Scan terakhir user. null = belum pernah scan (atau gagal dimuat).
final lastScanProvider = FutureProvider.autoDispose<ScanHistoryItem?>((ref) async {
  try {
    final list = await HistoryRepository().getHistory(page: 1, pageSize: 1);
    return list.items.isEmpty ? null : list.items.first;
  } catch (_) {
    return null;
  }
});

/// 4 artikel terbaru untuk bagian "Tips & Edukasi".
final homeArticlesProvider = FutureProvider.autoDispose<List<Article>>((ref) async {
  final list = await KnowledgeRepository().getArticles();
  return list.items.take(4).toList();
});

class _SkinTypeItem {
  final String label;
  final String description;
  final Color color;
  final IconData icon;
  final String imageAsset; // taruh fotonya di assets/images/ (opsional)

  const _SkinTypeItem({
    required this.label,
    required this.description,
    required this.color,
    required this.icon,
    required this.imageAsset,
  });
}

const _skinTypes = <_SkinTypeItem>[
  _SkinTypeItem(
    label: 'Kulit Kering',
    description: 'Terasa kencang, kasar, dan mudah bersisik.',
    color: Color(0xFF4F86D6),
    icon: Icons.wb_sunny_rounded,
    imageAsset: 'assets/images/skin_dry.png',
  ),
  _SkinTypeItem(
    label: 'Kulit Berminyak',
    description: 'Tampak mengilap dan pori-pori terlihat besar.',
    color: AppColors.primary,
    icon: Icons.water_drop_rounded,
    imageAsset: 'assets/images/skin_oily.png',
  ),
  _SkinTypeItem(
    label: 'Kulit Normal',
    description: 'Seimbang, lembap, dan tampak sehat.',
    color: Color(0xFF8DB7F5),
    icon: Icons.sentiment_satisfied_alt_rounded,
    imageAsset: 'assets/images/skin_normal.png',
  ),
  _SkinTypeItem(
    label: 'Kulit Kombinasi',
    description: 'T-zone berminyak, pipi normal atau kering.',
    color: Color(0xFF9B8AE0),
    icon: Icons.contrast_rounded,
    imageAsset: 'assets/images/skin_combination.png',
  ),
];

// Warna cadangan kartu artikel (biru muda seperti di Figma)
const _articleCardColor = Color(0xFFD6E6FB);

/// Mengambil link artikel dari model Article.
/// Dicoba beberapa nama field umum karena model Article tidak terlihat di sini.
/// Kalau field-nya beda, tambahkan/ubah di sini.
String? _articleUrl(Article a) {
  final d = a as dynamic;
  try {
    final v = d.url;
    if (v is String && v.trim().isNotEmpty) return v.trim();
  } catch (_) {}
  try {
    final v = d.link;
    if (v is String && v.trim().isNotEmpty) return v.trim();
  } catch (_) {}
  try {
    final v = d.sourceUrl;
    if (v is String && v.trim().isNotEmpty) return v.trim();
  } catch (_) {}
  return null;
}

/// Buka link artikel di browser. Kalau tidak ada link, buka halaman
/// detail artikel di dalam aplikasi sebagai cadangan.
Future<void> _openArticle(BuildContext context, Article article) async {
  final raw = _articleUrl(article);
  final uri = raw == null ? null : Uri.tryParse(raw);

  if (uri == null || !uri.hasScheme) {
    context.push('/knowledge/${article.id}');
    return;
  }

  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link artikel tidak bisa dibuka.')),
    );
  }
}

// ──────────────────────────────────────────────────────────
// Halaman
// ──────────────────────────────────────────────────────────

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(lastScanProvider);
    ref.invalidate(homeArticlesProvider);
    await ref.read(lastScanProvider.future);
  }

  Future<void> _startScan(BuildContext context, WidgetRef ref) async {
    await context.push(AppRoutes.scan);
    // Setelah kembali dari scan, muat ulang kartu hasil terakhir.
    ref.invalidate(lastScanProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final firstName = (user?.name ?? '').trim().split(' ').first;
    final lastScan = ref.watch(lastScanProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        bottom: false,
        child: Center(
          // Batasi lebar agar proporsional ponsel saat dibuka di web/tablet.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: RefreshIndicator(
              color: AppColors.primaryDark,
              onRefresh: () => _refresh(ref),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                // Ruang bawah untuk navbar melayang.
                padding: const EdgeInsets.only(top: 16, bottom: 130),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Pad(
                      child: _Greeting(
                        name: firstName.isEmpty ? 'Teman Skinly' : firstName,
                        onProfile: () => context.go(AppRoutes.profile),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Hanya muncul jika sudah pernah scan
                    if (lastScan != null) ...[
                      _Pad(
                        child: _LastScanCard(
                          item: lastScan,
                          onDetail: () => context.push(
                            '/history/${lastScan.id}',
                            extra: lastScan,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    _Pad(
                      child: _ScanBanner(onStart: () => _startScan(context, ref)),
                    ),
                    const SizedBox(height: 24),

                    _Pad(
                      child: _SectionHeader(
                        title: 'Kenali Jenis Kulit',
                        onSeeAll: () => context.go(AppRoutes.knowledge),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 236,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        // Padding di ListView agar kartu pertama sejajar
                        // dengan konten lain dan tidak terpotong di tepi.
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _skinTypes.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _SkinTypeCard(
                          item: _skinTypes[i],
                          onTap: () => context.go(AppRoutes.knowledge),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    const _Pad(child: _SectionHeader(title: 'Tips & Edukasi')),
                    const SizedBox(height: 12),
                    const _Pad(child: _ArticleGrid()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Padding horizontal standar halaman.
class _Pad extends StatelessWidget {
  final Widget child;
  const _Pad({required this.child});

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: child);
}

// ──────────────────────────────────────────────────────────
// Sapaan + tombol profil
// ──────────────────────────────────────────────────────────
class _Greeting extends StatelessWidget {
  final String name;
  final VoidCallback onProfile;
  const _Greeting({required this.name, required this.onProfile});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo,',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 17,
                  height: 1.1,
                ),
              ),
              Text(
                '$name 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 21,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: 'Profil',
          child: IconButton(
            onPressed: onProfile,
            iconSize: 38,
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.account_circle_outlined,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────
// Kartu hasil scan terakhir (desain 2)
// ──────────────────────────────────────────────────────────
class _LastScanCard extends StatelessWidget {
  final ScanHistoryItem item;
  final VoidCallback onDetail;
  const _LastScanCard({required this.item, required this.onDetail});

  String _date(DateTime d) {
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/'
        '${l.month.toString().padLeft(2, '0')}/${l.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.accentButton,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: const SkinlyMascot(width: 38, height: 38),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.skinTypeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                Text(
                  'Scan Terakhir: ${_date(item.createdAt)}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _PinkPill(label: 'Detail', onTap: onDetail, wide: true),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// Banner pink: latar + maskot dari card_hm1.png, teks di atasnya
// ──────────────────────────────────────────────────────────
class _ScanBanner extends StatelessWidget {
  final VoidCallback onStart;
  const _ScanBanner({required this.onStart});

  @override
  Widget build(BuildContext context) {
    // Rasio sama dengan gambar (329 x 138) supaya maskot tidak gepeng.
    return AspectRatio(
      aspectRatio: 329 / 138,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          return ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/card_hm1.png',
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) =>
                        Container(color: AppColors.accentButton),
                  ),
                ),

                // Teks + tombol di sisi kanan (di luar area maskot)
                Positioned(
                  left: w * 0.43,
                  right: w * 0.04,
                  top: 0,
                  bottom: 0,
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown, // mengecil otomatis di layar sempit
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Yuk,',
                              style: AppTextStyles.displaySmall.copyWith(
                                color: AppColors.white,
                                fontSize: 22,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.auto_awesome_rounded,
                                size: 14, color: AppColors.white),
                          ],
                        ),
                        Text(
                          'kenali kulitmu!',
                          style: AppTextStyles.displaySmall.copyWith(
                            color: AppColors.white,
                            fontSize: 22,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Foto wajahmu, hasil dalam hitungan detik',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.white,
                            fontSize: 9.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          button: true,
                          label: 'Mulai scan wajah',
                          child: Material(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              onTap: onStart,
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 7),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Mulai',
                                      style: AppTextStyles.labelLarge.copyWith(
                                        color: AppColors.textDark,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.arrow_forward_rounded,
                                        size: 15, color: AppColors.textDark),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// Judul bagian + "Lihat Semua"
// ──────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;
  const _SectionHeader({required this.title, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Lihat Semua',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textLight,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────
// Kartu jenis kulit (carousel horizontal)
// ──────────────────────────────────────────────────────────
class _SkinTypeCard extends StatelessWidget {
  final _SkinTypeItem item;
  final VoidCallback onTap;
  const _SkinTypeCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 172,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: item.color,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto (jika aset ada), kalau belum ada tampil ikon
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 104,
                  width: double.infinity,
                  child: Image.asset(
                    item.imageAsset,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.white.withValues(alpha: 0.28),
                      alignment: Alignment.center,
                      child: Icon(item.icon, size: 40, color: AppColors.white),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.white,
                  fontSize: 9.5,
                  height: 1.3,
                ),
              ),
              const Spacer(),
              _PinkPill(label: 'Lebih Lengkap', onTap: onTap),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// Grid artikel "Tips & Edukasi" (dari API)
// ──────────────────────────────────────────────────────────
class _ArticleGrid extends ConsumerWidget {
  const _ArticleGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(homeArticlesProvider);

    return async.when(
      loading: () => _grid(
        List.generate(
          4,
              (_) => Container(
            decoration: BoxDecoration(
              color: _articleCardColor.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ),
      error: (_, __) => const _Message(
        text: 'Artikel belum bisa dimuat. Tarik layar ke bawah untuk coba lagi.',
      ),
      data: (articles) {
        if (articles.isEmpty) {
          return const _Message(text: 'Belum ada artikel.');
        }
        return _grid([
          for (var i = 0; i < articles.length; i++)
            _ArticleCard(
              article: articles[i],
              index: i, // menentukan card_tips1..4.png
              // "Lebih Lengkap" membuka link artikel di browser.
              onTap: () => _openArticle(context, articles[i]),
            ),
        ]);
      },
    );
  }

  Widget _grid(List<Widget> children) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.32,
      children: children,
    );
  }
}

class _ArticleCard extends StatelessWidget {
  final Article article;
  final int index; // 0..3 → card_tips1..4.png
  final VoidCallback onTap;
  const _ArticleCard({
    required this.article,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = 'assets/images/card_tips${(index % 4) + 1}.png';

    return Semantics(
      button: true,
      label: article.title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _articleCardColor, // cadangan kalau gambar belum ada
            borderRadius: BorderRadius.circular(18),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                bg,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                // Tampilkan penyebab di console kalau gambar gagal dimuat.
                errorBuilder: (_, error, __) {
                  debugPrint('Gagal memuat $bg: $error');
                  return const SizedBox.shrink();
                },
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        article.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ),
                    _PinkPill(label: 'Lebih Lengkap', onTap: onTap),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  const _Message({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textLight),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────
// Tombol pill pink kecil ("Lebih Lengkap" / "Detail")
// ──────────────────────────────────────────────────────────
class _PinkPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool wide; // true = lebar tetap (untuk "Detail"), false = penuh
  const _PinkPill({required this.label, required this.onTap, this.wide = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentButton,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 26,
          width: wide ? 74 : double.infinity,
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
            ),
          ),
        ),
      ),
    );
  }
}