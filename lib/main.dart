import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre/maplibre.dart' as ml;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_router.dart';
import 'core/constants/app_identity.dart';
import 'core/constants/map_sources.dart';
import 'core/l10n/app_locale.dart';
import 'core/theme/app_colors.dart';
import 'core/utils/property_links.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/auth_provider.dart' hide AuthState;
import 'providers/demo_mode_provider.dart';
import 'providers/settings_provider.dart';
import 'services/local_cache_service.dart';
import 'services/map_offline_service.dart';
import 'services/supabase_service.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

Future<void> _bootstrapApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) usePathUrlStrategy();

  // All typography uses the bundled variable Cairo font via AppFonts. Fail fast
  // instead of silently downloading a font if a future screen forgets to use it.
  GoogleFonts.config.allowRuntimeFetching = false;

  // Initialize Supabase backend service with graceful fallback
  await SupabaseService.initialize();

  // Local read-only cache for viewed properties/favorites (Hive CE).
  try {
    await LocalCacheService.init();
  } catch (e) {
    debugPrint('Local cache init failed: $e');
  }

  // Identify this app in OpenFreeMap access logs. MapLibre native owns the
  // User-Agent header, so a custom header is the available app identifier.
  // Browsers cannot send arbitrary headers without a CORS preflight, so this
  // applies only to native builds (web keeps the default fetch behaviour).
  if (!kIsWeb) {
    ml.MapLibreNetwork.requestHeaders = [
      ml.RequestHeaders(
        AppMapSources.appRequestHeaders,
        url: 'https://tiles.openfreemap.org/**',
      ),
    ];
  }

  // Keep MapLibre's ambient tile/style cache bounded on low-storage devices.
  // Creating the native OfflineManager before the first frame adds several
  // seconds to cold start on low-end devices; defer it until the UI is
  // interactive so an early tap cannot be reported as an ANR.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(MapOfflineService.configureAmbientCache());
  });

  runApp(const ProviderScope(child: YemenRealEstateApp()));
}

Future<void> main() async {
  const sentryDsn = String.fromEnvironment('SENTRY_DSN');
  if (sentryDsn.isEmpty) {
    await _bootstrapApp();
    return;
  }

  await SentryFlutter.init(
    (options) {
      options.dsn = sentryDsn;
      options.sendDefaultPii = false;
      options.tracesSampleRate = 0.2;
      options.beforeSend = (event, hint) {
        // sendDefaultPii is disabled; keep hook for future scrubbing.
        return event;
      };
    },
    appRunner: _bootstrapApp,
  );
}

class YemenRealEstateApp extends ConsumerStatefulWidget {
  const YemenRealEstateApp({super.key});

  @override
  ConsumerState<YemenRealEstateApp> createState() => _YemenRealEstateAppState();
}

