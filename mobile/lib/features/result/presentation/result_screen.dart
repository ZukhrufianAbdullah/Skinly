import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/skinly_back_button.dart';
import '../../knowledge/presentation/skin_type_knowledge_data.dart';
import '../../scan/domain/scan_result.dart';

/// Warna layar Result.
class _Palette {
  // Warna bar, mengikuti warna kartu jenis kulit di halaman Beranda
  static const barDry = Color(0xFF5B8EE2); // Kulit Kering   : biru
  static const barOily = Color(0xFF6BC8BE); // Kulit Berminyak: teal
  static const barNormal = Color(0xFFA9C8F5); // Kulit Normal   : biru muda
  static const barCombination = Color(0xFFF7C06E); // Kulit Kombinasi: oranye-kuning

  // Aksen lain
  static const accentPink = Color(0xFFF46A9B); // bintang "Tips & Trick"
  static const infoBlue = Color(0xFF5B8EE2);
  static const track = Color(0xFFE3E3E3);
  static const photoBg = Color(0xFFEDEDED);
}

class _BarSpec {
  final String key;
  final String label;
  final Color color;
  const _BarSpec(this.key, this.label, this.color);
}

const _bars = <_BarSpec>[
  _BarSpec('oily', 'Oily', _Palette.barOily),
  _BarSpec('dry', 'Dry', _Palette.barDry),
  _BarSpec('normal', 'Normal', _Palette.barNormal),
  _BarSpec('combination', 'Combination', _Palette.barCombination),
];

class ResultScreen extends StatefulWidget {
  final Map<String, dynamic> analysisData;
  const ResultScreen({super.key, required this.analysisData});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  /// Tinggi bagian panel yang tetap terlihat saat diturunkan
  /// (gagang + judul + subjudul). Ubah angka ini untuk menyetel.
  static const double _peek = 104;

  late AnimationController _animController;

  // Posisi panel: 0 = terangkat penuh (mentok di tombol "Pelajari Lebih Lanjut"),
  // _maxDy = turun sampai tinggal _peek yang terlihat.
  final GlobalKey _sheetKey = GlobalKey();
  double _sheetH = 0; // tinggi asli panel (hasil pengukuran)
  double _dy = 0; // geseran ke bawah (px)
  bool _dragging = false;

  double get _maxDy => math.max(0.0, _sheetH - _peek);

  ScanResult get result => widget.analysisData['result'] as ScanResult;
  Uint8List? get imageBytes => widget.analysisData['imageBytes'] as Uint8List?;

  /// Konfigurasi konten jenis kulit (rekomendasi & hindari) dari halaman Pengetahuan.
  SkinTypeKnowledgeConfig? get _config {
    final key = normalizeSkinTypeKey(result.skinType);
    return key == null ? null : findConfigByKey(key);
  }

  @override
  void initState() {
    super.initState();
    // Animasi bar persentase naik dari 0
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  void _openKnowledge() {
    // Normalisasi dulu supaya key cocok dengan konfigurasi, baik backend
    // mengirim "dry" maupun label Indonesia seperti "Kulit Kering".
    final key = normalizeSkinTypeKey(result.skinType);
    if (key == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Detail jenis kulit belum tersedia.')),
      );
      return;
    }
    // Route detail ada di luar ShellRoute agar tidak memicu assertion
    // `!keyReservation.contains(key)` saat dibuka dari halaman top-level.
    context.pushNamed('knowledge-detail', pathParameters: {'id': key});
  }

  // ───────────────────────── Kontrol panel ─────────────────────────

  /// Ukur tinggi asli panel setelah layout.
  void _measure() {
    final ctx = _sheetKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final h = box.size.height;
    if ((h - _sheetH).abs() > 0.5) {
      setState(() {
        _sheetH = h;
        _dy = _dy.clamp(0.0, _maxDy).toDouble();
      });
    }
  }

