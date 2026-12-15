import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/skinly_mascot.dart';
import '../../../core/widgets/skinly_dialog.dart';
import '../../../core/router/app_router.dart';
import '../data/history_repository.dart';
import '../domain/scan_history.dart';

/// Palet dari desain Figma (homepage & detail konten).
/// Kalau mau, pindahkan ke AppColors agar bisa dipakai di layar lain.
class _Palette {
  static const background = Color(0xFFF6F9FE);
  static const teal = Color(0xFF5CCBBE);
  static const tealDark = Color(0xFF1F9C8F);
  static const blue = Color(0xFF4F86E0);
  static const pink = Color(0xFFF2689B);
  static const peach = Color(0xFFFBD8A6);
  static const ink = Color(0xFF1E2A3B);
  static const inkSoft = Color(0xFF6B7A90);
  static const peachInk = Color(0xFF5A3B12);
}

/// Warna kartu per tipe kulit.
class _CardTone {
  final Color bg;
  final Color fg;
  const _CardTone(this.bg, this.fg);
}

TextStyle _text(double size, FontWeight weight, Color color, {double? height}) =>
    AppTextStyles.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repo = HistoryRepository();
  List<ScanHistoryItem> _items = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await _repo.getHistory();
      if (mounted) setState(() => _items = list.items);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteItem(ScanHistoryItem item) async {
    final confirm = await SkinlyDialog.show(
      context: context,
      title: 'Hapus Riwayat Scan?',
      message:
      'Riwayat scan "${item.skinTypeLabel}" tanggal ${DateFormatter.formatRelative(item.createdAt)} akan dihapus permanen.',
      confirmText: 'Hapus',
      cancelText: 'Batal',
      isDestructive: true,
      icon: const Icon(Icons.delete_outline_rounded,
          color: AppColors.error, size: 40),
    );

    if (confirm == true) {
      try {
        await _repo.deleteScan(item.id);
        setState(() => _items.removeWhere((i) => i.id == item.id));
        _snack('Riwayat berhasil dihapus.', _Palette.tealDark);
      } catch (e) {
        _snack('Gagal menghapus: $e', AppColors.error);
      }
    }
  }

  void _snack(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Text(message, style: _text(13, FontWeight.w500, Colors.white)),
      ),
    );
  }

  _CardTone _toneFor(String type) {
    switch (type.toLowerCase()) {
      case 'dry':
        return const _CardTone(Color(0xFF5B8EE2), Colors.white); // biru
      case 'oily':
        return const _CardTone(Color(0xFF6BC8BE), Colors.white); // teal
      case 'normal':
        return const _CardTone(Color(0xFFA8CAFB), Colors.white); // biru muda
      case 'combination':
        return const _CardTone(Color(0xFFF4CE99), _Palette.peachInk); // peach
      default:
        return const _CardTone(Color(0xFF5B8EE2), Colors.white);
    }
  }

  String? _imageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    final p = path.replaceAll('\\', '/');
    if (p.startsWith('http://') || p.startsWith('https://')) return p;
    if (p.startsWith('/')) return '${ApiClient.baseUrl}$p';
    if (p.startsWith('uploads/')) return '${ApiClient.baseUrl}/$p';
    return '${ApiClient.baseUrl}/uploads/$p';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadHistory,
          color: _Palette.tealDark,
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(child: _buildHeader()),
        // Banner & judul hanya tampil kalau memang ada riwayat.
        if (!_isLoading && _error == null && _items.isNotEmpty) ...[
          SliverToBoxAdapter(child: _buildBanner()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Text(
                'Riwayat Terbaru',
                style: _text(16, FontWeight.w700, _Palette.ink),
              ),
            ),
          ),
        ],
        if (_isLoading)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: CircularProgressIndicator(color: _Palette.tealDark),
            ),
          )
        else if (_error != null)
          SliverFillRemaining(hasScrollBody: false, child: _buildError())
        else if (_items.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: _buildEmpty())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (ctx, index) => _buildItem(_items[index], index),
                  childCount: _items.length,
                ),
              ),
            ),
      ],
    );
  }

  // "Halo, ..." + judul halaman, seperti header homepage.
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pantau kulitmu',
                    style: _text(13, FontWeight.w500, _Palette.tealDark)),
                const SizedBox(height: 2),
                Text('Riwayat Scan',
                    style: _text(24, FontWeight.w700, _Palette.ink)),
              ],
            ),
          ),
          InkWell(
            onTap: _loadHistory,
            customBorder: const CircleBorder(),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: _Palette.teal, width: 1.5),
              ),
              child: const Icon(Icons.refresh_rounded,
                  color: _Palette.tealDark, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  // Banner pink + maskot, seperti banner "Yuk, kenali kulitmu!".
  Widget _buildBanner() {
    final count = _items.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 18, 14),
        decoration: BoxDecoration(
          color: _Palette.pink,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            const SkinlyMascot(width: 84, height: 84, animated: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Yuk, cek lagi!',
                    style: _text(17, FontWeight.w700, Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$count riwayat scan tersimpan.',
                    style: _text(11, FontWeight.w400, Colors.white70),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.scan),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Scan',
                              style:
                              _text(12, FontWeight.w600, _Palette.ink)),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_rounded,
                              size: 14, color: _Palette.ink),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 300.ms),
    );
  }

  Widget _buildItem(ScanHistoryItem item, int index) {
    final tone = _toneFor(item.skinType);
    final imageUrl = _imageUrl(item.imagePath);

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) async {
        await _deleteItem(item);
        return false;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: tone.bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => context.push('/history/${item.id}'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Chip kecil seperti label "dry" di detail konten.
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.28),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${item.confidencePercent}% yakin',
                            style: _text(10, FontWeight.w600, tone.fg),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.skinTypeLabel,
                          style: _text(18, FontWeight.w700, tone.fg,
                              height: 1.2),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormatter.formatRelative(item.createdAt),
                          style: _text(11, FontWeight.w400,
                              tone.fg.withOpacity(0.85)),
                        ),
                        const SizedBox(height: 10),
                        // Tombol pink "Lihat Lengkap" seperti di kartu desain.
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: tone.bg == const Color(0xFFF4CE99)
                                ? Colors.white
                                : _Palette.pink,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Lihat Lengkap',
                            style: _text(
                              10,
                              FontWeight.w600,
                              tone.bg == const Color(0xFFF4CE99)
                                  ? _Palette.pink
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.28),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: imageUrl != null
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.face_retouching_natural_rounded,
                              color: tone.fg,
                              size: 28,
                            ),
                          )
                        : Icon(
                            Icons.face_retouching_natural_rounded,
                            color: tone.fg,
                            size: 28,
                          ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded,
                        color: tone.fg.withOpacity(0.9), size: 22),
                    onPressed: () => _deleteItem(item),
                    tooltip: 'Hapus riwayat',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 50).ms, duration: 300.ms);
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 8, 32, 110),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SkinlyMascot(
            width: 110,
            height: 110,
            animated: true,
            variant: SkinlyMascotVariant.happy,
          ),
          const SizedBox(height: 16),
          Text('Belum Ada Riwayat Scan',
              style: _text(17, FontWeight.w700, _Palette.ink),
              textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            'Hasil scan wajahmu akan tersimpan di sini supaya kamu bisa memantau perubahan kulit.',
            style: _text(12, FontWeight.w400, _Palette.inkSoft, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          _pillButton('Scan Sekarang', Icons.camera_alt_rounded,
                  () => context.push(AppRoutes.scan)),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 8, 32, 110),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SkinlyMascot(width: 90, height: 90),
          const SizedBox(height: 16),
          Text('Terjadi Kesalahan',
              style: _text(17, FontWeight.w700, AppColors.error)),
          const SizedBox(height: 6),
          Text(
            _error!,
            style: _text(12, FontWeight.w400, _Palette.inkSoft, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          _pillButton('Coba Lagi', Icons.refresh_rounded, _loadHistory),
        ],
      ),
    );
  }

  Widget _pillButton(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        decoration: BoxDecoration(
          color: _Palette.pink,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(label, style: _text(13, FontWeight.w600, Colors.white)),
          ],
        ),
      ),
    );
  }
}