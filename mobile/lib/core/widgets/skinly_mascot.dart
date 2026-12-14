import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum SkinlyMascotVariant {
  face,     // mascot_face.png (wajah saja, splash)
  happy,    // mascot_skinly.png (bunga tersenyum polos)
  hello,    // skinly_hello.png (tersenyum + bintang, onboarding slide 1)
  sparkle,  // mascot_sparkle.png (mata terbuka + bintang, slide 2)
  excited,  // maskot_excited.png (tanda seru, slide 3)
}

class SkinlyMascot extends StatefulWidget {
  final double width;
  final double height;
  final SkinlyMascotVariant variant;
  final bool animated;
  final BoxFit fit;

  const SkinlyMascot({
    super.key,
    this.width = 160,
    this.height = 160,
    this.variant = SkinlyMascotVariant.happy,
    this.animated = false,
    this.fit = BoxFit.contain,
  });

  @override
  State<SkinlyMascot> createState() => _SkinlyMascotState();
}

class _SkinlyMascotState extends State<SkinlyMascot>
    with SingleTickerProviderStateMixin {
  AnimationController? _animController;
  Animation<double>? _floatAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.animated) {
      _animController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2000),
      )..repeat(reverse: true);

      _floatAnimation = Tween<double>(begin: 0.0, end: -10.0).animate(
        CurvedAnimation(
          parent: _animController!,
          curve: Curves.easeInOutSine,
        ),
      );
    }
  }

  @override
  void dispose() {
    _animController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String assetPath;
    switch (widget.variant) {
      case SkinlyMascotVariant.face:
        assetPath = 'assets/images/mascot_face.png';
        break;
      case SkinlyMascotVariant.happy:
        assetPath = 'assets/images/mascot_skinly.png';
        break;
      case SkinlyMascotVariant.hello:
        assetPath = 'assets/images/skinly_hello.png';
        break;
      case SkinlyMascotVariant.sparkle:
        assetPath = 'assets/images/mascot_sparkle.png';
        break;
      case SkinlyMascotVariant.excited:
        assetPath = 'assets/images/maskot_excited.png';
        break;
    }

    Widget imageWidget = Image.asset(
      assetPath,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      errorBuilder: (context, error, stackTrace) {
        // Fallback anggun jika aset gambar gagal dimuat
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              Icons.face_retouching_natural_rounded,
              size: widget.width * 0.45,
              color: AppColors.primaryDark,
            ),
          ),
        );
      },
    );

    if (widget.animated &&
        _floatAnimation != null &&
        !MediaQuery.of(context).disableAnimations) {
      return AnimatedBuilder(
        animation: _floatAnimation!,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _floatAnimation!.value),
            child: child,
          );
        },
        child: imageWidget,
      );
    }

    return imageWidget;
  }
}