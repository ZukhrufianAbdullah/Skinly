import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class SkinlyTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String label;
  final String? hintText;
  final Widget? prefixIcon;
  final bool isPassword;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final bool enabled;

  const SkinlyTextField({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.prefixIcon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.enabled = true,
  });

  @override
  State<SkinlyTextField> createState() => _SkinlyTextFieldState();
}

class _SkinlyTextFieldState extends State<SkinlyTextField> {
  // Warna isian field (sama dengan fillColor di AppTheme)
  static const Color _fieldFill = Color(0xFFF1F8F7);

  late bool _obscureText;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Label (Poppins SemiBold)
        Text(
          widget.label,
          style: AppTextStyles.label.copyWith(
            color: hasError
                ? AppColors.error
                : (_isFocused ? AppColors.primaryDark : AppColors.textPrimary),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Focus(
          onFocusChange: (focused) {
            setState(() {
              _isFocused = focused;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            // Potong isi mengikuti sudut bulat supaya tidak ada sudut persegi
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _fieldFill,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: hasError
                    ? AppColors.error
                    : (_isFocused ? AppColors.primaryDark : AppColors.neutral200),
                width: _isFocused ? 1.8 : 1.2,
              ),
              boxShadow: _isFocused
                  ? [
                BoxShadow(
                  color: (hasError ? AppColors.error : AppColors.primary)
                      .withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
                  : [],
            ),
            child: TextField(
              controller: widget.controller,
              obscureText: _obscureText,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              autofocus: widget.autofocus,
              enabled: widget.enabled,
              // Teks isi (Poppins Regular)
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              cursorColor: AppColors.primaryDark,
              decoration: InputDecoration(
                // Matikan fill & border bawaan tema (penyebab sudut ter-crop)
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                hintText: widget.hintText,
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.neutral400,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                prefixIcon: widget.prefixIcon != null
                    ? IconTheme(
                  data: IconThemeData(
                    color: _isFocused
                        ? AppColors.primaryDark
                        : AppColors.neutral400,
                    size: 20,
                  ),
                  child: widget.prefixIcon!,
                )
                    : null,
                suffixIcon: widget.isPassword
                    ? IconButton(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      _obscureText
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      key: ValueKey<bool>(_obscureText),
                      color: _isFocused
                          ? AppColors.primaryDark
                          : AppColors.neutral400,
                      size: 20,
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureText = !_obscureText;
                    });
                  },
                )
                    : null,
              ),
            ),
          ),
        ),
        // Pesan error (Poppins Regular 12)
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          child: hasError
              ? Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 14,
                  color: AppColors.error,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.errorText!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}