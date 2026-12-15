import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/skinly_mascot.dart';
import '../data/scan_repository.dart';

/// Warna utama mengikuti tema aplikasi (AppColors).
/// Hanya aksen biru dan pink dari desain Figma yang dibuat lokal.
class _Palette {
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

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final _picker = ImagePicker();
  final _repo = ScanRepository();
  bool _isLoading = false;

  List<CameraDescription> _cameras = const [];
  CameraController? _cameraController;
  int _selectedCameraIndex = 0;
  bool _isInitializingCamera = false;
  bool _isCapturing = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!kIsWeb) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _cameraController = null;
    } else if (state == AppLifecycleState.resumed) {
      if (_cameras.isNotEmpty) {
        _startCameraController(_cameras[_selectedCameraIndex]);
      }
    }
  }

  Future<void> _initCamera() async {
    if (_isInitializingCamera) return;
    setState(() {
      _isInitializingCamera = true;
      _cameraError = null;
    });

    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (mounted) {
          setState(() {
            _isInitializingCamera = false;
            _cameraError = 'Izin kamera belum diberikan.';
          });
          _showPermissionDenied('kamera');
        }
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _isInitializingCamera = false;
            _cameraError = 'Kamera tidak ditemukan pada perangkat ini.';
          });
        }
        return;
      }

      // Utamakan kamera depan untuk foto wajah.
      final frontIndex = cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _cameras = cameras;
      _selectedCameraIndex = frontIndex != -1 ? frontIndex : 0;

      await _startCameraController(_cameras[_selectedCameraIndex]);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializingCamera = false;
          _cameraError = 'Gagal membuka kamera: $e';
        });
      }
    }
  }

  Future<void> _startCameraController(CameraDescription camera) async {
    final previous = _cameraController;
    _cameraController = null;
    await previous?.dispose();

    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _isInitializingCamera = false;
        _cameraError = null;
      });
    } catch (e) {
      await controller.dispose();
      if (mounted) {
        setState(() {
          _isInitializingCamera = false;
          _cameraError = 'Gagal memulai pratinjau kamera.';
        });
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isInitializingCamera || _isCapturing) return;
    setState(() => _isInitializingCamera = true);
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _startCameraController(_cameras[_selectedCameraIndex]);
  }

  Future<void> _capturePhoto() async {
    if (_isLoading || _isCapturing) return;

    final controller = _cameraController;
    if (!kIsWeb && controller != null && controller.value.isInitialized) {
      setState(() => _isCapturing = true);
      try {
        final file = await controller.takePicture();
        if (mounted) {
          await _analyzeImage(file);
        }
      } catch (e) {
        if (mounted) {
          _showPhotoRejectedDialog('Gagal mengambil foto: $e');
        }
      } finally {
        if (mounted) {
          setState(() => _isCapturing = false);
        }
      }
      return;
    }

    // Fallback (web atau jika kamera internal belum siap)
    await _pickFromCamera();
  }

  Future<void> _pickFromCamera() async {
    // Di web, izin kamera dikelola browser sendiri.
    if (!kIsWeb) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        _showPermissionDenied('kamera');
        return;
      }
    }
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 90,
      preferredCameraDevice: CameraDevice.front,
    );
    if (file != null) _analyzeImage(file);
  }

  Future<void> _pickFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 90,
    );
    if (file != null) _analyzeImage(file);
  }

  // Dialog dengan gaya yang sama: maskot, judul, pesan, lalu tombol pill.
  void _showStyledDialog({
    required String title,
    required Color titleColor,
    required String message,
    required Color messageColor,
    required List<Widget> actions,
  }) {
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
              const SkinlyMascot(
                width: 80,
                height: 80,
                variant: SkinlyMascotVariant.happy,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: _text(18, FontWeight.w700, titleColor),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: _text(12, FontWeight.w400, messageColor, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }

  Widget _pillButton(
      String label,
      VoidCallback onTap, {
        Color color = _Palette.pink,
        Color textColor = Colors.white,
        Color? borderColor,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border: borderColor != null
              ? Border.all(color: borderColor, width: 1.5)
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: _text(13, FontWeight.w600, textColor),
        ),
      ),
    );
  }

  void _showPermissionDenied(String type) {
    _showStyledDialog(
      title: 'Izin $type Diperlukan',
      titleColor: _Palette.ink,
      message:
      'Skinly membutuhkan izin akses $type agar dapat memotret wajahmu untuk dianalisis jenis kulitnya.',
      messageColor: _Palette.inkSoft,
      actions: [
        Builder(
          builder: (ctx) => Row(
            children: [
              Expanded(
                child: _pillButton(
                  'Batal',
                      () => Navigator.pop(ctx),
                  color: Colors.white,
                  textColor: _Palette.inkSoft,
                  borderColor: _Palette.inkSoft.withOpacity(0.35),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _pillButton(
                  'Pengaturan',
                      () {
                    Navigator.pop(ctx);
                    openAppSettings();
                  },
                  color: _Palette.blue,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showPhotoRejectedDialog(String message) {
    _showStyledDialog(
      title: 'Foto Perlu Diperbaiki',
      titleColor: AppColors.error,
      message: message,
      messageColor: _Palette.ink,
      actions: [
        Builder(
          builder: (ctx) => _pillButton('Ambil Foto Ulang', () {
            Navigator.pop(ctx);
            if (_cameraController == null && !kIsWeb) {
              _initCamera();
            }
          }),
        ),
      ],
    );
  }

  // Foto dibaca sebagai bytes (Uint8List) supaya jalan di HP maupun web.
  Future<void> _analyzeImage(XFile file) async {
    setState(() => _isLoading = true);

    try {
      final bytes = await file.readAsBytes();
      final result = await _repo.analyze(bytes);

      // Simpan otomatis ke riwayat. Jika gagal (mis. offline), hasil tetap ditampilkan.
      try {
        await _repo.saveResult(result, imageBytes: bytes);
      } catch (_) {
        // Abaikan agar pengguna tetap bisa melihat hasil scan.
      }

      if (mounted) {
        context.push(AppRoutes.result, extra: {
          'result': result,
          'imageBytes': bytes,
        });
      }
    } catch (e) {
      if (mounted) {
        _showPhotoRejectedDialog(e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cameraBg,
      body: Stack(
        children: [
          // Pratinjau kamera layar penuh (placeholder sebelum foto diambil)
          Positioned.fill(child: _buildPreview()),

          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(child: _buildFrameArea()),
                _buildTips(),
                _buildControls(),
              ],
            ),
          ),

          // Loading Overlay Beranimasi
          if (_isLoading) const LoadingOverlay(),
        ],
      ),
    );
  }

  static const _cameraBg = Color(0xFF0B1418);

  // Latar layar penuh: pratinjau kamera langsung (fallback gradasi gelap jika belum siap).
  Widget _buildPreview() {
    final controller = _cameraController;
    if (controller != null && controller.value.isInitialized) {
      final previewSize = controller.value.previewSize;
      return Stack(
        fit: StackFit.expand,
        children: [
          if (previewSize != null)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: previewSize.height,
                height: previewSize.width,
                child: CameraPreview(controller),
              ),
            )
          else
            CameraPreview(controller),
          // Scrim tipis di atas & bawah agar teks & tombol tetap jelas terbaca
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.45),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withOpacity(0.60),
                ],
                stops: const [0.0, 0.2, 0.72, 1.0],
              ),
            ),
          ),
        ],
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1C3C42), Color(0xFF0B1418)],
        ),
      ),
      child: Center(
        child: _isInitializingCamera
            ? const CircularProgressIndicator(color: _Palette.teal)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.face_retouching_natural_rounded,
                    size: 150,
                    color: Colors.white.withOpacity(0.07),
                  ),
                  if (_cameraError != null) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        _cameraError!,
                        textAlign: TextAlign.center,
                        style: _text(12, FontWeight.w500, Colors.white70),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  // Tombol kembali bulat putih kecil + judul di tengah, seperti di Figma.
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          InkWell(
            onTap: () => context.pop(),
            customBorder: const CircleBorder(),
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: _Palette.tealDark, size: 16),
            ),
          ),
          Expanded(
            child: Text(
              'Periksa Wajahmu',
              textAlign: TextAlign.center,
              style: _text(16, FontWeight.w700, Colors.white),
            ),
          ),
          if (_cameras.length > 1)
            InkWell(
              onTap: _switchCamera,
              customBorder: const CircleBorder(),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.22),
                ),
                child: const Icon(
                  Icons.cameraswitch_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            )
          else
            const SizedBox(width: 38),
        ],
      ),
    );
  }

  // Bingkai sudut membulat di tengah + petunjuk di bawahnya.
  Widget _buildFrameArea() {
    return LayoutBuilder(
      builder: (context, c) {
        final side = (c.maxWidth * 0.68).clamp(0.0, c.maxHeight * 0.66);
        final frameH = side * 1.12;
        return Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: side,
              height: frameH,
              child: CustomPaint(painter: _FrameCornersPainter()),
            ),
            Positioned(
              top: (c.maxHeight + frameH) / 2 + 14,
              left: 24,
              right: 24,
              child: Text(
                'Posisikan wajah di dalam bingkai',
                textAlign: TextAlign.center,
                style: _text(12, FontWeight.w500, Colors.white.withOpacity(0.8)),
              ),
            ),
          ],
        );
      },
    );
  }

  // Tips ringkas: satu baris tipis semi-transparan, tanpa kartu putih.
  Widget _buildTips() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildScanTip(Icons.wb_sunny_outlined, 'Cahaya Terang'),
          _buildScanTip(Icons.accessibility_new_rounded, 'Wajah Lurus'),
          _buildScanTip(Icons.auto_fix_off_rounded, 'Tanpa Filter'),
        ],
      ),
    );
  }

  Widget _buildScanTip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _Palette.teal, size: 15),
        const SizedBox(width: 5),
        Text(label,
            style: _text(10, FontWeight.w500, Colors.white.withOpacity(0.85))),
      ],
    );
  }

  // Galeri – scan (teal, utama) – contoh, bulat semi-transparan seperti Figma.
  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 22),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _sideButton(
            icon: Icons.add_photo_alternate_outlined,
            tooltip: 'Pilih dari galeri',
            onTap: _isLoading ? null : _pickFromGallery,
          ),

          // Tombol utama: ambil foto langsung dari kamera dalam aplikasi
          Tooltip(
            message: 'Ambil foto',
            child: GestureDetector(
              onTap: (_isLoading || _isCapturing) ? null : _capturePhoto,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _Palette.teal,
                  boxShadow: [
                    BoxShadow(
                      color: _Palette.teal.withOpacity(0.45),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.center_focus_strong_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),

          _sideButton(
            icon: Icons.lightbulb_outline_rounded,
            tooltip: 'Contoh foto yang benar',
            onTap: () => context.push(AppRoutes.scanExample),
          ),
        ],
      ),
    );
  }

  Widget _sideButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.22),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 23),
        ),
      ),
    );
  }
}

// Bingkai sudut membulat (rounded corner brackets) seperti desain Figma.
class _FrameCornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    const r = 34.0; // radius sudut
    const len = 26.0; // panjang garis lurus setelah sudut
    const l = 0.0, t = 0.0;
    final rt = size.width, b = size.height;
    const radius = Radius.circular(r);

    final path = Path()
    // kiri-atas
      ..moveTo(l, t + r + len)
      ..lineTo(l, t + r)
      ..arcToPoint(const Offset(l + r, t), radius: radius)
      ..lineTo(l + r + len, t)
    // kanan-atas
      ..moveTo(rt - r - len, t)
      ..lineTo(rt - r, t)
      ..arcToPoint(Offset(rt, t + r), radius: radius)
      ..lineTo(rt, t + r + len)
    // kanan-bawah
      ..moveTo(rt, b - r - len)
      ..lineTo(rt, b - r)
      ..arcToPoint(Offset(rt - r, b), radius: radius)
      ..lineTo(rt - r - len, b)
    // kiri-bawah
      ..moveTo(l + r + len, b)
      ..lineTo(l + r, b)
      ..arcToPoint(Offset(l, b - r), radius: radius)
      ..lineTo(l, b - r - len);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}