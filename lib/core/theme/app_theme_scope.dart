import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Forces a subtree to rebuild when the active theme brightness changes.
///
/// Most screens read semantic colors through the context-free [AppColors]
/// facade (snackbars, painters and cached text styles have no `BuildContext`).
/// A keyed subtree is the smallest reliable way to make those consumers
/// re-evaluate their colors without replacing the enclosing `Navigator`.
///
/// One scope is installed in the router's central `ShellRoute` for all pages
/// and another in every dialog/bottom-sheet helper, so overlay routes behave
/// the same way.
class AppThemeScope extends StatelessWidget {
  const AppThemeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    // Keep the facade in step even when a bare test app has no root builder.
    AppColors.sync(palette);
    return KeyedSubtree(
      key: ValueKey('theme-brightness-${palette.brightness.name}'),
      child: child,
    );
  }
}

/// `showDialog` that keeps its content in the active palette scope.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    builder: (dialogContext) => AppThemeScope(child: builder(dialogContext)),
  );
}

/// `showModalBottomSheet` that keeps its content in the active palette scope.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = true,
  Color? backgroundColor,
  Color? barrierColor,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = false,
  RouteSettings? routeSettings,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    backgroundColor: backgroundColor,
    barrierColor: barrierColor,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    routeSettings: routeSettings,
    builder: (sheetContext) => AppThemeScope(child: builder(sheetContext)),
  );
}
