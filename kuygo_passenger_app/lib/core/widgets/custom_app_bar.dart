import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// ──────────────────────────────────────────────
/// KuyGo Reusable AppBar Widget
/// ──────────────────────────────────────────────
/// A dark-navy [AppBar] with white icons/text, optional back button,
/// title, and trailing action buttons.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.showBackButton = true,
    this.onBackPressed,
    this.actions,
    this.leading,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
    this.centerTitle = true,
    this.bottom,
    this.systemOverlayStyle,
    this.toolbarHeight,
  });

  /// Plain-text title – ignored when [titleWidget] is provided.
  final String? title;

  /// Custom title widget (takes precedence over [title]).
  final Widget? titleWidget;

  /// Whether to show the default back-arrow leading icon.
  /// Set to `false` on root screens like Home.
  final bool showBackButton;

  /// Override for the back button tap. Falls back to `Navigator.pop`.
  final VoidCallback? onBackPressed;

  /// Trailing action widgets.
  final List<Widget>? actions;

  /// Custom leading widget (overrides back button when provided).
  final Widget? leading;

  /// Background color override (defaults to dark navy).
  final Color? backgroundColor;

  /// Foreground (icon/text) color override.
  final Color? foregroundColor;

  /// AppBar elevation.
  final double elevation;

  /// Whether to center the title.
  final bool centerTitle;

  /// Optional bottom widget (e.g. [TabBar]).
  final PreferredSizeWidget? bottom;

  /// Status-bar icon brightness override.
  final SystemUiOverlayStyle? systemOverlayStyle;

  /// Custom toolbar height.
  final double? toolbarHeight;

  @override
  Size get preferredSize => Size.fromHeight(
        (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? AppColors.primaryDark;
    final fgColor = foregroundColor ?? AppColors.white;

    return AppBar(
      backgroundColor: bgColor,
      foregroundColor: fgColor,
      elevation: elevation,
      scrolledUnderElevation: 0,
      centerTitle: centerTitle,
      toolbarHeight: toolbarHeight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      systemOverlayStyle: systemOverlayStyle ??
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                bgColor.computeLuminance() > 0.5 ? Brightness.dark : Brightness.light,
            statusBarBrightness:
                bgColor.computeLuminance() > 0.5 ? Brightness.light : Brightness.dark,
          ),
      leading: leading ??
          (showBackButton
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: onBackPressed ?? () => Navigator.of(context).pop(),
                  tooltip: 'Kembali',
                )
              : null),
      automaticallyImplyLeading: false,
      title: titleWidget ??
          (title != null
              ? Text(
                  title!,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                    letterSpacing: 0.2,
                  ),
                )
              : null),
      actions: actions != null
          ? [
              ...actions!,
              const SizedBox(width: 4), // trailing padding
            ]
          : null,
      bottom: bottom,
    );
  }
}
