import 'package:flutter/material.dart';

import '../../core/l10n/context_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/theme/app_theme_scope.dart';

/// Emphasis of an action in [AppSheetActions].
enum AppSheetActionStyle { filled, tonal, outlined, text }

/// One action in the docked action bar of [AppBottomSheet].
///
/// Labels are deliberately rendered through [AppSheetActions], which gives
/// every sheet the same overflow-safe layout instead of letting long Arabic
/// strings collapse into one letter per line.
class AppSheetAction {
  const AppSheetAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = AppSheetActionStyle.outlined,
    this.flex = 1,
    this.loading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final AppSheetActionStyle style;
  final int flex;
  final bool loading;
}

/// Opens a modal bottom sheet with the app's standard M3 container, scrim and
/// theme scope.
///
/// The container itself is drawn by [AppBottomSheet], so the route background
/// stays transparent and there is exactly one drag handle (only when the sheet
/// is actually draggable).
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
  RouteSettings? routeSettings,
}) {
  return showAppBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.32),
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: false,
    routeSettings: routeSettings,
    builder: builder,
  );
}

/// Reusable Material 3 modal bottom-sheet scaffold.
///
/// Provides the parts that were previously reimplemented in every sheet:
/// 28dp top corners, semantic surface/shadow tokens, 640dp max width, a
/// content area that scrolls while actions stay docked, and overflow-safe
/// action buttons. Sheets only supply their own title, body and actions.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.title,
    required this.body,
    this.titleIcon,
    this.subtitle,
    this.badgeText,
    this.badgeCount = 0,
    this.headerActions = const <Widget>[],
    this.showCloseButton = true,
    this.onClose,
    this.centerHeader = false,
    this.showHandle = true,
    this.maxWidth = 640,
    this.maxHeightFactor = 0.88,
    this.expandBody = false,
    this.actions = const <AppSheetAction>[],
    this.contentPadding = const EdgeInsets.fromLTRB(20, 12, 20, 16),
  });

  final String title;
  final Widget body;
  final IconData? titleIcon;
  final String? subtitle;
  final String? badgeText;
  final int badgeCount;
  final List<Widget> headerActions;
  final bool showCloseButton;
  final VoidCallback? onClose;
  final bool centerHeader;
  final bool showHandle;
  final double maxWidth;
  final double maxHeightFactor;
  final bool expandBody;
  final List<AppSheetAction> actions;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final availableHeight =
        media.size.height - media.viewInsets.bottom - media.padding.top;
    final maxHeight = availableHeight * maxHeightFactor;

    return SafeArea(
      top: false,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          widthFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              maxHeight: maxHeight,
            ),
            child: Container(
              width: double.maxFinite,
              padding: contentPadding,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 24,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: expandBody ? MainAxisSize.max : MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showHandle)
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.divider,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  _SheetHeader(
                    title: title,
                    subtitle: subtitle,
                    icon: titleIcon,
                    badgeText: badgeText,
                    badgeCount: badgeCount,
                    headerActions: headerActions,
                    showCloseButton: showCloseButton,
                    onClose: onClose,
                    centered: centerHeader,
                  ),
                  const SizedBox(height: 14),
                  if (expandBody)
                    Expanded(child: body)
                  else
                    Flexible(child: SingleChildScrollView(child: body)),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    AppSheetActions(actions: actions),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeText,
    required this.badgeCount,
    required this.headerActions,
    required this.showCloseButton,
    required this.onClose,
    required this.centered,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final String? badgeText;
  final int badgeCount;
  final List<Widget> headerActions;
  final bool showCloseButton;
  final VoidCallback? onClose;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleText = Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: centered ? TextAlign.center : null,
      style: AppFonts.cairo(
        fontSize: centered ? 19 : 17,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
    final subtitleText = subtitle == null
        ? null
        : Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: centered ? TextAlign.center : null,
            style: AppFonts.cairo(fontSize: 13, color: AppColors.textSecondary),
          );
    final badge = _badgeText == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _badgeText!,
              style: AppFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textLight,
              ),
            ),
          );

    if (centered) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (icon != null) Icon(icon, size: 32, color: AppColors.primaryInk),
          if (icon != null) const SizedBox(height: 12),
          titleText,
          if (subtitleText != null) const SizedBox(height: 6),
          if (subtitleText != null) subtitleText,
        ],
      );
    }

    return Row(
      children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.primaryMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primaryInk, size: 20),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              titleText,
              if (subtitleText != null) const SizedBox(height: 3),
              if (subtitleText != null) subtitleText,
            ],
          ),
        ),
        if (badge != null) ...[const SizedBox(width: 8), badge],
        for (final action in headerActions) ...[
          const SizedBox(width: 4),
          action,
        ],
        if (showCloseButton) ...[
          const SizedBox(width: 4),
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              tooltip: l10n.close,
              icon: const Icon(Icons.close_rounded, size: 20),
              color: AppColors.textSecondary,
              onPressed: onClose ?? () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ],
    );
  }

  String? get _badgeText {
    if (badgeText != null) return badgeText;
    return badgeCount > 0 ? '$badgeCount' : null;
  }
}

/// Docked, overflow-safe action bar shared by every sheet.
class AppSheetActions extends StatelessWidget {
  const AppSheetActions({super.key, required this.actions});

  final List<AppSheetAction> actions;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < actions.length; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            flex: actions[index].flex,
            child: _SheetButton(action: actions[index]),
          ),
        ],
      ],
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.action});

  final AppSheetAction action;

  @override
  Widget build(BuildContext context) {
    final foreground = action.style == AppSheetActionStyle.filled
        ? AppColors.textLight
        : action.style == AppSheetActionStyle.outlined
        ? AppColors.primaryInk
        : AppColors.primaryInk;
    final labelStyle = AppFonts.cairo(
      fontSize: 13.5,
      fontWeight: FontWeight.bold,
      color: foreground,
    );

    final Widget content = action.loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (action.icon != null) ...[
                Icon(action.icon, size: 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  action.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle,
                ),
              ),
            ],
          );

    final ButtonStyle style = ButtonStyle(
      minimumSize: WidgetStateProperty.all<Size>(const Size(48, 48)),
      padding: WidgetStateProperty.all<EdgeInsetsGeometry>(
        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      textStyle: WidgetStateProperty.all<TextStyle>(labelStyle),
      backgroundColor: WidgetStateProperty.all<Color>(switch (action.style) {
        AppSheetActionStyle.filled => AppColors.primary,
        AppSheetActionStyle.tonal => AppColors.primaryMuted,
        AppSheetActionStyle.outlined ||
        AppSheetActionStyle.text => Colors.transparent,
      }),
      foregroundColor: WidgetStateProperty.all<Color>(foreground),
      side: WidgetStateProperty.all<BorderSide>(
        action.style == AppSheetActionStyle.outlined
            ? BorderSide(color: AppColors.border)
            : BorderSide.none,
      ),
      shape: WidgetStateProperty.all<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

    final onPressed = action.loading ? null : action.onPressed;

    return switch (action.style) {
      AppSheetActionStyle.filled => FilledButton(
        onPressed: onPressed,
        style: style,
        child: content,
      ),
      AppSheetActionStyle.tonal => FilledButton.tonal(
        onPressed: onPressed,
        style: style,
        child: content,
      ),
      AppSheetActionStyle.outlined => OutlinedButton(
        onPressed: onPressed,
        style: style,
        child: content,
      ),
      AppSheetActionStyle.text => TextButton(
        onPressed: onPressed,
        style: style,
        child: content,
      ),
    };
  }
}