class _YemenRealEstateAppState extends ConsumerState<YemenRealEstateApp>
    with WidgetsBindingObserver {
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Listen for Supabase Deep Link & Email verification callbacks
    final client = SupabaseService.client;
    if (client != null) {
      _authSubscription = client.auth.onAuthStateChange.listen((data) {
        final event = data.event;
        if (event == AuthChangeEvent.signedIn ||
            event == AuthChangeEvent.userUpdated ||
            event == AuthChangeEvent.tokenRefreshed) {
          ref.read(authProvider.notifier).loadCurrentUser();
        } else if (event == AuthChangeEvent.signedOut) {
          ref.read(authProvider.notifier).loadCurrentUser();
        }
      });
    }
    // Supabase consumes the same link stream to establish the session. We only
    // need to open the callback screen so the user sees success/error feedback.
    // Property deep links use the same stream. Subscribing here (instead of
    // reading getInitialLink once) also covers cold start: Android delivers the
    // launch intent when the plugin attaches, which can be after initState.
    if (!kIsWeb) {
      _linkSubscription = AppLinks().uriLinkStream.listen(_openIncomingLink);
    }
  }

  void _openIncomingLink(Uri uri) {
    if (!mounted) return;
    final propertyId = propertyIdFromLink(uri);
    if (propertyId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final currentLocation = appRouter
            .routerDelegate
            .currentConfiguration
            .uri
            .toString();
        if (currentLocation.startsWith('/auth-callback') ||
            currentLocation.startsWith('/login-callback')) {
          return;
        }
        final target = propertyPath(propertyId);
        if (currentLocation == target) return;
        appRouter.push(target);
      });
      return;
    }
    _openAuthCallback(uri);
  }

  void _openAuthCallback(Uri uri) {
    if (!mounted) return;
    final fragmentParams = Uri.splitQueryString(uri.fragment);
    bool has(String key) =>
        uri.queryParameters.containsKey(key) || fragmentParams.containsKey(key);
    final isAuthCallback =
        has('access_token') ||
        has('code') ||
        has('error') ||
        has('error_code') ||
        has('error_description') ||
        uri.queryParameters['type'] == 'recovery' ||
        fragmentParams['type'] == 'recovery';
    if (!isAuthCallback) return;

    final location = Uri(
      path: '/login-callback',
      queryParameters: uri.queryParameters.isEmpty ? null : uri.queryParameters,
      fragment: uri.fragment.isEmpty ? null : uri.fragment,
    ).toString();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) appRouter.go(location);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSubscription?.cancel();
    _linkSubscription?.cancel();
    super.dispose();
  }

  /// معالجة الضغط على زر الرجوع (Back) من نخبة التطبيق.
  ///
  /// المسار: نظام التشغيل → الـ engine → WidgetsBinding.handlePopRoute →
  /// هذه المستخدمة هنا أولاً (قبل المسارات الأخرى المتاحة للـ dispatcher) →
  /// إذا عُدِمنا الـ handling هنا، تستمر التسلسلات الأخرى (WidgetsApp /
  /// GoRouter BackButtonDispatcher / Navigator) وقد تصل إلى
  /// SystemNavigator.pop() وتُخرج التطبيق بدل معالجة مسارياً.
  ///
  /// تُستدعى هذه الطريقة عند كل ظهور لـ back؛ نعالج عبر السياسة المشتركة
  /// `appBackPress` (إغلاق overlay/عودة تاريخ/سياسة خروج الجذرة) ونثبت
  /// المعالجة هنا (نرجع `true`) حتى لا يُترك الظهور للـ default.
  @override
  Future<bool> didPopRoute() async {
    final nav = rootNavigatorKey.currentState;
    String currentLocation = '/';
    try {
      currentLocation = appRouter.routerDelegate.currentConfiguration.uri
          .toString();
    } catch (_) {}
    final result = await appBackPress(
      currentLocation: currentLocation,
      nav: nav,
      navigationHistory: appBackNavigationHistory,
      context: context,
      lastBackPressTime: appLastBackPressTime,
    );
    final handled = result.handled;
    final newLastBackPressTime = result.lastBackPressTime;
    appLastBackPressTime = newLastBackPressTime;
    return handled;
  }

  @override
  Widget build(BuildContext context) {
    // Applies the persisted demo toggle to the repositories and keeps its
    // cached results in sync for the whole app.
    ref.watch(demoModeSyncProvider);
    final settings = ref.watch(settingsProvider);
    // Mirror locale for data-layer helpers that have no BuildContext.
    AppLocale.current = settings.locale;

    return MaterialApp.router(
      title: AppIdentity.nameFor(settings.locale),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.themeMode,

      // Routing
      routeInformationProvider: appRouter.routeInformationProvider,
      routeInformationParser: appRouter.routeInformationParser,
      routerDelegate: appRouter.routerDelegate,
      builder: (context, child) {
        // One palette source for every route, dialog, sheet and snackbar. The
        // palette is immutable and attached to ThemeData, so theme-aware
        // widgets rebuild through the normal InheritedWidget mechanism; the
        // context-free facade is refreshed here for helpers that have no
        // BuildContext. The central ShellRoute scope handles widgets that only
        // read AppColors.
        AppColors.sync(AppPalette.of(context));
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(settings.textScaleFactor)),
          child: GlobalAppBackHandler(
            child: GestureDetector(
              // Tap anywhere outside the focused field (and on non-interactive
              // surfaces) dismisses the keyboard — standard mobile behaviour.
              // Only receive taps that no interactive child (e.g. a TextField)
              // consumed. `translucent` also fired for taps *on* fields, so
              // focusing the bottom register fields instantly unfocused them and
              // hid the keyboard.
              behavior: HitTestBehavior.deferToChild,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: FocusTraversalGroup(
                // Explicit reading-order traversal gives web/desktop keyboard
                // users a deterministic tab order through every route.
                policy: ReadingOrderTraversalPolicy(),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },

      // Localization — Arabic-first (Yemen), switchable at runtime from Settings.
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
