import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/skinly_button.dart';
import '../../../core/widgets/skinly_card.dart';
import '../../../core/widgets/skinly_mascot.dart';
import '../data/knowledge_repository.dart';
import '../domain/article.dart';
import 'skin_type_knowledge_data.dart';

class ArticleDetailScreen extends StatefulWidget {
  final String articleId;
  const ArticleDetailScreen({super.key, required this.articleId});

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  final _repo = KnowledgeRepository();
  Article? _article;
  SkinTypeKnowledgeConfig? _skinConfig;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final skinKey = normalizeSkinTypeKey(widget.articleId);
    final directConfig = skinKey == null ? null : findConfigByKey(skinKey);
    if (directConfig != null) {
      // ID berupa key jenis kulit (fallback offline atau deep-link langsung):
      // tetap coba ambil artikel dari backend tanpa gagal bila offline.
      Article? matched;
      try {
        final list = await _repo.getArticles(category: 'jenis_kulit');
        for (final item in list.items) {
          if (matchConfigFromArticle(item)?.kind == directConfig.kind) {
            matched = item;
            break;
          }
        }
      } catch (_) {
        matched = null;
      }
      if (mounted) {
        setState(() {
          _skinConfig = directConfig;
          _article = matched;
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final article = await _repo.getArticleDetail(widget.articleId);
      if (mounted) {
        setState(() {
          _article = article;
          _skinConfig = matchConfigFromArticle(article);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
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
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryDark),
      );
    }

    if (_error != null && _skinConfig == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SkinlyMascot(width: 80, height: 80),
            const SizedBox(height: 16),
            Text(
              'Gagal Memuat Konten',
              style: AppTextStyles.h3.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 6),
            Text(
              _error!,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            SkinlyButton(text: 'Coba Lagi', onPressed: _loadDetail),
          ],
        ),
      );
    }

    final config = _skinConfig;
    if (config == null && _article != null) {
      return _buildGenericArticle(_article!);
    }

    final resolvedConfig = config ?? kSkinTypeConfigs.first;
    final description = extractDescriptionForConfig(resolvedConfig, _article);
    final heroColor = detailHeroColor(resolvedConfig);

    return _wrapWithStickyHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroSkinCard(
            config: resolvedConfig,
            heroColor: heroColor,
            description: description,
          ),
          const SizedBox(height: 22),
          const _SectionHeading('Ciri-ciri'),
          const SizedBox(height: 12),
          _CharacteristicsGrid(items: resolvedConfig.ciriCiri),
          const SizedBox(height: 22),
          const _SectionHeading('Penyebab'),
          const SizedBox(height: 12),
          _CausesWrap(items: resolvedConfig.penyebab),
          const SizedBox(height: 22),
          const _SectionHeading('Tips & Perawatan'),
          const SizedBox(height: 12),
          _TipsTwoColumns(
            doItems: resolvedConfig.lakukan,
            avoidItems: resolvedConfig.hindari,
          ),
          const SizedBox(height: 22),
          const _SectionHeading('Rutinitas Harian'),
          const SizedBox(height: 12),
          _RoutineTwoColumns(
            morningSteps: resolvedConfig.rutinitasPagi,
            nightSteps: resolvedConfig.rutinitasMalam,
          ),
        ],
      ),
    );
  }

  /// Menahan header `< Kenali Jenis Kulit` tetap di atas saat konten di-scroll.
  Widget _wrapWithStickyHeader({required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          color: AppColors.white,
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
          child: _BackHeaderRow(onBack: () => context.pop()),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 120),
            child: child,
          ),
        ),
      ],
    );
  }

  /// Tampilan fallback bila ada artikel non-jenis-kulit yang dibuka lewat `/knowledge/:id`.
  Widget _buildGenericArticle(Article article) {
    return _wrapWithStickyHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    article.categoryLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primaryDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  article.title,
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  article.summary,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white.withValues(alpha: 0.92),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SkinlyCard(
            padding: const EdgeInsets.all(18),
            borderRadius: 16,
            child: Text(
              article.content?.isNotEmpty == true
                  ? article.content!
                  : article.summary,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
                height: 1.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackHeaderRow extends StatelessWidget {
  final VoidCallback onBack;
  const _BackHeaderRow({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onBack,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.primaryDark,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Kenali Jenis Kulit',
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.primaryDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSkinCard extends StatelessWidget {
  final SkinTypeKnowledgeConfig config;
  final Color heroColor;
  final String description;

  const _HeroSkinCard({
    required this.config,
    required this.heroColor,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: heroColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: heroColor.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    config.badgeText,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: config.badgeTextColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  config.title,
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: AppColors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white.withValues(alpha: 0.94),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              config.imageAsset,
              width: 108,
              height: 148,
              fit: BoxFit.cover,
              semanticLabel: config.title,
              errorBuilder: (_, _, _) => Container(
                width: 108,
                height: 148,
                color: AppColors.white.withValues(alpha: 0.25),
                child: const Icon(
                  Icons.face_retouching_natural_rounded,
                  color: AppColors.white,
                  size: 40,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  const _SectionHeading(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.headlineSmall.copyWith(
        color: AppColors.textDark,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _CharacteristicsGrid extends StatelessWidget {
  final List<String> items;
  const _CharacteristicsGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < items.length ? 12 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _CharacteristicItem(text: left)),
              const SizedBox(width: 12),
              Expanded(
                child: right != null
                    ? _CharacteristicItem(text: right)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _CharacteristicItem extends StatelessWidget {
  final String text;
  const _CharacteristicItem({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          margin: const EdgeInsets.only(top: 1),
          decoration: const BoxDecoration(
            color: Color(0xFF5B8EE2),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            color: AppColors.white,
            size: 14,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textDark,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _CausesWrap extends StatelessWidget {
  final List<String> items;
  const _CausesWrap({required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < items.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: kCauseChipColors[i % kCauseChipColors.length],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              items[i],
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _TipsTwoColumns extends StatelessWidget {
  final List<String> doItems;
  final List<String> avoidItems;

  const _TipsTwoColumns({
    required this.doItems,
    required this.avoidItems,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _TipBox(
              title: 'Lakukan',
              color: kDoCardColor,
              items: doItems,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _TipBox(
              title: 'Hindari',
              color: kAvoidCardColor,
              items: avoidItems,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipBox extends StatelessWidget {
  final String title;
  final Color color;
  final List<String> items;

  const _TipBox({
    required this.title,
    required this.color,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < items.length - 1 ? 5 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      items[i],
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.white,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RoutineTwoColumns extends StatelessWidget {
  final List<String> morningSteps;
  final List<String> nightSteps;

  const _RoutineTwoColumns({
    required this.morningSteps,
    required this.nightSteps,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _RoutineBox(
              title: 'Pagi',
              color: kMorningCardColor,
              numberColor: const Color(0xFFD69A44),
              steps: morningSteps,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _RoutineBox(
              title: 'Malam',
              color: kNightCardColor,
              numberColor: kNightCardColor,
              steps: nightSteps,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineBox extends StatelessWidget {
  final String title;
  final Color color;
  final Color numberColor;
  final List<String> steps;

  const _RoutineBox({
    required this.title,
    required this.color,
    required this.numberColor,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < steps.length - 1 ? 6 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 15,
                    height: 15,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: AppTextStyles.caption.copyWith(
                        color: numberColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.white,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
