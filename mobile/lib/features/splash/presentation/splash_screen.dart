import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/router/app_router.dart';
import '../../auth/presentation/auth_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Ukuran frame desain Figma
  static const double _designW = 393;
  static const double _designH = 852;

  // Posisi elemen di frame 1 (hijau penuh) dan frame 2 (bunga di bawah)
  static const Rect _face1 = Rect.fromLTWH(74, 282, 245, 207);
  static const Rect _face2 = Rect.fromLTWH(106, 627, 201, 170);
  static const Rect _logo1 = Rect.fromLTWH(104, 499, 186, 69);
  static const double _logoRise = 272; // logo naik 272px di frame 2

  static const Color _green = Color(0xFF66C7BD);
  static const Color _logoGreen = Color(0xFF6CC9BF);

  late final AnimationController _controller;
  late final Animation<double> _intro;
  late final Animation<double> _shrink;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    // 0% - 20%: muncul, 20% - 50%: diam sebentar, 50% - 100%: mengecil
    _intro = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.2, curve: Curves.easeOut),
    );
    _shrink = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 1.0, curve: Curves.easeInOutCubic),
    );

    _controller.forward();
    _goToNextScreen();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _goToNextScreen() async {
    // Cek auth berjalan bersamaan dengan animasi.
    // catchError supaya splash tidak macet kalau backend mati / token rusak.
    final authCheck = ref
        .read(authControllerProvider.notifier)
        .checkAuthStatus()
        .catchError((_) {});

    await Future.wait([
      authCheck,
      Future.delayed(const Duration(milliseconds: 3300)),
    ]);

    // Widget bisa sudah di-dispose selama menunggu
    if (!mounted) return;

    final authState = ref.read(authControllerProvider);

    bool hasSeenOnboarding = false;
    try {
      hasSeenOnboarding =
      await ref.read(authStorageProvider).hasSeenOnboarding();
    } catch (e) {
      debugPrint('Splash: gagal baca flag onboarding — $e');
    }

    if (!mounted) return;

    if (authState.isAuthenticated) {
      context.go(AppRoutes.home);
    } else if (!hasSeenOnboarding) {
      context.go(AppRoutes.onboarding);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          // Skala seragam, rata tengah horizontal, menempel di bawah
          final k = (w / _designW) < (h / _designH)
              ? w / _designW
              : h / _designH;
          final dx = (w - _designW * k) / 2;
          final dy = h - _designH * k;

          Rect toScreen(Rect r) => Rect.fromLTWH(
            dx + r.left * k,
            dy + r.top * k,
            r.width * k,
            r.height * k,
          );

          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _shrink.value; // 0 -> 1
              final intro = _intro.value;

              // Hijau penuh memudar di awal proses mengecil
              final fullGreenOpacity = (1 - (t / 0.35)).clamp(0.0, 1.0);
              // Bunga mengecil dari sangat besar ke ukuran akhir
              final flowerScale = 8.0 + (1.0 - 8.0) * t;

              final faceRect = toScreen(Rect.lerp(_face1, _face2, t)!);
              final logoRect = toScreen(
                _logo1.shift(Offset(0, -_logoRise * t)),
              );
              final logoColor = Color.lerp(Colors.white, _logoGreen, t)!;

              return Stack(
                children: [
                  // Bunga hijau (besar -> kecil di bawah)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _FlowerPainter(
                        scale: flowerScale,
                        k: k,
                        dx: dx,
                        dy: dy,
                        color: _green,
                      ),
                    ),
                  ),
                  // Jaminan latar hijau penuh di awal
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: fullGreenOpacity,
                        child: const ColoredBox(color: _green),
                      ),
                    ),
                  ),
                  // Tulisan Skinly
                  Positioned.fromRect(
                    rect: logoRect,
                    child: Opacity(
                      opacity: intro,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Text(
                          'Skinly',
                          style: TextStyle(
                            fontFamily: 'FredokaOne',
                            color: logoColor,
                            fontSize: 60,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Wajah
                  Positioned.fromRect(
                    rect: faceRect,
                    child: Opacity(
                      opacity: intro,
                      child: Image.asset(
                        'assets/images/mascot_face.png',
                        fit: BoxFit.fill,
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Menggambar bunga (6 elips) seperti di Figma, diskalakan dari titik tengah
/// wajah supaya saat besar menutupi seluruh layar.
class _FlowerPainter extends CustomPainter {
  final double scale;
  final double k;
  final double dx;
  final double dy;
  final Color color;

  _FlowerPainter({
    required this.scale,
    required this.k,
    required this.dx,
    required this.dy,
    required this.color,
  });

  // Titik tengah wajah pada frame akhir (desain)
  static const Offset _pivot = Offset(206.5, 712);

  static final List<Rect> _petals = [
    Rect.fromCenter(
        center: const Offset(188.156, 730.619), width: 272.236, height: 268.438),
    Rect.fromCenter(
        center: const Offset(200.87, 611.4), width: 211.74, height: 200.8),
    Rect.fromCenter(
        center: const Offset(110.97, 897.6), width: 211.74, height: 200.8),
    Rect.fromCenter(
        center: const Offset(289.332, 897.6), width: 211.74, height: 200.8),
    Rect.fromCenter(
        center: const Offset(357.13, 711.596), width: 211.74, height: 200.8),
    Rect.fromCenter(
        center: const Offset(35.87, 711.596), width: 211.74, height: 200.8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(dx + _pivot.dx * k, dy + _pivot.dy * k);
    canvas.scale(k * scale);
    canvas.translate(-_pivot.dx, -_pivot.dy);

    // Bayangan tipis di bawah bunga
    final shadow = Paint()
      ..color = const Color(0x40D5DFDE)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    for (final r in _petals) {
      canvas.drawOval(r.shift(const Offset(0, 7)), shadow);
    }

    final fill = Paint()..color = color;
    for (final r in _petals) {
      canvas.drawOval(r, fill);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FlowerPainter old) =>
      old.scale != scale ||
          old.k != k ||
          old.dx != dx ||
          old.dy != dy ||
          old.color != color;
}