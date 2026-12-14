import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/skinly_mascot.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../history/data/history_repository.dart';
import '../../history/domain/scan_history.dart';
import '../../profile/presentation/profile_photo_provider.dart';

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

class _SkinTypeItem {
  final String label;
  final String description;
  final Color color;
  final IconData icon;
  final String imageAsset; // taruh fotonya di assets/images/ (opsional)
  final Color textColor; // warna judul & deskripsi (putih untuk latar gelap)

  const _SkinTypeItem({
    required this.label,
    required this.description,
    required this.color,
    required this.icon,
    required this.imageAsset,
    this.textColor = Colors.white,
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
    color: Color(0xFFF4CE95),
    icon: Icons.contrast_rounded,
    imageAsset: 'assets/images/skin_combination.png',
  ),
];

// Urutannya HARUS sama dengan _skinTypes di atas.
// Key ini dipakai halaman detail (sama dengan key di skin_type_knowledge_data.dart).
const _skinTypeKeys = ['dry', 'oily', 'normal', 'combination'];

// Warna cadangan kartu tips (biru muda seperti di Figma)
const _tipCardColor = Color(0xFFD6E6FB);

/// Satu kartu "Tips & Edukasi": judul + link yang dibuka saat "Lebih Lengkap".
class _TipItem {
  final String title;
  final String url;
  const _TipItem(this.title, this.url);
}

/// Daftar tips. Ubah judul atau link di sini.
/// Urutan menentukan gambar latar: card_tips1.png sampai card_tips4.png.
const _tips = <_TipItem>[
  _TipItem(
    '10 Tips Merawat Kulit dengan Cara Alami',
    'https://hellosehat.com/penyakit-kulit/perawatan-kulit/tips-menjaga-kesehatan-kulit/',
  ),
  _TipItem(
    'Eksfoliasi wajah',
    'https://www.wardahbeauty.com/id/news/apa-itu-eksfoliasi-wajah-dan-cara-melakukannya',
  ),
  _TipItem(
    'Makanan sehat agar kulit glowing',
    'https://www.halodoc.com/artikel/pentingnya-konsumsi-makanan-sehat-agar-kulit-glowing?srsltid=AY6E962ifw_K4Qxx2SDMSUv7Vr8VgEIf0s4_oIM2_fCjFMjhuyjd1j6A',
  ),
  _TipItem(
    'Mengenal Peran Penting Perdoski Bagi Kesehatan Kulit Kita',
    'https://www.halodoc.com/artikel/mengenal-peran-penting-perdoski-bagi-kesehatan-kulit-kita?srsltid=AY6E9608DtE3Bw-bwdBjAS1BSVUYHw4cg40WcM9xTaL6TKCUYchOuCq7',
  ),
];

/// Buka link di browser. Kalau gagal, tampilkan pesan.
Future<void> _openUrl(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  var ok = false;
  if (uri != null && uri.hasScheme) {
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('[Home] Gagal membuka $url: $e');
    }
  }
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
    final photoBytes = ref.watch(profilePhotoProvider);
    // Tinggi navbar melayang (otomatis). Konten berhenti tepat di atasnya,
    // jadi tidak ada ruang putih berlebih di bawah.
    final navInset = MediaQuery.of(context).padding.bottom;
    final bottomPad = navInset > 0 ? navInset + 16 : 100.0;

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
                // Ruang bawah = tinggi navbar + sedikit jarak.
                padding: EdgeInsets.only(top: 16, bottom: bottomPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Pad(
                      child: _Greeting(
                        name: firstName.isEmpty ? 'Teman Skinly' : firstName,
                        // Avatar memakai nama lengkap yang sama dengan Profil.
                        avatarName: user?.name ?? 'Pengguna Skinly',
                        photoUrl: userPhotoUrl(user),
                        photoBytes: photoBytes,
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
                          onTap: () => context
                              .push('${AppRoutes.knowledge}/${_skinTypeKeys[i]}'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    const _Pad(child: _SectionHeader(title: 'Tips & Edukasi')),
                    const SizedBox(height: 12),
                    const _Pad(child: _TipsGrid()),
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
  final String avatarName; // untuk inisial avatar (sama seperti Profil)
  final String? photoUrl; // kalau ada, tampil foto
  final Uint8List? photoBytes; // foto dari galeri (diutamakan)
  final VoidCallback onProfile;
  const _Greeting({
    required this.name,
    required this.avatarName,
    required this.onProfile,
    this.photoUrl,
    this.photoBytes,
  });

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
        // Avatar profil: foto kalau ada, kalau tidak inisial nama.
        Semantics(
          button: true,
          label: 'Profil',
          child: InkWell(
            onTap: onProfile,
            customBorder: const CircleBorder(),
            child: UserAvatar(
              name: avatarName,
              photoUrl: photoUrl,
              photoBytes: photoBytes,
              size: 44,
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
                  color: item.textColor,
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
                  color: item.textColor,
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
// Grid "Tips & Edukasi": 4 kartu tetap, tombol membuka link artikel
// ──────────────────────────────────────────────────────────
class _TipsGrid extends StatelessWidget {
  const _TipsGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      // Penting: tanpa ini GridView menambah padding otomatis dari
      // MediaQuery (setinggi navbar) di atas & bawah -> ruang putih berlebih.
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      // Sedikit lebih tinggi dari sebelumnya (1.32) supaya judul panjang muat.
      childAspectRatio: 1.15,
      children: [
        for (var i = 0; i < _tips.length; i++)
          _TipCard(
            title: _tips[i].title,
            index: i, // menentukan card_tips1..4.png
            onTap: () => _openUrl(context, _tips[i].url),
          ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  final String title;
  final int index; // 0..3 → card_tips1..4.png
  final VoidCallback onTap;
  const _TipCard({
    required this.title,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = 'assets/images/card_tips${(index % 4) + 1}.png';

    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _tipCardColor, // cadangan kalau gambar belum ada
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
                        title,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ),
                    // Tombol ramping: lebarnya mengikuti teks, tidak penuh.
                    _PinkPill(
                      label: 'Lebih Lengkap',
                      onTap: onTap,
                      compact: true,
                    ),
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

// ──────────────────────────────────────────────────────────
// Tombol pill pink kecil ("Lebih Lengkap" / "Detail")
// ──────────────────────────────────────────────────────────
class _PinkPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool wide; // true = lebar tetap (untuk "Detail")
  final bool compact; // true = selebar teks saja (untuk kartu tips)
  const _PinkPill({
    required this.label,
    required this.onTap,
    this.wide = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = AppTextStyles.labelSmall.copyWith(
      color: AppColors.white,
      fontWeight: FontWeight.w700,
      fontSize: 10.5,
    );

    if (compact) {
      return Material(
        color: AppColors.accentButton,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Text(label, style: textStyle),
          ),
        ),
      );
    }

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
          child: Text(label, style: textStyle),
        ),
      ),
    );
  }
}