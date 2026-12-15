import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';

/// Tombol kembali bulat putih dengan bayangan (sesuai Figma).
class SkinlyBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const SkinlyBackButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Kembali',
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 5,
        shadowColor: AppColors.primaryDark.withOpacity(0.28),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed ??
                  () {
                if (context.canPop()) {
                  context.pop();
                }
              },
          child: const SizedBox(
            width: 46,
            height: 46,
            child: Icon(
              Icons.chevron_left_rounded,
              size: 32,
              color: AppColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bungkus body halaman dengan ini. Tombol mengambang, tidak memotong konten.
class SkinlyBackOverlay extends StatelessWidget {
  final Widget child;
  final VoidCallback? onBack;
  const SkinlyBackOverlay({super.key, required this.child, this.onBack});

  static const double _gap = 24; // jarak tombol dari tepi atas
  static const double _buttonSize = 46;

  /// Padding atas yang harus diberikan konten supaya tidak tertimpa tombol.
  static double contentTop(BuildContext context) =>
      MediaQuery.of(context).padding.top + _gap + _buttonSize + 8;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          top: topInset + _gap,
          left: 20,
          child: SkinlyBackButton(onPressed: onBack),
        ),
      ],
    );
  }
}