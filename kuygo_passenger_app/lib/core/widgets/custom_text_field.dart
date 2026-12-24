import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// ──────────────────────────────────────────────
/// KuyGo Reusable Text Field Widget
/// ──────────────────────────────────────────────
/// A styled [TextFormField] with label, hint, prefix/suffix icons,
/// password toggle, validation, and the KuyGo rounded-border look.
class CustomTextField extends StatefulWidget {
  const CustomTextField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixTap,
    this.isPassword = false,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.inputFormatters,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.focusNode,
    this.fillColor,
    this.borderRadius = 12,
    this.contentPadding,
    this.textCapitalization = TextCapitalization.none,
    this.initialValue,
    this.onTap,
  });

  /// Text editing controller.
  final TextEditingController? controller;

  /// Floating label above the field.
  final String? label;

  /// Placeholder text shown when the field is empty.
  final String? hintText;

  /// Icon shown at the leading edge of the field.
  final IconData? prefixIcon;

  /// Icon shown at the trailing edge (ignored when [isPassword] is true,
  /// which shows a visibility toggle instead).
  final IconData? suffixIcon;

  /// Callback when the suffix icon is tapped.
  final VoidCallback? onSuffixTap;

  /// When `true`, the field obscures text and shows a visibility toggle.
  final bool isPassword;

  /// Form validation callback.
  final String? Function(String?)? validator;

  /// Called on every text change.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits (e.g. presses done/enter).
  final ValueChanged<String>? onFieldSubmitted;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final FocusNode? focusNode;
  final Color? fillColor;
  final double borderRadius;
  final EdgeInsetsGeometry? contentPadding;
  final TextCapitalization textCapitalization;
  final String? initialValue;
  final VoidCallback? onTap;

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  void _toggleObscure() {
    setState(() => _obscureText = !_obscureText);
  }

  // ── Decoration helpers ──

  InputBorder _border(Color color, {double width = 1.0}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Widget? _buildSuffix() {
    if (widget.isPassword) {
      return GestureDetector(
        onTap: _toggleObscure,
        child: Icon(
          _obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          color: AppColors.grey400,
          size: 22,
        ),
      );
    }
    if (widget.suffixIcon != null) {
      return GestureDetector(
        onTap: widget.onSuffixTap,
        child: Icon(widget.suffixIcon, color: AppColors.grey400, size: 22),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Optional external label for extra clarity
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: AppTextStyles.label,
          ),
          const SizedBox(height: 8),
        ],
        TextFormField(
          controller: widget.controller,
          initialValue: widget.initialValue,
          obscureText: _obscureText,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onFieldSubmitted,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          maxLines: widget.isPassword ? 1 : widget.maxLines,
          minLines: widget.minLines,
          maxLength: widget.maxLength,
          inputFormatters: widget.inputFormatters,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          autofocus: widget.autofocus,
          focusNode: widget.focusNode,
          textCapitalization: widget.textCapitalization,
          onTap: widget.onTap,
          style: AppTextStyles.body.copyWith(
            color: widget.enabled ? AppColors.textPrimary : AppColors.grey400,
          ),
          cursorColor: AppColors.primaryDark,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: AppTextStyles.body.copyWith(color: AppColors.textHint),
            filled: true,
            fillColor: widget.enabled
                ? (widget.fillColor ?? AppColors.grey50)
                : AppColors.grey100,
            contentPadding: widget.contentPadding ??
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            prefixIcon: widget.prefixIcon != null
                ? Icon(widget.prefixIcon, color: AppColors.grey400, size: 22)
                : null,
            suffixIcon: _buildSuffix(),
            border: _border(AppColors.grey200),
            enabledBorder: _border(AppColors.grey200),
            focusedBorder: _border(AppColors.primaryDark, width: 1.5),
            errorBorder: _border(AppColors.error),
            focusedErrorBorder: _border(AppColors.error, width: 1.5),
            disabledBorder: _border(AppColors.grey100),
            errorStyle: AppTextStyles.caption.copyWith(color: AppColors.error),
            counterText: '', // hide the built-in character counter
          ),
        ),
      ],
    );
  }
}