  void _onDragStart(DragStartDetails _) => setState(() => _dragging = true);

  void _onDragUpdate(DragUpdateDetails d) {
    setState(() {
      _dy = (_dy + d.delta.dy).clamp(0.0, _maxDy).toDouble();
    });
  }

  /// Lepas: tempel ke posisi terdekat (penuh, tengah, atau turun).
  void _onDragEnd(DragEndDetails d) {
    final velocity = d.velocity.pixelsPerSecond.dy;
    final projected = (_dy + velocity * 0.2).clamp(0.0, _maxDy).toDouble();
    final points = <double>[0, _maxDy / 2, _maxDy];

    var target = points.first;
    for (final p in points) {
      if ((p - projected).abs() < (target - projected).abs()) target = p;
    }
    setState(() {
      _dragging = false;
      _dy = target;
    });
  }

  /// Klik gagang: bergantian antara terangkat penuh dan turun.
  void _toggleSheet() {
    setState(() {
      _dragging = false;
      _dy = _dy < _maxDy / 2 ? _maxDy : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Ukur ulang setelah setiap layout (hanya setState jika tinggi berubah).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });

    return Scaffold(
      backgroundColor: _Palette.photoBg,
      // Tombol back mengambang di atas foto (komponen), tanpa AppBar
      body: SkinlyBackOverlay(
        child: LayoutBuilder(
          builder: (context, c) {
            // Batas tinggi panel: tidak menimpa tombol back di atas
            final maxH = c.maxHeight - SkinlyBackOverlay.contentTop(context);
            return Stack(
              children: [
                Positioned.fill(child: _buildPhoto()),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildSheet(maxH),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ───────────────────────── Foto layar penuh ─────────────────────────
  Widget _buildPhoto() {
    if (imageBytes != null) {
      return Image.memory(
        imageBytes!,
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.35),
        width: double.infinity,
        height: double.infinity,
      );
    }
    return Container(
      color: _Palette.photoBg,
      alignment: const Alignment(0, -0.5),
      child: const Icon(
        Icons.face_retouching_natural_rounded,
        size: 96,
        color: AppColors.primaryDark,
      ),
    );
  }

  // ───────────────────────── Panel bawah ─────────────────────────
  Widget _buildSheet(double maxH) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    // Scroll hanya aktif jika isi lebih tinggi dari layar (cadangan layar pendek)
    final needsScroll = _sheetH >= maxH - 0.5;

    return GestureDetector(
      onVerticalDragStart: _onDragStart,
      onVerticalDragUpdate: _onDragUpdate,
      onVerticalDragEnd: _onDragEnd,
      child: AnimatedContainer(
        duration: _dragging ? Duration.zero : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _dy, 0),
        child: Container(
          key: _sheetKey,
          constraints: BoxConstraints(maxHeight: maxH),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Gagang: bisa ditarik atau diklik
              _buildHandle(),

              Flexible(
                child: SingleChildScrollView(
                  physics: needsScroll
                      ? const ClampingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(22, 4, 22, 24 + bottomInset),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Badge mode demo (hanya tampil jika model offline)
                      if (result.isDemo) ...[
                        _buildDemoBadge(),
                        const SizedBox(height: 14),
                      ],

                      // Judul
                      Text(
                        'Your Skin Analysis',
                        style: AppTextStyles.headlineMedium.copyWith(
                          color: AppColors.textDark,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Temukan jenis kulit & perawatanmu.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Bar probabilitas
                      _buildProbabilityBars(),
                      const SizedBox(height: 24),

                      // Kartu jenis kulit
                      _buildInfoCard(),
                      const SizedBox(height: 20),

                      // Tips & Trick
                      if (_config != null) ...[
                        _buildTips(_config!),
                        const SizedBox(height: 20),
                      ],

                      // Pelajari lebih lanjut (batas bawah panel)
                      Center(
                        child: _BluePill(
                          label: 'Pelajari Lebih Lanjut',
                          onTap: _openKnowledge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Semantics(
      button: true,
      label: 'Tarik atau ketuk untuk menaikkan atau menurunkan panel',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleSheet,
        child: SizedBox(
          height: 30,
          width: double.infinity,
          child: Center(
            child: Container(
              width: 56,
              height: 6,
              decoration: BoxDecoration(
                color: const Color(0xFFD9D9D9),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDemoBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.info_outline_rounded,
              color: AppColors.warning, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Mode demo (model machine learning offline)',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Bar Oily / Dry / Normal / Combination: ujung isian melengkung.
  Widget _buildProbabilityBars() {
    final probs = result.primaryProbabilities;

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_animController.value);

        return Column(
          children: _bars.map((spec) {
            final target = (probs[spec.key] ?? 0.0).clamp(0.0, 1.0);
            final percent = (target * t * 100).round();

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: Text(
                      spec.label,
                      maxLines: 1,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _RoundedBar(
                      target: target,
                      progress: t,
                      color: spec.color,
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '$percent%',
                      textAlign: TextAlign.right,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  /// Kartu biru "Jenis Kulitmu: Berminyak (Oily)" dengan tanda seru pink (PNG).
  Widget _buildInfoCard() {
    final label = result.skinTypeLabel.replaceFirst('Kulit ', '');
    final english = _capitalize(result.skinType);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: _Palette.infoBlue,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jenis Kulitmu: $label ($english)',
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                result.description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                  fontSize: 10.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        // Tanda seru dari aset PNG (geser dengan right / top)
        Positioned(
          right: 8,
          top: -20,
          child: Image.asset(
            'assets/images/tanda_seru.png',
            width: 56,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  /// Bagian "Tips & Trick": kartu Rekomendasi dan Hindari.
  Widget _buildTips(SkinTypeKnowledgeConfig cfg) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CustomPaint(painter: _StarPainter(_Palette.accentPink)),
            ),
            const SizedBox(width: 8),
            Text(
              'Tips & Trick',
              style: AppTextStyles.headlineSmall.copyWith(
                color: AppColors.textDark,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _TipsCard(
                  title: 'Rekomendasi',
                  color: kDoCardColor,
                  items: cfg.lakukan.take(3).toList(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TipsCard(
                  title: 'Hindari',
                  color: kAvoidCardColor,
                  items: cfg.hindari.take(3).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═════════════════════════ Komponen kecil ═════════════════════════

/// Bar persentase: track abu-abu pill + isian pill (kedua ujung melengkung).
class _RoundedBar extends StatelessWidget {
  final double target; // 0..1, nilai akhir
  final double progress; // 0..1, progres animasi
  final Color color;

  const _RoundedBar({
    required this.target,
    required this.progress,
    required this.color,
  });

  static const double _height = 10;
  static const double _minFill = 28; // nilai kecil tetap terlihat sebagai pill

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final full = c.maxWidth;
        final fillWidth = target <= 0
            ? 0.0
            : math.max(target * full, _minFill).clamp(0.0, full).toDouble() *
            progress;

        return SizedBox(
          height: _height,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _Palette.track,
                    borderRadius: BorderRadius.circular(_height / 2),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: fillWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(_height / 2),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Kartu berwarna berisi daftar poin (Rekomendasi / Hindari).
class _TipsCard extends StatelessWidget {
  final String title;
  final Color color;
  final List<String> items;
  const _TipsCard({
    required this.title,
    required this.color,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.bodySmall.copyWith(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ...items.map(
                (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Colors.white,
                        fontSize: 10,
                        height: 1.35,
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
  }
}

/// Tombol pill biru kecil "Pelajari Lebih Lanjut".
class _BluePill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _BluePill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Palette.infoBlue,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bintang 4 sudut untuk ikon "Tips & Trick".
class _StarPainter extends CustomPainter {
  final Color color;
  const _StarPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final k = r * 0.18;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.color != color;
}