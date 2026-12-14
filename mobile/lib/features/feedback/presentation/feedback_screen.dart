import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/skinly_mascot.dart';
import '../data/feedback_repository.dart';

/// Warna utama mengikuti tema aplikasi (AppColors).
/// Hanya aksen biru, pink, dan peach dari desain Figma yang dibuat lokal.
class _Palette {
  static const background = AppColors.primaryBackground;
  static const teal = AppColors.primary;
  static const tealDark = AppColors.primaryDark;
  static const ink = AppColors.textPrimary;
  static const inkSoft = AppColors.textSecondary;

  static const blue = Color(0xFF4F86E0);
  static const pink = Color(0xFFF2689B);
  static const star = Color(0xFFFFB300);
}

/// Gaya teks turunan dari AppTextStyles supaya font mengikuti tema aplikasi.
TextStyle _text(double size, FontWeight weight, Color color, {double? height}) =>
    AppTextStyles.bodyMedium.copyWith(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _repo = FeedbackRepository();
  final _commentController = TextEditingController();
  int _selectedRating = 5;
  bool _isSubmitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      await _repo.submitFeedback(
        rating: _selectedRating,
        comment: _commentController.text.trim().isNotEmpty
            ? _commentController.text.trim()
            : null,
      );

      if (mounted) {
        setState(() => _submitted = true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            content: Text('Gagal mengirim ulasan: $e',
                style: _text(13, FontWeight.w500, Colors.white)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _submitted
                    ? _buildSuccessView()
                    : _buildFormView(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tombol kembali bulat + judul teal, seperti halaman "Detail Konten".
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          InkWell(
            onTap: () => context.pop(),
            customBorder: const CircleBorder(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: _Palette.teal, width: 1.5),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: _Palette.tealDark, size: 17),
            ),
          ),
          Expanded(
            child: Text(
              'Beri Masukan',
              textAlign: TextAlign.center,
              style: _text(16, FontWeight.w700, _Palette.tealDark),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildFormView() {
    return SingleChildScrollView(
      key: const ValueKey('form'),
      physics: const BouncingScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner biru + maskot
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _Palette.blue,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                const SkinlyMascot(
                  width: 72,
                  height: 72,
                  variant: SkinlyMascotVariant.happy,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Suaramu Berarti! 💬',
                          style: _text(17, FontWeight.w700, Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                        'Bantu kami mengembangkan Skinly agar semakin akurat dan nyaman digunakan.',
                        style: _text(11, FontWeight.w400, Colors.white70,
                            height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Rating
          _sectionTitle('Penilaian'),
          _whiteCard(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
            child: Column(
              children: [
                Text(
                  'Seberapa puas kamu dengan akurasi Skinly?',
                  textAlign: TextAlign.center,
                  style: _text(14, FontWeight.w600, _Palette.ink),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final rating = index + 1;
                    final isSelected = rating <= _selectedRating;

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selectedRating = rating),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: AnimatedScale(
                          scale: isSelected ? 1.12 : 1.0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            isSelected
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 40,
                            color: isSelected
                                ? _Palette.star
                                : AppColors.neutral300,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: _Palette.pink.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _getRatingDescription(_selectedRating),
                    style: _text(12, FontWeight.w600, _Palette.pink),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Kritik & saran
          _sectionTitle('Kritik & Saran (Opsional)'),
          _whiteCard(
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: _commentController,
              maxLines: 4,
              maxLength: 500,
              style: _text(13, FontWeight.w400, _Palette.ink),
              decoration: InputDecoration(
                hintText:
                'Ceritakan pengalamanmu, saran fitur baru, atau kendala yang dihadapi...',
                hintStyle:
                _text(12, FontWeight.w400, AppColors.neutral400, height: 1.4),
                counterStyle: _text(10, FontWeight.w400, _Palette.inkSoft),
                filled: true,
                fillColor: _Palette.background,
                contentPadding: const EdgeInsets.all(14),
                border: _fieldBorder(_Palette.teal.withOpacity(0.35)),
                enabledBorder: _fieldBorder(_Palette.teal.withOpacity(0.35)),
                focusedBorder: _fieldBorder(_Palette.tealDark, width: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 26),

          // Tombol kirim
          GestureDetector(
            onTap: _isSubmitting ? null : _submit,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: _isSubmitting ? 0.7 : 1,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  color: _Palette.pink,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: _Palette.pink.withOpacity(0.3),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: _isSubmitting
                    ? const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  ),
                )
                    : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.send_rounded,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text('Kirim Masukan',
                        style: _text(14, FontWeight.w600, Colors.white)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      key: const ValueKey('success'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SkinlyMascot(
              width: 130,
              height: 130,
              animated: true,
              variant: SkinlyMascotVariant.happy,
            ),
            const SizedBox(height: 22),
            Text(
              'Terima Kasih Banyak! 🎉',
              textAlign: TextAlign.center,
              style: _text(22, FontWeight.w700, _Palette.ink),
            ),
            const SizedBox(height: 8),
            Text(
              'Masukanmu sangat berharga bagi kami untuk terus menyempurnakan aplikasi Skinly.',
              textAlign: TextAlign.center,
              style: _text(13, FontWeight.w400, _Palette.inkSoft, height: 1.5),
            ),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: _Palette.pink,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Text('Kembali',
                    textAlign: TextAlign.center,
                    style: _text(14, FontWeight.w600, Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 10),
    child: Text(text, style: _text(15, FontWeight.w700, _Palette.ink)),
  );

  Widget _whiteCard({required EdgeInsets padding, required Widget child}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _Palette.blue.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  OutlineInputBorder _fieldBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  String _getRatingDescription(int rating) {
    switch (rating) {
      case 1:
        return 'Sangat Kurang 😔';
      case 2:
        return 'Kurang Memuaskan 🙁';
      case 3:
        return 'Cukup Baik 😐';
      case 4:
        return 'Sangat Bagus! 😊';
      case 5:
        return 'Luar Biasa Membantu! 😍';
      default:
        return '';
    }
  }
}