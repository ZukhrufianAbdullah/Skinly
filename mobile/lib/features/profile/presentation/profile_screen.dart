import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/skinly_button.dart';
import '../../../core/widgets/skinly_dialog.dart';
import '../../../core/widgets/skinly_mascot.dart';
import '../../../core/widgets/skinly_text_field.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../core/router/app_router.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../history/data/history_repository.dart';
import '../../history/domain/scan_history.dart';
import 'profile_photo_provider.dart';

/// Palet dari desain Figma (sama dengan layar Riwayat).
class _Palette {
  static const background = Color(0xFFF6F9FE);
  static const teal = Color(0xFF5CCBBE);
  static const tealDark = Color(0xFF1F9C8F);
  static const blue = Color(0xFF4F86E0);
  static const pink = Color(0xFFF2689B);
  static const peach = Color(0xFFFBD8A6);
  static const peachInk = Color(0xFF5A3B12);
  static const ink = Color(0xFF1E2A3B);
  static const inkSoft = Color(0xFF6B7A90);
}

TextStyle _text(
    double size,
    FontWeight weight,
    Color color, {
      double? height,
    }) => AppTextStyles.poppins(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
);

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _historyRepo = HistoryRepository();
  List<ScanHistoryItem> _scans = [];
  bool _statsLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final list = await _historyRepo.getHistory();
      if (mounted) setState(() => _scans = list.items);
    } catch (_) {
      // Statistik opsional: kalau gagal, tampilkan "-".
    } finally {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  String get _scanCount {
    if (_statsLoading) return '...';
    return '${_scans.length} kali';
  }

  Future<void> _handleLogout() async {
    final confirm = await SkinlyDialog.show(
      context: context,
      title: 'Keluar dari Akun?',
      message:
      'Kamu perlu login kembali untuk mengakses riwayat dan rekomendasi kulitmu.',
      confirmText: 'Keluar',
      cancelText: 'Batal',
      isDestructive: true,
      icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 40),
    );

    if (confirm == true) {
      await ref.read(authControllerProvider.notifier).logout();
      if (mounted) context.go(AppRoutes.login);
    }
  }

  void _snack(String message, {Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color ?? _Palette.tealDark,
        behavior: SnackBarBehavior.floating,
        // Beri jarak bawah supaya tidak menutupi navbar melayang.
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 100),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Text(message, style: _text(13, FontWeight.w500, Colors.white)),
      ),
    );
  }

  Future<void> _pickPhoto({required bool camera}) async {
    try {
      final notifier = ref.read(profilePhotoProvider.notifier);
      final changed = camera
          ? await notifier.pickFromCamera()
          : await notifier.pickFromGallery();
      if (changed) _snack('Foto profil diperbarui.');
    } catch (e) {
      _snack('Gagal memilih foto: $e', color: AppColors.error);
    }
  }

  Future<void> _removePhoto() async {
    await ref.read(profilePhotoProvider.notifier).remove();
    _snack('Foto profil dihapus.');
  }

  // Menu ubah / hapus foto profil (dipakai tombol kamera dan tombol Edit).
  void _showPhotoSheet() {
    final hasPhoto = ref.read(profilePhotoProvider) != null;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _Palette.inkSoft.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Foto Profil',
                  style: _text(16, FontWeight.w700, _Palette.ink)),
              const SizedBox(height: 12),
              _sheetOption(
                icon: Icons.photo_library_outlined,
                tint: _Palette.blue,
                label: 'Pilih foto dari galeri',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(camera: false);
                },
              ),
              const SizedBox(height: 8),
              _sheetOption(
                icon: Icons.photo_camera_outlined,
                tint: _Palette.pink,
                label: 'Ambil foto kamera',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(camera: true);
                },
              ),
              if (hasPhoto) ...[
                const SizedBox(height: 8),
                _sheetOption(
                  icon: Icons.delete_outline_rounded,
                  tint: AppColors.error,
                  label: 'Hapus foto (pakai inisial)',
                  onTap: () {
                    Navigator.pop(ctx);
                    _removePhoto();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Tombol "Edit" di kartu profil membuka form username / password.
  Future<void> _showEditSheet(String username) async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EditAccountSheet(currentUsername: username),
    );
    if (message != null) _snack(message);
  }

  Widget _sheetOption({
    required IconData icon,
    required Color tint,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            _iconBox(icon, tint),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: _text(13, FontWeight.w600, _Palette.ink)),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SkinlyMascot(width: 80, height: 80),
              const SizedBox(height: 14),
              Text('Skinly v1.0.0',
                  style: _text(20, FontWeight.w700, _Palette.ink)),
              const SizedBox(height: 8),
              Text(
                'Aplikasi pendeteksi jenis kulit wajah berbasis Machine Learning (MobileNetV2 Transfer Learning).',
                style: _text(12, FontWeight.w400, _Palette.inkSoft, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Dibuat dengan ❤️ untuk membantu merawat kulit sehatmu.',
                style: _text(11, FontWeight.w400, _Palette.inkSoft),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: _Palette.pink,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text('Tutup',
                      textAlign: TextAlign.center,
                      style: _text(13, FontWeight.w600, Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.name ?? 'Pengguna Skinly';
    final username = user?.username ?? 'skinly_user';
    final email = user?.email ?? '-';
    final photoBytes = ref.watch(profilePhotoProvider);

    return Scaffold(
      backgroundColor: _Palette.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadStats,
          color: _Palette.tealDark,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Profil', style: _text(24, FontWeight.w700, _Palette.ink)),
                _buildProfileCard(
                    name, email, username, userPhotoUrl(user), photoBytes),
                const SizedBox(height: 0),

                _sectionTitle('Akun'),
                _card(children: [
                  _infoRow(
                    icon: Icons.alternate_email_rounded,
                    tint: _Palette.blue,
                    label: 'Username',
                    value: '@$username',
                  ),
                  _divider(),
                  _infoRow(
                    icon: Icons.mail_outline_rounded,
                    tint: _Palette.teal,
                    label: 'Email',
                    value: email,
                  ),
                  _divider(),
                  _menuRow(
                    icon: Icons.history_rounded,
                    tint: _Palette.pink,
                    title: 'Riwayat Scan',
                    subtitle: 'Lihat hasil scan kulitmu sebelumnya',
                    onTap: () => context.go(AppRoutes.history),
                  ),
                ]),
                const SizedBox(height: 24),

                _sectionTitle('Bantuan & Info'),
                _card(children: [
                  _menuRow(
                    icon: Icons.chat_bubble_outline_rounded,
                    tint: _Palette.blue,
                    title: 'Beri Masukan & Ulasan',
                    subtitle: 'Saran dan penilaian kepuasan fitur',
                    onTap: () => context.push(AppRoutes.feedback),
                  ),
                  _divider(),
                  _menuRow(
                    icon: Icons.lightbulb_outline_rounded,
                    tint: _Palette.peachInk,
                    bg: _Palette.peach,
                    title: 'Panduan Contoh Foto Scan',
                    subtitle: 'Tips pencahayaan & posisi wajah yang benar',
                    onTap: () => context.push(AppRoutes.scanExample),
                  ),
                  _divider(),
                  _menuRow(
                    icon: Icons.info_outline_rounded,
                    tint: _Palette.teal,
                    title: 'Tentang Skinly',
                    subtitle: 'Versi aplikasi dan teknologi model ML',
                    onTap: _showAboutDialog,
                  ),
                ]),
                const SizedBox(height: 28),

                // Tombol keluar
                GestureDetector(
                  onTap: _handleLogout,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.logoutButton,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Keluar Akun Ini',
                          style: _text(13, FontWeight.w600, Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Skinly v1.0.0',
                    style: _text(11, FontWeight.w400, _Palette.inkSoft),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  // Ukuran asli card_profile.png (393x252) dan posisi kotak teal di dalamnya.
  // Kalau hasilnya kurang pas, setel angka-angka ini.
  static const double _imgW = 393, _imgH = 252;
  static const double _rectL = 29, _rectT = 63, _rectW = 330, _rectH = 130;

  // Kartu profil memakai gambar assets/images/card_profile.png sebagai latar.
  // Bintang di gambar sengaja boleh keluar dari kotak teal.
  Widget _buildProfileCard(String name, String email, String username,
      String? photoUrl, Uint8List? photoBytes) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final scale = w / _rectW;
          final h = _rectH * scale;

          return SizedBox(
            width: w,
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Latar gambar (kotak teal pas dengan area konten)
                Positioned(
                  left: -_rectL * scale,
                  top: -_rectT * scale,
                  width: _imgW * scale,
                  height: _imgH * scale,
                  child: Image.asset(
                    'assets/images/card_profile.png',
                    fit: BoxFit.fill,
                    errorBuilder: (_, __, ___) => Padding(
                      padding: EdgeInsets.fromLTRB(
                        _rectL * scale,
                        _rectT * scale,
                        (_imgW - _rectL - _rectW) * scale,
                        (_imgH - _rectT - _rectH) * scale,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _Palette.teal,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                ),

                // Konten kartu
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildAvatar(name, photoUrl, photoBytes),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _text(
                                          17, FontWeight.w700, Colors.white),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () => _showEditSheet(username),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius:
                                        BorderRadius.circular(12),
                                      ),
                                      child: Text('Edit',
                                          style: _text(10, FontWeight.w600,
                                              _Palette.tealDark)),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _text(
                                    10, FontWeight.w400, Colors.white70),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _statChip('Total scan', _scanCount),
                                ],
                              ),
                            ],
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

  // Avatar memakai widget bersama UserAvatar (sama seperti di Beranda):
  // foto kalau ada, kalau tidak inisial nama. Tap area foto untuk ubah foto.
  Widget _buildAvatar(String name, String? photoUrl, Uint8List? photoBytes) {
    return Semantics(
      button: true,
      label: 'Ubah foto profil',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _showPhotoSheet,
        child: SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              UserAvatar(
                name: name,
                size: 64,
                photoUrl: photoUrl,
                photoBytes: photoBytes,
                borderColor: Colors.white,
                borderWidth: 3,
                fontSize: 26,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _Palette.pink,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      color: Colors.white, size: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statChip(String label, String value) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 116),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: _Palette.pink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _text(8, FontWeight.w400, Colors.white70)),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _text(12, FontWeight.w700, Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 10),
    child: Text(text, style: _text(16, FontWeight.w700, _Palette.ink)),
  );

  Widget _card({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _Palette.blue.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    indent: 70,
    endIndent: 16,
    color: _Palette.inkSoft.withValues(alpha: 0.15),
  );

  Widget _iconBox(IconData icon, Color tint, [Color? bg]) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bg ?? tint.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: tint, size: 21),
    );
  }

  // Baris informasi (tidak bisa diketuk).
  Widget _infoRow({
    required IconData icon,
    required Color tint,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _iconBox(icon, tint),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: _text(10, FontWeight.w400, _Palette.inkSoft)),
                const SizedBox(height: 1),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _text(13, FontWeight.w600, _Palette.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Baris menu (bisa diketuk).
  Widget _menuRow({
    required IconData icon,
    required Color tint,
    Color? bg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _iconBox(icon, tint, bg),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _text(13, FontWeight.w600, _Palette.ink)),
                  const SizedBox(height: 1),
                  Text(subtitle,
                      style: _text(10, FontWeight.w400, _Palette.inkSoft)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: _Palette.inkSoft, size: 22),
          ],
        ),
      ),
    );
  }
}

/// Form edit akun: username dan password.
/// Dipakai oleh tombol "Edit" di kartu profil.
class EditAccountSheet extends ConsumerStatefulWidget {
  final String currentUsername;

  const EditAccountSheet({super.key, required this.currentUsername});

  @override
  ConsumerState<EditAccountSheet> createState() => _EditAccountSheetState();
}

class _EditAccountSheetState extends ConsumerState<EditAccountSheet> {
  // 0 = username, 1 = password
  int _tab = 0;
  bool _saving = false;
  String? _formError;

  final _usernameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _usernameError;
  String? _currentPasswordError;
  String? _newPasswordError;
  String? _confirmPasswordError;

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.currentUsername;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchTab(int tab) {
    setState(() {
      _tab = tab;
      _formError = null;
      _usernameError = null;
      _currentPasswordError = null;
      _newPasswordError = null;
      _confirmPasswordError = null;
    });
  }

  Future<void> _submit() async {
    final notifier = ref.read(authControllerProvider.notifier);

    if (_tab == 0) {
      final username = _usernameController.text.trim().toLowerCase();
      final currentPassword = _currentPasswordController.text;

      String? usernameError;
      String? currentError;
      if (username.isEmpty) {
        usernameError = 'Username tidak boleh kosong.';
      } else if (username.length < 4) {
        usernameError = 'Username minimal 4 karakter.';
      } else if (username.length > 50) {
        usernameError = 'Username maksimal 50 karakter.';
      } else if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
        usernameError = 'Hanya huruf, angka, dan underscore yang diperbolehkan.';
      } else if (username == widget.currentUsername.toLowerCase()) {
        usernameError = 'Username belum diubah.';
      }
      if (currentPassword.isEmpty) {
        currentError = 'Password saat ini wajib diisi.';
      }

      setState(() {
        _usernameError = usernameError;
        _currentPasswordError = currentError;
        _formError = null;
      });
      if (usernameError != null || currentError != null) return;

      setState(() => _saving = true);
      final ok = await notifier.updateProfile(
        username: username,
        currentPassword: currentPassword,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      if (ok) {
        Navigator.pop(context, 'Username berhasil diperbarui.');
      } else {
        setState(() => _formError =
            ref.read(authControllerProvider).errorMessage ??
                'Gagal memperbarui username. Coba lagi.');
      }
      return;
    }

    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    String? currentError;
    String? newError;
    String? confirmError;
    if (currentPassword.isEmpty) {
      currentError = 'Password saat ini wajib diisi.';
    }
    if (newPassword.isEmpty) {
      newError = 'Password baru wajib diisi.';
    } else if (newPassword.length < 8) {
      newError = 'Password baru minimal 8 karakter.';
    }
    if (confirmPassword.isEmpty) {
      confirmError = 'Ulangi password baru.';
    } else if (confirmPassword != newPassword) {
      confirmError = 'Konfirmasi password tidak cocok.';
    }

    setState(() {
      _currentPasswordError = currentError;
      _newPasswordError = newError;
      _confirmPasswordError = confirmError;
      _formError = null;
    });
    if (currentError != null || newError != null || confirmError != null) {
      return;
    }

    setState(() => _saving = true);
    final ok = await notifier.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.pop(context, 'Password berhasil diperbarui.');
    } else {
      setState(() => _formError =
          ref.read(authControllerProvider).errorMessage ??
              'Gagal memperbarui password. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _Palette.inkSoft.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child:
                          Text('Edit Akun', style: _text(20, FontWeight.w700, _Palette.ink)),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                      color: _Palette.inkSoft,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Ubah username atau password akun Skinly-mu. Password saat ini diperlukan untuk verifikasi.',
                  style: _text(12, FontWeight.w400, _Palette.inkSoft, height: 1.45),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: _Palette.background,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _tabButton(
                          0, Icons.alternate_email_rounded, 'Username'),
                      ),
                      Expanded(
                        child: _tabButton(
                          1, Icons.lock_outline_rounded, 'Password'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (_tab == 0) ...[
                  _infoHint('Username saat ini', '@${widget.currentUsername}'),
                  const SizedBox(height: 16),
                  SkinlyTextField(
                    controller: _usernameController,
                    label: 'Username baru',
                    hintText: 'misalnya skinly_hebat',
                    prefixIcon: const Icon(Icons.alternate_email_rounded),
                    errorText: _usernameError,
                    onChanged: (_) => setState(() => _usernameError = null),
                  ),
                  const SizedBox(height: 14),
                  SkinlyTextField(
                    controller: _currentPasswordController,
                    label: 'Password saat ini',
                    hintText: 'Masukkan password saat ini',
                    isPassword: true,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    errorText: _currentPasswordError,
                    onChanged: (_) =>
                        setState(() => _currentPasswordError = null),
                  ),
                ] else ...[
                  SkinlyTextField(
                    controller: _currentPasswordController,
                    label: 'Password saat ini',
                    hintText: 'Masukkan password saat ini',
                    isPassword: true,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    errorText: _currentPasswordError,
                    onChanged: (_) =>
                        setState(() => _currentPasswordError = null),
                  ),
                  const SizedBox(height: 14),
                  SkinlyTextField(
                    controller: _newPasswordController,
                    label: 'Password baru',
                    hintText: 'Minimal 8 karakter',
                    isPassword: true,
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    errorText: _newPasswordError,
                    onChanged: (_) => setState(() => _newPasswordError = null),
                  ),
                  const SizedBox(height: 14),
                  SkinlyTextField(
                    controller: _confirmPasswordController,
                    label: 'Ulangi password baru',
                    hintText: 'Ketik ulang password baru',
                    isPassword: true,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    errorText: _confirmPasswordError,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    onChanged: (_) =>
                        setState(() => _confirmPasswordError = null),
                  ),
                ],
                if (_formError != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppColors.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_formError!,
                              style:
                                  _text(12, FontWeight.w500, AppColors.error)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                SkinlyButton(
                  text: _tab == 0 ? 'Simpan Username' : 'Simpan Password',
                  width: double.infinity,
                  variant: SkinlyButtonVariant.primaryTeal,
                  isLoading: _saving,
                  onPressed: _saving ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabButton(int index, IconData icon, String label) {
    final selected = _tab == index;
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: () => _switchTab(index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _Palette.blue.withValues(alpha: 0.12),
                    blurRadius: 8,
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 17,
                color: selected ? _Palette.tealDark : _Palette.inkSoft),
            const SizedBox(width: 6),
            Text(
              label,
              style: _text(
                13,
                selected ? FontWeight.w700 : FontWeight.w500,
                selected ? _Palette.tealDark : _Palette.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoHint(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _Palette.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _text(10, FontWeight.w500, _Palette.inkSoft)),
          const SizedBox(height: 2),
          Text(value, style: _text(13, FontWeight.w600, _Palette.ink)),
        ],
      ),
    );
  }
}