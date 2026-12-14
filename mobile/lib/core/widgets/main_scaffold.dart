import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../router/app_router.dart';
import '../theme/app_text_styles.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  // Urutan tab: Beranda, Pelajari, [Scan], Riwayat, Profil
  int _getCurrentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith(AppRoutes.knowledge)) return 1;
    if (location.startsWith(AppRoutes.history)) return 2;
    if (location.startsWith(AppRoutes.profile)) return 3;
    return 0; // home
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.home);
        break;
      case 1:
        context.go(AppRoutes.knowledge);
        break;
      case 2:
        context.go(AppRoutes.history);
        break;
      case 3:
        context.go(AppRoutes.profile);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      extendBody: true,
      bottomNavigationBar: SkinlyBottomNav(
        currentIndex: _getCurrentIndex(context),
        onTap: (i) => _onTap(context, i),
        onScanTap: () => context.push(AppRoutes.scan),
      ),
    );
  }
}

/// Navbar pill melayang, mengikuti desain Figma:
/// bar biru, tombol scan pink, item aktif = lingkaran putih transparan tipis.
class SkinlyBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onScanTap;

  const SkinlyBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onScanTap,
  });

  // ── Warna & ukuran (ubah di sini untuk menyetel tampilan) ──
  static const Color _barColor = Color(0xFF4F86E0); // biru
  static const Color _scanColor = Color(0xFFF2689B); // pink
  static const double _barHeight = 68;
  static const double _itemSize = 58; // lingkaran item aktif
  static const double _maxWidth = 340; // jangan terlalu lebar

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Container(
              height: _barHeight,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: _barColor,
                borderRadius: BorderRadius.circular(_barHeight / 2),
                boxShadow: [
                  BoxShadow(
                    color: _barColor.withOpacity(0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _NavItem(
                      icon: Icons.home_rounded,
                      label: 'Beranda',
                      size: _itemSize,
                      isActive: currentIndex == 0,
                      onTap: () => onTap(0),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.send_rounded,
                      label: 'Pelajari',
                      size: _itemSize,
                      isActive: currentIndex == 1,
                      onTap: () => onTap(1),
                    ),
                  ),

                  // Tombol scan di tengah: lingkaran pink + label
                  Expanded(
                    child: Center(
                      child: Semantics(
                        button: true,
                        label: 'Scan wajah',
                        child: Material(
                          color: _scanColor,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onScanTap,
                            child: SizedBox(
                              width: _itemSize,
                              height: _itemSize,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.document_scanner_outlined,
                                      color: Colors.white, size: 24),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Scan',
                                    maxLines: 1,
                                    style: AppTextStyles.poppins(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  Expanded(
                    child: _NavItem(
                      icon: Icons.history_rounded,
                      label: 'Riwayat',
                      size: _itemSize,
                      isActive: currentIndex == 2,
                      onTap: () => onTap(2),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.person_rounded,
                      label: 'Profil',
                      size: _itemSize,
                      isActive: currentIndex == 3,
                      onTap: () => onTap(3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Satu item: ikon + label. Aktif = lingkaran putih transparan tipis.
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final double size;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.size,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? Colors.white : Colors.white.withOpacity(0.75);

    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: size,
            height: size,
            decoration: BoxDecoration(
              // Warna tipis saja, bukan hijau.
              color: isActive
                  ? Colors.white.withOpacity(0.2)
                  : Colors.transparent,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 24, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  style: AppTextStyles.poppins(
                    fontSize: 10,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}