import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// Warna utama mengikuti tema aplikasi (AppColors).
/// Hanya aksen biru dan pink dari desain Figma yang dibuat lokal.
class _Palette {
  static const background = AppColors.primaryBackground;
  static const teal = AppColors.primary;
  static const tealDark = AppColors.primaryDark;
  static const ink = AppColors.textPrimary;
  static const inkSoft = AppColors.textSecondary;

  static const blue = Color(0xFF4F86E0);
  static const pink = Color(0xFFF2689B);
}

/// Gaya teks turunan dari AppTextStyles supaya font mengikuti tema aplikasi.
TextStyle _text(double size, FontWeight weight, Color color, {double? height}) =>
    AppTextStyles.bodyMedium.copyWith(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

class _Tip {
  final IconData icon;
  final String title;
  final String desc;
  const _Tip(this.icon, this.title, this.desc);
}

const _doTips = [
  _Tip(
    Icons.wb_sunny_rounded,
    'Pencahayaan terang & merata',
    'Gunakan cahaya alami dekat jendela atau nyalakan lampu ruangan.',
  ),
  _Tip(
    Icons.face_retouching_natural_rounded,
    'Wajah lurus menghadap kamera',
    'Posisikan seluruh wajah berada di dalam bingkai oval panduan.',
  ),
  _Tip(
    Icons.no_photography_rounded,
    'Tanpa kacamata hitam, topi, atau masker',
    'Pastikan kulit pipi, dahi, hidung, dan dagu terlihat jelas.',
  ),
  _Tip(
    Icons.auto_fix_off_rounded,
    'Tanpa filter & makeup tebal',
    'Foto alami agar tekstur dan kilap kulit terdeteksi sesuai kondisi asli.',
  ),
];

const _dontTips = [
  _Tip(
    Icons.dark_mode_outlined,
    'Foto terlalu gelap',
    'Sistem akan menolak foto yang kurang cahaya (underexposed).',
  ),
  _Tip(
    Icons.blur_on_rounded,
    'Foto goyang atau buram',
    'Pegang ponsel dengan stabil agar fokus tajam.',
  ),
  _Tip(
    Icons.turn_left_rounded,
    'Posisi wajah miring atau terlalu jauh',
    'Pastikan wajah memenuhi area tengah frame.',
  ),
];

class ScanExampleScreen extends StatelessWidget {
  const ScanExampleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panduan Foto Wajah yang Tepat',
                      style: _text(20, FontWeight.w700, _Palette.ink,
                          height: 1.25),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ikuti petunjuk di bawah ini agar model Machine Learning dapat mendeteksi jenis kulitmu dengan akurasi optimal.',
                      style: _text(12, FontWeight.w400, _Palette.inkSoft,
                          height: 1.5),
                    ),
                    const SizedBox(height: 20),

                    _buildTipsCard(
                      color: _Palette.teal,
                      badgeIcon: Icons.check_rounded,
                      title: 'Contoh Foto yang Benar',
                      tips: _doTips,
                    ),
                    const SizedBox(height: 16),
                    _buildTipsCard(
                      color: _Palette.pink,
                      badgeIcon: Icons.close_rounded,
                      title: 'Contoh Foto yang Salah',
                      tips: _dontTips,
                    ),
                    const SizedBox(height: 28),

                    // Tombol mulai
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        decoration: BoxDecoration(
                          color: _Palette.blue,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: _Palette.blue.withOpacity(0.3),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.document_scanner_outlined,
                                color: Colors.white, size: 19),
                            const SizedBox(width: 8),
                            Text('Saya Mengerti, Mulai Scan',
                                style:
                                _text(14, FontWeight.w600, Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tombol kembali bulat + judul teal, seperti halaman "Detail Konten".
  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          InkWell(
            onTap: () => context.pop(),
            customBorder: const CircleBorder(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: _Palette.teal, width: 1.5),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: _Palette.tealDark, size: 17),
            ),
          ),
          Expanded(
            child: Text(
              'Contoh Foto Scan',
              textAlign: TextAlign.center,
              style: _text(16, FontWeight.w700, _Palette.tealDark),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  // Kartu berwarna ala "Lakukan" (teal) dan "Hindari" (pink) di Figma.
  Widget _buildTipsCard({
    required Color color,
    required IconData badgeIcon,
    required String title,
    required List<_Tip> tips,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(badgeIcon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: _text(16, FontWeight.w700, Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...tips.map(_buildTip),
        ],
      ),
    );
  }

  Widget _buildTip(_Tip tip) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(tip.icon, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tip.title,
                  style: _text(13, FontWeight.w600, Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  tip.desc,
                  style: _text(11, FontWeight.w400,
                      Colors.white.withOpacity(0.88),
                      height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}