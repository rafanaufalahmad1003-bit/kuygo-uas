import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Variants for [CustomButton].
enum ButtonVariant { primary, outline, text }

/// ──────────────────────────────────────────────
/// KuyGo Reusable Button Widget
/// ──────────────────────────────────────────────
/// Supports primary (filled), outline, and text variants with optional
/// loading state, icon, and full-width sizing.
class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.isLoading = false,
    this.isFullWidth = true,
    this.icon,
    this.iconPosition = IconPosition.left,
    this.height = 52,
    this.borderRadius = 12,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.fontSize,
    this.padding,
    this.elevation,
  });

  /// Button label text.
  final String text;

  /// Tap callback — set to `null` to disable the button.
  final VoidCallback? onPressed;

  /// Visual style variant.
  final ButtonVariant variant;

  /// When `true`, shows a spinner and disables interaction.
  final bool isLoading;

  /// If `true`, stretches to fill available width.
  final bool isFullWidth;

  /// Optional leading or trailing icon.
  final IconData? icon;

  /// Where to place [icon] relative to the label.
  final IconPosition iconPosition;

  /// Fixed height of the button.
  final double height;

  /// Corner radius.
  final double borderRadius;

  /// Override the default background color.
  final Color? backgroundColor;

  /// Override the default foreground (text/icon) color.
  final Color? foregroundColor;

  /// Override the outline border color (outline variant).
  final Color? borderColor;

  /// Override the default font size.
  final double? fontSize;

  /// Custom padding inside the button.
  final EdgeInsetsGeometry? padding;

  /// Shadow elevation.
  final double? elevation;

  // ── Helpers ──

  bool get _disabled => isLoading || onPressed == null;

  Color get _backgroundColor {
    if (backgroundColor != null) return backgroundColor!;
    switch (variant) {
      case ButtonVariant.primary:
        return AppColors.primaryDark;
      case ButtonVariant.outline:
      case ButtonVariant.text:
        return Colors.transparent;
    }
  }

  Color get _foregroundColor {
    if (foregroundColor != null) return foregroundColor!;
    switch (variant) {
      case ButtonVariant.primary:
        return AppColors.white;
      case ButtonVariant.outline:
        return AppColors.primaryDark;
      case ButtonVariant.text:
        return AppColors.accentBlue;
    }
  }

  Color get _borderColor {
    if (borderColor != null) return borderColor!;
    return variant == ButtonVariant.outline
        ? AppColors.primaryDark
        : Colors.transparent;
  }

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
    );

    final side = variant == ButtonVariant.outline
        ? BorderSide(color: _disabled ? AppColors.grey300 : _borderColor, width: 1.5)
        : BorderSide.none;

    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return variant == ButtonVariant.primary
              ? AppColors.grey300
              : Colors.transparent;
        }
        return _backgroundColor;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.grey400;
        }
        return _foregroundColor;
      }),
      overlayColor: WidgetStateProperty.all(
        _foregroundColor.withValues(alpha: 0.08),
      ),
      elevation: WidgetStateProperty.all(elevation ?? 0),
      padding: WidgetStateProperty.all(
        padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
      minimumSize: WidgetStateProperty.all(
        Size(isFullWidth ? double.infinity : 0, height),
      ),
      shape: WidgetStateProperty.all(shape),
      side: WidgetStateProperty.all(side),
    );

    final child = _buildChild();

    // Use the appropriate Material button widget per variant.
    switch (variant) {
      case ButtonVariant.primary:
        return ElevatedButton(
          onPressed: _disabled ? null : onPressed,
          style: style,
          child: child,
        );
      case ButtonVariant.outline:
        return OutlinedButton(
          onPressed: _disabled ? null : onPressed,
          style: style,
          child: child,
        );
      case ButtonVariant.text:
        return TextButton(
          onPressed: _disabled ? null : onPressed,
          style: style,
          child: child,
        );
    }
  }

  Widget _buildChild() {
    if (isLoading) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(
            variant == ButtonVariant.primary
                ? AppColors.white
                : AppColors.primaryDark,
          ),
        ),
      );
    }

    final label = Text(
      text,
      style: TextStyle(
        fontSize: fontSize ?? 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
    );

    if (icon == null) return label;

    final iconWidget = Icon(icon, size: 20);
    const gap = SizedBox(width: 8);

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: iconPosition == IconPosition.left
          ? [iconWidget, gap, label]
          : [label, gap, iconWidget],
    );
  }
}

/// Position of the optional icon relative to the button label.
enum IconPosition { left, right }