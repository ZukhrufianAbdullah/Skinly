import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/skinly_back_button.dart';
import '../../../core/widgets/skinly_dialog.dart';
import '../../../core/widgets/skinly_mascot.dart';
import '../../knowledge/presentation/skin_type_knowledge_data.dart';
import '../data/history_repository.dart';
import '../domain/scan_history.dart';

/// Warna dan daftar bar mengikuti `result_screen.dart` supaya tampilan
/// Detail Riwayat identik dengan halaman hasil scan.
class _Palette {
  static const barDry = Color(0xFF5B8EE2);
  static const barOily = Color(0xFF6BC8BE);
  static const barNormal = Color(0xFFA9C8F5);
  static const barCombination = Color(0xFFF7C06E);
  static const accentPink = Color(0xFFF46A9B);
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

class HistoryDetailScreen extends StatefulWidget {
  final String scanId;
  final ScanHistoryItem? initialItem;
  const HistoryDetailScreen({super.key, required this.scanId, this.initialItem});

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen>
    with SingleTickerProviderStateMixin {
  static const double _peek = 104;

  final _repo = HistoryRepository();
  ScanHistoryItem? _item;
  bool _isLoading = true;
  String? _error;
  bool _isDeleting = false;

  late AnimationController _animController;
  final GlobalKey _sheetKey = GlobalKey();
  double _sheetH = 0;
  double _dy = 0;
  bool _dragging = false;

  double get _maxDy => math.max(0.0, _sheetH - _peek);

  SkinTypeKnowledgeConfig? get _config {
    final item = _item;
    if (item == null) return null;
    final key = normalizeSkinTypeKey(item.skinType);
    return key == null ? null : findConfigByKey(key);
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialItem != null) {
      _item = widget.initialItem;
      _isLoading = false;
    }
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..forward();
    _load();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_item == null) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final item = await _repo.getDetail(widget.scanId);
      if (mounted) {
        setState(() {
          _item = item;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && _item == null) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleDelete() async {
    final item = _item;
    if (item == null) return;

    final confirm = await SkinlyDialog.show(
      context: context,
      title: 'Hapus Riwayat Scan?',
      message:
          'Riwayat scan "${item.skinTypeLabel}" ini akan dihapus permanen dari akunmu.',
      confirmText: 'Hapus',
      cancelText: 'Batal',
      isDestructive: true,
      icon: const Icon(Icons.delete_outline_rounded,
          color: AppColors.error, size: 40),
    );

    if (confirm == true) {
      setState(() => _isDeleting = true);
      try {
        await _repo.deleteScan(item.id);
        if (mounted) {
          context.pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.primaryDark,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              content: const Text('Riwayat scan berhasil dihapus.'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              content: Text('Gagal menghapus: $e'),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isDeleting = false);
      }
    }
  }

  void _openKnowledge() {
    final item = _item;
    if (item == null) return;
    final key = normalizeSkinTypeKey(item.skinType);
    if (key == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Detail jenis kulit belum tersedia.')),
      );
      return;
    }
    context.pushNamed('knowledge-detail', pathParameters: {'id': key});
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  // ───────────────────────── Kontrol panel ─────────────────────────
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

  void _toggleSheet() {
    setState(() {
      _dragging = false;
      _dy = _dy < _maxDy / 2 ? _maxDy : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });

    if (_isLoading) {
      return Scaffold(
        backgroundColor: _Palette.photoBg,
        body: SkinlyBackOverlay(
          child: const Center(
            child: CircularProgressIndicator(color: AppColors.primaryDark),
          ),
        ),
      );
    }

    if (_error != null || _item == null) {
      return Scaffold(
        backgroundColor: _Palette.photoBg,
        body: SkinlyBackOverlay(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SkinlyMascot(width: 80, height: 80),
                  const SizedBox(height: 16),
                  Text('Gagal Memuat Detail',
                      style: AppTextStyles.h3.copyWith(color: AppColors.error)),
                  const SizedBox(height: 6),
                  Text(_error ?? 'Data tidak ditemukan.',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _Palette.photoBg,
      body: SkinlyBackOverlay(
        child: LayoutBuilder(
          builder: (context, c) {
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

  String? _imageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    final p = path.replaceAll('\\', '/');
    if (p.startsWith('http://') || p.startsWith('https://')) return p;
    if (p.startsWith('/')) return '${ApiClient.baseUrl}$p';
    if (p.startsWith('uploads/')) return '${ApiClient.baseUrl}/$p';
    return '${ApiClient.baseUrl}/uploads/$p';
  }

  Widget _buildPhoto() {
    final imageUrl = _imageUrl(_item?.imagePath);
    if (imageUrl != null) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.35),
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _placeholderPhoto(),
      );
    }
    return _placeholderPhoto();
  }

  Widget _placeholderPhoto() {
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

  Widget _buildSheet(double maxH) {
    final item = _item!;
    final bottomInset = MediaQuery.of(context).padding.bottom;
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
              _buildHandle(),
              Flexible(
                child: SingleChildScrollView(
                  physics: needsScroll
                      ? const ClampingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  padding:
                      EdgeInsets.fromLTRB(22, 4, 22, 24 + bottomInset),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Hasil Analisis',
                              style: AppTextStyles.headlineMedium.copyWith(
                                color: AppColors.textDark,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus Riwayat',
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: AppColors.error),
                            onPressed: _isDeleting ? null : _handleDelete,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Temukan jenis kulit & perawatanmu. · '
                        '${DateFormatter.formatShort(item.createdAt)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildProbabilityBars(item),
                      const SizedBox(height: 24),
                      _buildInfoCard(item),
                      const SizedBox(height: 20),
                      if (_config != null) ...[
                        _buildTips(_config!),
                        const SizedBox(height: 20),
                      ],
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

  Widget _buildProbabilityBars(ScanHistoryItem item) {
    final probs = item.probabilities;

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

  Widget _buildInfoCard(ScanHistoryItem item) {
    final label = item.skinTypeLabel.replaceFirst('Kulit ', '');
    final english = _config?.badgeText ?? _capitalize(item.skinType);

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
                item.description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                  fontSize: 10.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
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

class _RoundedBar extends StatelessWidget {
  final double target;
  final double progress;
  final Color color;

  const _RoundedBar({
    required this.target,
    required this.progress,
    required this.color,
  });

  static const double _height = 10;
  static const double _minFill = 28;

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
