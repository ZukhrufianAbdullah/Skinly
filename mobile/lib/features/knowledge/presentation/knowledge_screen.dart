import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/skinly_button.dart';
import '../data/knowledge_repository.dart';
import '../domain/article.dart';
import 'skin_type_knowledge_data.dart';
import 'package:google_fonts/google_fonts.dart';

class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  final _repo = KnowledgeRepository();
  final Map<SkinTypeKind, Article> _matchedArticles = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArticles();
  }

  Future<void> _loadArticles() async {
    setState(() => _isLoading = true);
    try {
      final list = await _repo.getArticles(category: 'jenis_kulit');
      final mapped = <SkinTypeKind, Article>{};
      for (final article in list.items) {
        final cfg = matchConfigFromArticle(article);
        if (cfg != null && !mapped.containsKey(cfg.kind)) {
          mapped[cfg.kind] = article;
        }
      }
      if (mounted) {
        setState(() {
          _matchedArticles
            ..clear()
            ..addAll(mapped);
        });
      }
    } catch (_) {
      // Tetap tampilkan 4 kartu dengan data default bila backend belum terjangkau.
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openDetail(SkinTypeKnowledgeConfig config) {
    final article = _matchedArticles[config.kind];
    final targetId = article?.id ?? config.key;
    context.push('/knowledge/$targetId');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: RefreshIndicator(
              onRefresh: _loadArticles,
              color: AppColors.primaryDark,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kenali Jenis Kulit',
                      style: AppTextStyles.headlineLarge.copyWith(
                        color: AppColors.primaryDark,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.06, end: 0),
                    const SizedBox(height: 6),
                    Text(
                      'Pilih jenis kulit untuk melihat ciri, perawatan, dan rekomendasinya',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textDark,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ).animate().fadeIn(delay: 60.ms, duration: 300.ms),
                    const SizedBox(height: 20),
                    if (_isLoading && _matchedArticles.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(
                          minHeight: 2.5,
                          color: AppColors.primary,
                          backgroundColor: AppColors.primaryBackground,
                        ),
                      ),
                    for (var i = 0; i < kSkinTypeConfigs.length; i++)
                      _SkinTypeKnowledgeCard(
                        config: kSkinTypeConfigs[i],
                        description: extractDescriptionForConfig(
                          kSkinTypeConfigs[i],
                          _matchedArticles[kSkinTypeConfigs[i].kind],
                        ),
                        onTap: () => _openDetail(kSkinTypeConfigs[i]),
                      )
                          .animate()
                          .fadeIn(
                        delay: Duration(milliseconds: 100 + i * 70),
                        duration: 320.ms,
                      )
                          .slideY(begin: 0.06, end: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkinTypeKnowledgeCard extends StatelessWidget {
  final SkinTypeKnowledgeConfig config;
  final String description;
  final VoidCallback onTap;

  const _SkinTypeKnowledgeCard({
    required this.config,
    required this.description,
    required this.onTap,
  });

  // Foto lebih kecil mengikuti Figma (~36% lebar kartu)
  static const double _imgW = 124;
  static const double _imgH = 84;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: config.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: config.cardColor.withValues(alpha: 0.30),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _FacetOverlayPainter()),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Judul selalu satu baris (mengecil otomatis bila sempit)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                config.title,
                                maxLines: 1,
                                style: AppTextStyles.headlineMedium.copyWith(
                                  color: AppColors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  height: 1.15,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.white.withValues(alpha: 0.95),
                                fontSize: 10,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            // Tombol tipis memakai komponen SkinlyButton
                            SkinlyButton(
                              text: 'Lebih Lengkap',
                              onPressed: onTap,
                              width: 108,
                              height: 24,
                              fontSize: 10,
                              padding: EdgeInsets.zero,
                              textStyle: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: _imgW,
                          height: _imgH,
                          child: Image.asset(
                            config.imageAsset,
                            fit: BoxFit.cover,
                            semanticLabel: config.title,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppColors.white.withValues(alpha: 0.25),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.face_retouching_natural_rounded,
                                color: AppColors.white,
                                size: 36,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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
/// Efek bidang geometris halus seperti pada desain kartu Figma.
class _FacetOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final lightPaint = Paint()..color = Colors.white.withValues(alpha: 0.09);
    final darkPaint = Paint()..color = Colors.black.withValues(alpha: 0.04);

    final topLeftFacet = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.42, 0)
      ..lineTo(size.width * 0.22, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(topLeftFacet, lightPaint);

    final rightFacet = Path()
      ..moveTo(size.width * 0.62, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.65)
      ..close();
    canvas.drawPath(rightFacet, darkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}