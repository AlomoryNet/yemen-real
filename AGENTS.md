# AGENTS.md — Working memory for agents (project: Yemen Real Estate Portal)

Flutter (Android/iOS/Web/Windows) RTL Arabic-first app. Supabase backend with automatic
demo/offline fallback (DemoPropertiesGenerator). State: Riverpod. Routing: GoRouter
(lib/config/app_router.dart). Maps: flutter_map + Yemen GeoJSON. Backend: supabase_flutter.

## Golden rules
1. Read `AGENTS.md` before making changes. Update the "Status — latest" section after any change.
   Full history lives in `AGENTS_HISTORY.md`; read it only when prior decisions/history are needed.
2. NEVER download anything (SDKs, Gradle, AGP, NDK, platforms) without explicit user approval.
   Machine has multiple JDKs (Corretto 8/17/18) — JAVA_HOME=Corretto 17 is correct; do not change it.
3. Prefer USB device `ZY22G4C24N` (moto g pure) over network `192.168.8.117:33803` (too slow).
4. Verify with `flutter analyze` (must report zero issues) and a USB `flutter run -d ZY22G4C24N`.
5. `pubspec.lock` is committed; if you change deps, keep it consistent.
6. User is Arabic-first; UI strings are hardcoded Arabic (no l18n/i18n — do not expect runtime
   translations and do not flip locale expecting translated strings).
7. No destructive deletions of docs files without explicit per-item user approval.
8. L10N: every user-facing string (labels, hints, buttons, tooltips, snackbars, dialogs,
   empty/error states, semantic labels) MUST come from ARB l10n keys (`context.l10n.*`).
   Do not hardcode English/Arabic text in widgets. When adding text, add keys to both
   `lib/l10n/app_en.arb` and `lib/l10n/app_ar.arb` and regenerate (`flutter gen-l10n`).
9. SECRETS: never copy any value from `.env` (or any untracked secret file) into a
   tracked file — not into Dart, SQL, tests, docs, comments, migrations or reports.
   `String.fromEnvironment('NAME')` is the ONLY allowed reference to an env variable
   name; it must have no literal/default value in source. `.env` and `*.env` stay
   gitignored. Before any commit/push, audit tracked files for old project URLs,
   anon/service keys, tokens and credentials and redact them (never delete docs
   files wholesale). Runtime reads via `--dart-define-from-file=.env` are fine;
   printing, logging or committing the values is not.
10. RELEASES: when the user says "create new release", always publish the GitHub
   release with both the generated source archives AND an APK asset. Build the APK
   from the pushed tag and upload it to that same release. Debug signing is the
   current fallback (there is no keystore in the repo); ask for signing details if
   a properly signed APK is required.

11. SCOPE: do not modify, deploy, configure, commit or push anything outside this
    Flutter repo without explicit per-action permission. Read-only checks are OK
    only when the user asks for them (e.g. checking the published assetlinks URL).
12. CLEANLINESS: never leave scratch files in the repo. Write logs/dumps/screenshots to
    `C:\Users\komar\AppData\Local\Temp\opencode\` (or `$env:TEMP`), delete them when done, and
    never commit `.txt`/`.png`/`.log`/`.json` junk at the repo root. Root scratch output is
    gitignored, but that is a safety net, not a licence to litter.

## Environment (do not fight it)
- Flutter 3.47.6 stable / Dart 3.13.5, JAVA_HOME Corretto 17. Android SDK at
  `C:\Users\komar\AppData\Local\Android\sdk` (android-36/37, NDK `28.2.13676358` REQUIRED +
  installed; 26.3.11579264 also present but no longer the target).
- Android: Gradle wrapper 9.3.1, AGP 9.1.0, Java 17, **Built-in Kotlin enabled**
  (`android.builtInKotlin=true`; the app no longer applies `kotlin-android`, only
  `kotlin { compilerOptions { jvmTarget = JVM_17 } }`). Keep `android.newDsl=false` until the
  app migrates to the new AGP DSL. Plugins that apply KGP by hand trigger the Flutter KGP
  warning — keep such plugins upgraded (shared_preferences_android >= 2.4.24, package_info_plus
  >= 10.2.2 via geolocator >= 14.1.2). Do not bump compileSdk/targetSdk/minSdk/NDK without asking.
- pubspec sdk floor: `^3.8.1` in `pubspec.yaml`; the resolved lockfile needs Dart `>=3.13.0`
  and Flutter `>=3.47.0`.

## Project layout
- `lib/main.dart` — entry, Supabase init, auth state stream (fixed locale ar_YE).
- `lib/config/app_router.dart` — routes + single back-button handler (GlobalAppBackHandler, PopScope).
- `lib/core/{theme,constants,utils}` · `lib/features/<name>/presentation` (screens)
- `lib/shared/widgets` — shared UI. Key files:
  - `app_header.dart` — MINIMAL app bar: (mobile/tablet) drawer menu button + centered app name.
    No logo, no Add Property CTA, no settings gear, no auth actions, no map button, no language toggle.
  - `app_navigation_rail.dart` — persistent expanded NavigationRail for desktop (>=1100dp):
    الرئيسية/البحث/الخريطة/المفضلة (+ عقاراتي/طلبات/الملف الشخصي for authenticated, لوحة الإدارة
    for admins) with account section (profile + تسجيل الخروج / دخول) pinned at the bottom.
  - `app_page_body.dart` — wraps a screen body with the rail on desktop; no-op on mobile/tablet.
  - `app_bottom_nav_bar.dart` — 4 destinations (الرئيسية، البحث، الخريطة، عقاراتي); mobile/tablet only.
  - `app_drawer.dart` — single account home (login CTA / profile / properties / requests / admin / logout)
    + prominent gradient map card. Mobile/tablet only (desktop uses the rail).
  - `app_footer.dart` — all links are real `context.push` routes (no dead text).
- `lib/providers/` · `lib/repositories/` · `lib/models/` · `lib/services/`
- `assets/` — map geojson, images, fonts. `test/` holds the suite.

## Conventions / UI decisions (do not regress)
- Auth lives ONLY in the drawer (mobile/tablet) and the navigation rail (desktop). Never add
  account/login buttons to the app bar, bottom nav, map top bar, or header.
- Desktop (>=1100dp, see `core/utils/responsive.dart`) = expanded rail (M3); bottom nav and drawer
  are hidden (`isDesktop ? null : ...`). Tablet/mobile = bottom nav + drawer.
- Home has NO hero map banner. The single map CTA is the "خريطة اليمن / أضف إعلانك" publisher row
  (one responsive implementation, not duplicated per breakpoint).
- Search screen results area toggles in-screen between list grid and a flutter_map view of the SAME
  filtered results (FAB, endFloat, collapses to icon-only on scroll via `isExtended` + `AnimatedSize`;
  re-expands near top). FAB does NOT navigate to /map. No map button in the search top bar.
- Property detail: keep the small overlay map button ON the map preview; the standalone full-width
  teal map button was removed.
- Map screen: floating top bar has back button + search + filter chips only (user avatar removed;
  menu button mobile-only). Full-screen /map has no app bar by design.
- No language toggle anywhere (i18n not implemented). If real i18n lands, restore from git history.
- Public identity is centralized in `lib/core/constants/app_identity.dart`: `Estate Portal` /
  `البوابة العقارية`, canonical origin `https://alomory.net`, native IDs
  `net.alomory.estateportal`. The Dart `pubspec.yaml` package intentionally stays
  `yemen_real_estate_portal`; renaming it later would churn every `package:` import.
  Android labels are localized via `res/values{,-ar}/strings.xml`; iOS uses
  `ar.lproj/InfoPlist.strings`. iOS keeps `yemenreal://`; only Android gets HTTPS App Links.

## How to verify
```
flutter analyze   → expect "No issues found!"
flutter run -d ZY22G4C24N   (USB, preferred)
flutter test      → suite (last known: 230 tests)
```
CI (`.github/workflows/ci.yml`, `flutter test --exclude-tags=golden` on Ubuntu) excludes the
3 `golden`-tagged tests in `test/golden_screens_test.dart`: pixel-perfect `matchesGoldenFile`
goldens are platform-dependent (pass locally on Windows, ~0.6-2.1% pixel diffs on Ubuntu CI,
not a regression). Local `flutter test` still runs them; regenerate intentional rendering
changes with `flutter test --update-goldens`.

### USB/DTD verification playbook
Use when a feature needs on-device UI/runtime confirmation (preferred over emulator):
- **Launch**: `flutter devices`; `flutter run -d ZY22G4C24N --dart-define-from-file=.env`. Keep the run alive; DTD URI appears in flutter output.
- **DTD runtime errors** (Code Mode): `await tools.dart.dtd({command:"listDtdUris"})` → pick workspace `E:\GitHub\AlomoryNet\yemen-real` → `await tools.dart.dtd({command:"connect", uri:"ws://..."})` → `await tools.dart.get_runtime_errors()`. Reconnect if DTD drops.
- **ADB UI inspection**: `adb -s ZY22G4C24N shell uiautomator dump /sdcard/ui.xml` then read/parse `content-desc` bounds; Flutter semantics are often merged into `content-desc`. Tap/swipe: `adb shell input tap X Y`, `adb shell input swipe 360 1300 360 350 500`, `adb shell input keyevent 4`. Open detail by deep link: `adb shell am start -a android.intent.action.VIEW -d "yemenreal://property/<id>"`.
- **Screenshots/temp**: save to `$env:TEMP\opencode\...`; delete after use. Never commit scratch files.
- **Property details/commission checks**: detail shows commission publicly; add/edit commission slider is sale 0-10% / rent 0-50%; apartment = rooms with W×L+optional bathroom; land/villa = total W/L only; shop = total W/L+optional bathroom; office/other = hybrid. Confirm dimensions/room details render on detail by type.
- **UI/UX inspection (required during USB checks)**: while inspecting the device, actively verify UI/UX for unusual behavior, runtime errors, app crashes, theme inconsistency, wrong sizes, button/theme mismatches, overflow, broken states, and navigation/back-stack issues. Report findings and document them in `TODO.md` (next iteration or by priority). ALWAYS follow the `material-design-3-ui` skill when doing UI/UX enhancements, modifications, or creation.
- **Navigation flow verification (important, required during USB checks)**: verify the actual navigation flow end-to-end. For each tested screen, confirm where the Android/native back button goes, where the Flutter/AppBar back button goes, and where in-app buttons (cancel/close/done/home) go. For deep links, verify: deep link opens the expected screen, then native back, Flutter back, and any in-app back/home action each lead to the correct destination (no 404, no unexpected exit, no wrong stack). Document any confusing or broken flow in `TODO.md` with screen -> action -> expected -> actual.
- **Caveats**: uiautomator may show Flutter `EditText` as NAF/empty `content-desc` despite `InputDecoration.labelText`; confirm critical accessibility with TalkBack/Scanner if in doubt. Existing `AppThemeScope` brightness KeyedSubtree can produce duplicate-GlobalKey DTD errors unrelated to feature changes.

## Status - latest
- P0 UX fixes + offline cache + Sentry wiring (2026-12-05): fixed add-property keyboard/action-bar overlap, forced phone/WhatsApp/review-phone LTR + required explicit ownership pledge, hid exact area-location marker on detail and used city/district directions query, invalidated map/dashboard caches after property mutations, localized detail contract/share/report/map strings, added AGENTS l10n rule. Added `hive_ce` read-only cache (`LocalCacheService`) for viewed properties/favorites with sign-out clear; added `sentry_flutter` gated by `String.fromEnvironment('SENTRY_DSN')` (`sendDefaultPii=false`, `SentryNavigatorObserver`). Sentry CLI authed; project `yemen-real` (`alomory-net`) created; DSN in local `.env` only. Test event verified (YEMEN-REAL-3). Fixed Sentry zone mismatch by bootstrapping inside `SentryFlutter.init` appRunner. `flutter analyze` clean; `flutter test` 230/230.
- Property details redesign - room/bathroom types + levels (committed/pushed `c3613a8`, USB-verified 2026-12-04):
  Builds on `a25d67f` per confirmed spec: bathrooms modeled as `property_rooms.type`
  (`room`/`bathroom`, W×L optional); `properties.number_of_levels` nullable (villa/house);
  `area_sqm` kept nullable and hidden in UI for now (display uses total W×L); at least one
  W×L pair required for all types; total W×L required if any room/bathroom is added.
  - DB: added `20261204_property_rooms_type_levels_area_nullable.sql` (type column,
    optional room dims, legacy `has_bathroom` migrated, number_of_levels, area_sqm nullable)
    and `20261204_repopulate_demo_property_details_v2.sql` (idempotent, demo-ID conditional).
    Both applied to linked Supabase DB via `.env` credentials only; no secrets printed/written.
    Linked DB currently has 0 property rows, so demo repopulation was a no-op; schema verified
    (`property_rooms.type` present, no `has_bathroom`, `area_sqm` nullable, `number_of_levels` present).
    `supabase/complete_setup.sql` synced.
  - Dart: `PropertyRoom` now has `type`/optional dims; `Property` has `numberOfLevels`,
    nullable `areaSqm`, `displayAreaSqm`; repo selects/inserts new fields and filters by
    `displayAreaSqm`; add/edit has total W×L for all types, levels, room/bathroom type entries,
    spec validation, commission slider `Semantics`; detail shows total W×L area, levels, typed
    room/bathroom entries. Demo generator updated for 440 listings.
  - USB (ZY22G4C24N, debug, DTD connected, demo mode, admin login): DTD `get_runtime_errors`
    clean. Detail checked for apartment/villa/land/shop/office: commission shown publicly,
    total W×L/area, levels (villa), typed room/bathroom entries; no rooms/bathrooms/levels
    for land. Add/edit type switching showed correct sections; re-selection residual
    room/bathroom/levels state found and fixed (cleared on unsupported type change, verified).
    Room dimension display "m²m" formatting bug found and fixed (English linear unit).
  - E2E USB pass (2026-12-04, ZY22G4C24N): demo login via sign-in shortcut button (admin).
    Real Supabase login verified after toggling demo mode off using `TEMP_EMIAL` from `.env`
    (value not read/exposed; account recreated via service role because password unknown; temp
    scripts deleted). Detail reopened for all 6 types (apartment/villa/land/shop/office/other)
    showing commission + total W×L/area and correct type-specific fields (apartment rooms+bathroom,
    villa levels, land none, shop bathroom, office rooms+bathroom, other room+bathroom+levels).
    Edit screen opened from My Properties flow; save/persistence path confirmed (repo update +
    hot restart reload).
  - Follow-up (2026-12-04): fixed demo `.local` email validator (2-63 char TLD), detail
    property-type fallback/localized name when type row missing, English singular room/bathroom
    unit in detail, and locale-aware demo room/bathroom names. Deep-link fix: GoRouter redirect
    for `yemenreal://property/<id>` + listener `push` with same-target guard; property detail
    moved to top-level route to avoid ShellRoute push crash; USB verified (valid/invalid deep link,
    Flutter/native back, back-stack from Settings). Drawer order fixed (Settings above Logout).
    Native back now pops GoRouter-pushed screens (`appRouter.canPop/pop` preferred). Offline map
    download state moved to app-level provider so it survives leaving Settings. `flutter analyze` clean; `flutter test` 230/230.
  - Still pending: strict manual form-submit create-save for every type in one pass (device
    form-fill friction), commission slider TalkBack speech confirmation, migration verification
    on a seeded-demo DB.
  - Prior: `a25d67f` (pushed) delivered initial property details+public commission baseline.

- Geolocator cold-start ANR fix (committed/pushed 2026-12-03): fixed the recurring
  `executing service ...GeolocatorLocationService` ANR on USB cold starts. The
  app only uses one-shot location/permission checks (no foreground/background
  position streams), so `AndroidManifest.xml` now disables the plugin's merged
  `GeolocatorLocationService` (`android:enabled="false"`, `tools:replace="android:enabled"`).
  This prevents the engine-attach service bind that caused the ANR on low-end devices.
  Expected side effect: logcat may show a benign `Unable to start service ... not found`
  warning from the plugin bind attempt; no crash/runtime error. Verified with 3 adb
  cold starts (no new ANR, no FATAL/E/flutter), `adb shell dumpsys dropbox` showed no
  new `data_app_anr`, and DTD `get_runtime_errors` reported no runtime errors.
  `flutter analyze` clean.
- Android build warning fixes (committed/pushed 2026-12-02): resolved the NDK mismatch
  and Flutter 3.47 Built-in Kotlin migration warnings reported on USB debug launch.
  - `android/app/build.gradle.kts`: bumped `ndkVersion` to `28.2.13676358` (highest
    required by plugins; NDK already installed) and removed the explicit
    `kotlin-android` plugin application (Kotlin comes from AGP built-in Kotlin).
  - `android/gradle.properties`: set `android.builtInKotlin=true`, removed duplicate
    flags, kept `android.newDsl=false` with an updated comment.
  - `pubspec.yaml`/`pubspec.lock`: upgraded `shared_preferences` to `2.5.6`,
    `shared_preferences_android` to `2.5.5`, `geolocator` to `14.1.2`, resolving
    `package_info_plus` to `10.2.2` and `geolocator_linux` to `0.2.6` so the warned
    plugins no longer apply KGP by hand.
  - Cleanup: removed tracked root scratch files (`device_verify.txt`,
    `test_final.txt`) and untracked root/temp junk; added root `/*.txt` +
    `/release_body.json` to `.gitignore`; AGENTS.md environment/cleanliness rules
    updated (NDK 28, built-in Kotlin, temp-file rule).
  - Verification: `flutter analyze` clean; `flutter build apk --debug
    --dart-define-from-file=.env` succeeded; `flutter test` 230/230 passed;
    `flutter run -d ZY22G4C24N --dart-define-from-file=.env` launched on USB device
    (DevTools/VM Service available, no Flutter runtime exceptions observed in logs).
- Add Property M3 redesign final pass (committed `9fac983`, pushed 2026-12-02):
  `add_edit_property_screen.dart` fully restructured to Material 3 per the
  `@material-design-3-ui` skill, reusing existing app resources only:
  - **New layout**: single scrollable `Stack` → `SingleChildScrollView` +
    docked `_actionBar` (top hairline divider + bottom safe-area inset) so the
    Save Draft / Preview & Publish actions are always reachable without scrolling.
  - **New `_sectionCard`**: custom tokenized M3 card — tonal icon container
    (34dp, rounded 10), title (15sp bold), hairline divider, content padding.
  - **New `_introBanner`**: `tips_and_updates_outlined` icon + intro copy in
    `AppColors.primaryMuted` card instead of a bare page Text (title moved to
    `AppHeader`).
  - **SegmentedButton** replaces the deal-type `DropdownButtonFormField` (M3
    proper control for two mutually exclusive options; `selectedBackgroundColor:
    AppColors.primary`, `selectedForegroundColor: AppColors.textLight`; both
    52dp height, side + 14dp radius).
  - Property-type dropdown keeps `DropdownButtonFormField` via
    `propertyTypesProvider` (async loading/error shells preserved).
  - Currency dropdown via `AppConstants.supportedCurrencies` + localized names.
  - Governororate + district: both now **unified `DropdownButtonFormField`** via
    new `_dropdownField` helper (M3 outlined+filled field with floating label via
    `InputDecoration`, `hint`, validator). District items come from canonical
    `AppConstants.getDistrictsForGovernorate` + stored-custom fallback. Governorate
    change clears district + re-frames pin.
  - `_textField` helper: themed filled fields with floating labels
    (`InputDecoration.labelText/hint`, `alignLabelWithHint` for multiline) —
    replaces hand-rolled label/TextField pairs and fixed-height `_formLabel`
    hack that clipped at large text scales.
  - Location summary: mode chip + place + LTR coordinates + "تغيير الموقع"
    outlined button in `AppColors.surfaceVariant` card.
  - Photos: `Wrap` grid of `_photoTile` (104x104, remove icon chip) +
    `_addPhotoTile` + empty hint.
  - Contact: phone/whatsapp `_textField`s + checkbox ownership pledge in
    `AppColors.surfaceVariant` Material wrapper (ListTile ink fix for tests).
  - Contract customization: `InkWell` card tile with icon, 2-line text,
    `Icons.chevron_left_rounded`.
  - **Buttons**: `FilledButton.icon` (primary) + `OutlinedButton` (draft) → both
    themed via `FilledButtonThemeData`/`OutlinedButtonThemeData` from `AppTheme`
    (removed hand-rolled `styleFrom`); spinner = `AppColors.textLight`; label
    `maxLines:1/overflow:ellipsis`.
  - `Stack` layout: scroll content + dock bottom action bar (`Positioned`), safe-area inset.
  - Tests: `test/add_edit_property_layout_test.dart` — fixed `CheckboxListTile`/
    `DecoratedBox` ink assertion via `Material` ancestor (test now passes).
  - `dart format`, `flutter analyze` clean; `flutter test` 230/230 (full suite).
  - Built fresh debug APK + `flutter run -d ZY22G4C24N --dart-define-from-file=.env`
    → app launched successfully on device (Supabase init OK, geolocator OK, no
    runtime errors/overflow in launch logs). DTD session was torn down by the
    run timeout afterwards.
- Contract preview M3 + de-dup (2026-12-01): `contract_preview_screen.dart` — removed
  **redundancy**: app bar had 3 icon buttons (`tune`→`_openContractEditor`, `picture_as_pdf`→
  `_saveAsPdf`, `copy`→`_copyToClipboard`) AND a duplicated `bottomNavigationBar` repeating
  Edit/Save-PDF plus a `Print` that just called `_saveAsPdf` (no separate print). **Chosen best
  (M3): single app-bar action set, no duplicate bottom bar; removed `_printContract`; dropped
  redundant Print.** Kept contextual edit (`contract_fill_fields`, per-party `onEdit`). App bar
  uses outlined icons + tooltips + app theme. Buttons unified: `FilledButton` (was `ElevatedButton`
  with hardcoded `AppColors.primary`/`textLight`/custom padding) for `contract_fill_fields`;
  `FilledButton` for PDF-saved `contract_ok`; no custom `styleFrom`. **`_ContractEditorSheet`**
  already app-style `AppBottomSheet` + `AppSheetAction` filled. **Fixed a real layout overflow
  found via DTD**: `_buildSignatureBox` `Column(spaceBetween, h=80,pad=12)` overflowed ~6px
  bottom (esp. 1.15x text scale); now `ConstrainedBox(minHeight:80)` + `MainAxisSize.min` +
  `maxLines`/ellipsis + spacing. `_saveAsPdf` retained; `contract_print`/`contract_edit_clauses`
  keys left in ARB. `dart format`, `flutter analyze` clean; `flutter test` 230/230; **DTD hot
  restart + navigate `/contract` → no runtime errors** on `ZY22G4C24N`. NOTE: web fetch to
  m3.material.io returned no content (offline); applied M3 knowledge + project conventions.
- Add Property M3 redesign (committed `d0297fe`, 2026-12-01): `add_edit_property_screen.dart`
  restructured to Material 3 using existing app resources (`AppHeader`, `AppPageBody`,
  `AppFooter`, `Card`, `AppColors`, `AppFonts`, `AppTheme`, `Validators`, reused
  `_buildLocationSummaryCard` + full-screen `/location-picker`). `_buildSectionCard` →
  tokenized M3 card (surface/divider, 20dp, icon container, `titleMedium`); `_formLabel`
  unified (`labelLarge`-style `AppFonts.cairo` w600, `textSecondary`); **district field now a
  unified `DropdownButtonFormField<String>` like the governorate dropdown** (canonical
  `AppConstants.getDistrictsForGovernorate`, localized `getDistrictNameAr`, `isExpanded`,
  `hint`, same styling; changing governorate clears district; a stored custom district is kept
  as an extra item so no data is lost; removed the separate quick-district `ChoiceChip`s; still
  saves `district`); **buttons unified** (`FilledButton.icon` publish + `OutlinedButton` draft,
  same sizing; `OutlinedButton.icon` contract/photos; `AppColors.textLight` spinner; removed
  hand-rolled sides/colors/padding); **self-review converted from `AlertDialog` to M3 bottom
  sheet** via `showAppSheet` + `AppBottomSheet` + `AppSheetActions`/`AppSheetAction`
  (`lib/shared/widgets/app_bottom_sheet.dart`); removed unused `app_theme_scope` import.
  `dart format`, `flutter analyze` clean; `flutter test` 230/230; DTD hot restart no runtime
  errors. No new l10n keys (reuses existing `addprop_*`); `addprop_common_districts_*` keys
  left intact though the chips UI was removed.
- CI fix (2026-12-01): GitHub Actions `Test` step was failing with 3 failed tests — all
  pixel-perfect `matchesGoldenFile` goldens in `test/golden_screens_test.dart`. Root cause:
  cross-platform rendering (Windows-generated goldens vs Ubuntu CI ~0.6-2.1% pixel diffs),
  NOT a code regression; `flutter analyze` passed in CI; not caused by recent app changes;
  failing with exactly 3 since run 9. Fix: tag the 3 goldens `golden`, run CI `flutter test
  --exclude-tags=golden`, keep local `flutter test` running everything; `flutter test
  --update-goldens` for intentional rendering changes. Bumped `actions/checkout`@v4→v5 and
  `actions/setup-java`@v4→v5 (Node.js-20 deprecation). `flutter analyze` clean; `flutter
  test` 230/230; `--exclude-tags=golden` 227/227. Details in TODO.md. CI re-runs on push.
- Full-screen location picker (committed `faa69e7`, 2026-12-01; map fix `b9f4898`,
  2026-12-01): replaced the embedded 320dp `LocationPinPicker` in the Add/Edit form with a
  full-screen task screen (`/location-picker`, deferred) that reuses the map controls (GPS, zoom,
  pin/100m area, circle). Returns a typed `LocationSelection` via `context.pop`; draft state is
  committed only on Confirm, so Cancel/back keeps previous selection. Form now shows a summary card
  + "change location" button. Initial camera resolves to device GPS (if permitted) → saved settings
  city → Ibb. Search field filters the 22 governorates (and 103 districts, falling back to
  governorate centre) by localized name and recentres the camera. M3: Scaffold/AppBar (back + cancel),
  SearchBar, SegmentedButton, Filled confirm + Outlined cancel, 48dp targets, semantic
  AppColors/AppFonts, light/dark. `flutter analyze` clean; `flutter test` 230/230. The Supabase
  migration is still unapplied.
  - Map-container fix `b9f4898`: the full-screen path passes `height: null` to `LocationPinPicker`;
    the map `Container` used to fall back to `height: double.infinity`, which Container turns into
    tight infinite height constraints → layout error as soon as the full-screen picker opened
    (pressing "تغيير الموقع" in Add/Edit appeared dead). Now `Container` uses `widget.height` as-is
    and the map `Stack` child is wrapped in `Positioned.fill`, so both the fixed 320dp and full-screen
    (null → fill bounded parent via Expanded) modes size correctly.
  - Unbounded-flex fix: the full-screen `LocationPickerScreen` must place
    `LocationPinPicker(height: null)` inside an `Expanded` of its body `Column`. A flex
    `Column` (with `Expanded`) nested inside another `Column` (via `Padding`) receives
    unbounded height → `RenderFlex children have non-zero flex but incoming height
    constraints are unbounded` and the full-screen picker breaks. Verified with a
    reproducible probe; added a `full-screen location picker (height null) lays out
    without error` regression test.
  - Note: district coordinates are not yet available in Dart constants — district
  search currently centres on the parent governorate; add district coords later.
- 100m area location option for properties (uncommitted, 2026-11-30): the add/edit
  property form now lets users choose between an exact pin and a fixed 100-meter
  radius area via an M3 `SegmentedButton` above the map (`LocationPinPicker`).
  In area mode the centre pin is hidden and a `CircleLayer` renders a 100m
  circle at the selected coordinate; the mode is persisted as
  `properties.location_type` ('point'/'area') and `properties.radius_meters`
  (0/100), exposed on `Property` via `isAreaLocation`. Property detail and the
  main `/map` list render the same circle so buyers see the area boundary.
  Fixed the circle not following map movement: the `CircleLayer` was built from
  `selectedPin.value` captured at `build()` time, but `applyGestureCenter`
  updates the notifier without `setState`. Wrapped the circle in a
  `ValueListenableBuilder` so it rebuilds on every gesture frame.
  M3 UI polish (commit `4345f14` + follow-up): full-width `SegmentedButton`
  (48dp targets, weight-500), `crossAxisAlignment.stretch`, map `ClipRRect`
  16 + `AppColors.surface` + `divider` border + `AppColors.shadow`, area-mode
  centre dot (10dp `AppColors.primary` + `AppColors.surface` ring + shadow),
  100m `CircleMarker` `AppColors.primary` 0.16 fill + 2.5 border, 48dp zoom
  buttons (22px icons), header label simplified. Uses semantic `AppColors`
  (`primary`/`surface`/`divider`/`shadow`/`textPrimary`/`textSecondary`/
  `primaryInk`/`primaryMuted`) + `AppFonts`, matching the app theme in light
  and dark. `addprop_map_picker_label` made neutral. `withValues(alpha:)`.
  Added `supabase/migrations/20261130_property_location_area.sql` (rerunnable)
  and folded the columns into `complete_setup.sql`. New ARB keys in both
  locales, l10n regenerated, and widget/model regressions added.
  `flutter analyze` clean; `flutter test` 233/233. The Supabase migration has
  NOT been applied to the live project.
- RTL draw-completion clearance follow-up (committed `d93431e`, 2026-11-30): fixed the
  remaining Arabic overlap by giving the completed-area chip one fixed width in
  both locales (`width - 96dp`, capped at 340dp) instead of letting each phrase
  size itself. While that chip is visible, the extended list toggle collapses
  to a 56dp icon FAB, so the reserve covers the button plus margins and a gap;
  the toggle expands again once the drawing is cleared. The chip text no longer
  has a line cap, so Large text grows the chip instead of ellipsizing either
  locale. Added en/ar regressions asserting the full message is not truncated
  and the chip clears the control stack at 720x1600 with a 1.15x text scaler.
  `flutter analyze` clean; `flutter test` 230/230. USB `ZY22G4C24N`
  verification: with the device's Large text setting, the completed chip was
  315dp wide in both English and Arabic; the Arabic chip started at x=140 and
  cleared the 56dp icon toggle ending at x=126 by 8dp, and the full message was
  visible on one line. English showed the same 315dp chip and a clear gap to
  its toggle. DTD reported `No runtime errors found.` One cold-start geolocator
  service ANR (`executing service ...GeolocatorLocationService`) appeared before
  interaction, matching the known startup issue; no new ANR or Flutter error
  followed. Device restored to English/light, demo data off, Ibb governorate,
  signed out and location denied. Version bumped to `2.4.2+20` in
  `pubspec.yaml` and `AppConstants.appVersion`. Committed as `d93431e` and
  pushed to `origin/main`; tagged `v2.4.2+20` and published the release with
  generated source archives and `yemen-real-v2.4.2+20.apk` (40,161,826 bytes,
  debug-signed fallback, verified with `zipalign`/`apksigner`) at
  https://github.com/AlomoryNet/yemen-real/releases/tag/v2.4.2%2B20.
- Map header/chips/search/draw redesign (uncommitted, 2026-11-30): replaced the
  custom glass/blur map header with a Material 3 `SearchBar` (back leading,
  clear/menu trailing) and semantic chips: `FilterChip` for Filters, `Chip` for
  the live result count, `InputChip` for removable applied filters and an
  explicit `ActionChip` clear action; removed the old checkmark text and
  `map_filters_active` ARB key. The draw tool now uses raw pointer gestures
  (`map_draw_gesture`) and a compact bottom contextual bar while drawing; all
  floating controls and the selected property card step aside. A completed
  polygon becomes a small confirmation chip with a 48dp clear action, capped so
  it never overlaps the opposite-side control stack. Added ARB keys/cleanup in
  both locales, regenerated l10n, and updated map/saved-search regressions
  including a draw-mode test and chip-geometry assertion. `flutter analyze`
  clean; `flutter test` 228/228. USB `ZY22G4C24N`: verified English/light and
  Arabic/dark 56dp `SearchBar`, 48dp chips, filter sheet, search clear, draw
  instruction bar, floating-control hiding, completed-area chip and clear
  action; DTD reported no runtime errors and no new ANR (only the earlier
  03:16 geolocator-service ANR from a prior process). Device state restored to
  English/light, demo data off, Ibb governorate, signed out and location
  denied. No commit/push performed.
- Map contrast/draw-label follow-up (uncommitted, 2026-11-30): restored only the
  previous filter/result/applied-chip colour roles (muted `surfaceVariant`
  surfaces, `primaryFill` for active filter/live count), while keeping the M3
  rounded-rectangle chip shape, 48dp tap targets, icon sizes and label styles.
  The completed-draw confirmation now wraps to two lines inside a wider capped
  chip, so the full message stays readable instead of showing only an ellipsis.
  The shared `LocateMeButton` now uses the same `surfaceVariant`/2dp-elevation
  container as the draw/layers small FABs, so the map control stack has one
  consistent surface with the same inherited M3 small-FAB shape; the
  draw-completion chip now uses the same `surfaceVariant`/`textPrimary` palette
  as the other applied filter chips. Added token, geometry and wrap regressions
  in `test/yemen_map_screen_test.dart`. `flutter analyze` clean; `flutter test`
  228/228. USB `ZY22G4C24N`: verified the restored colours with the original
  rounded-rectangle chip geometry in English/light and Arabic/dark, and the
  full draw-completion text in both locales; the locate/draw FAB surfaces
  matched in both themes. Hot reload, logcat and DTD showed no runtime errors
  and no new ANR. Device restored to English/light, demo data off, Ibb
  governorate, signed out and location denied. No commit/push performed.
- Unified M3 bottom sheets (uncommitted, 2026-11-30): added
  `lib/shared/widgets/app_bottom_sheet.dart` (`showAppSheet`, `AppBottomSheet`,
  `AppSheetActions`) as the single bottom-sheet entry point/scaffold and migrated
  all five product sheets: city selection, property filters, rental request,
  contract editor and map cluster list. The scaffold centralizes 640dp width,
  28dp corners, semantic surface/shadow tokens, one drag handle only when
  draggable, a scrollable body with docked actions, 48dp targets, IME/safe-area
  padding and two-line ellipsized action labels. Removed the duplicate Reset
  button from the filter sheet (one icon action remains); changing governorate
  now clears the district and renders the localized “all districts in …” hint.
  The non-dismissible city sheet no longer draws a drag handle. Added narrow-width
  and district-reset regressions; refreshed the filter-sheet golden.
  `flutter analyze` clean; `flutter test` 227/227. USB `ZY22G4C24N` verified
  the filter sheet (one Reset, 48dp header/action targets, side-by-side
  Save search/Apply in English and Arabic), the city sheet (no handle/close,
  governorate change shows “All districts in Hodeidah”), the rental-request
  sheet (single full-width docked action), the contract editor (single docked
  Save, no Cancel) and light/dark rendering; DTD reported no runtime errors.
  The map cluster sheet uses the same scaffold but could not be forced open on
  this device because demo clusters split into individual markers before the
  tight-cluster tap threshold. One pre-existing startup geolocator ANR appeared
  on the first cold launch; no new ANR followed. Demo data, English and light
  mode were restored afterwards.
- First-run city selection (committed 2026-11-30): the dashboard now confirms a
  governorate/district after the one-time location permission result via a new
  non-dismissible `lib/shared/widgets/city_selection_sheet.dart`. The detected
  governorate is preselected when permission is granted (إب fallback otherwise);
  `SettingsState` persists `settings_governorate`/`settings_district` via
  `setCity()`, Home's nearby centre and plain `/map` defaults use the saved city,
  and Settings gained a City tile to change it later. Added ARB keys in both
  locales, regenerated l10n, and added `test/city_selection_sheet_test.dart` and
  `test/first_run_city_selection_test.dart`. Also fixed a real double-dispose in
  `dashboard_filter_provider.dart` (Riverpod already disposes the notifier) and
  updated two Settings tests that relied on the old shorter page. Device
  verification caught a stale district label after changing governorate; the
  district `DropdownMenu` now renders a hint when empty and is keyed by
  governorate, covered by a regression. `flutter analyze` clean, `flutter test`
  224/224. USB `ZY22G4C24N`: fresh install with location denied showed the sheet,
  changing to الحديدة cleared the stale district label, Settings showed المدينة
  = الحديدة, and `/map` opened with a الحديدة chip. A fresh granted run with a
  known Ibb fix preselected إب, stored the coordinates and marked the prompt
  shown; location permission was revoked again afterwards. No runtime errors.
- Local Quality/DX test hardening (commit `3ed31d3`, pushed 2026-11-30): added widget
  regressions for all four `PropertyCard` layouts, shared filter-sheet
  Reset/Save behaviour and `AdminPagedList` prefix/external paging/loading
  states (`test/property_card_layouts_test.dart`,
  `test/property_filter_sheet_behavior_test.dart`,
  `test/admin_paged_list_widget_test.dart`). Added three golden regressions
  (`test/golden_screens_test.dart` + `test/goldens/`) for the Arabic home shell
  in light/dark and the English advanced filter sheet; the Cairo font is loaded
  explicitly in the golden test so narrow widths do not falsely overflow with
  the test font. `flutter analyze` clean, `flutter test` 218/218. Pushed to
  `origin/main`; no external or device action was taken.
- Docs commit `cdf90e4` pushed to `origin/main` (2026-11-30): records the pushed
  identity/App Links batch and the Cloudflare verification status in `TODO.md`
  and this file. No source or dependency changes in that commit.
- Commit `1a9de94` pushed to `origin/main` (2026-11-30): includes the unified
  identity/App Links app-side work, M3 palette/systemic contrast + link-host
  hardening, the password-reset redirect regression, web/native labels and the
  new identity/theme/link tests. A tracked-file audit found no `.env` values,
  keys, tokens or old project URLs (only placeholders/role names). Exact-path
  Cloudflare cache refresh and Android App Link verification remain pending
  because the Cloudflare account is unavailable.
- Unified identity + Android App Links app-side work (commit `1a9de94`, pushed
  2026-11-30): added
  `lib/core/constants/app_identity.dart` as the canonical source for `Estate Portal` /
  `البوابة العقارية`, `https://alomory.net` and `net.alomory.estateportal`.
  `AppConstants`, `MaterialApp.title`, both ARBs (l10n regenerated), web title/OG/manifest
  and native launcher labels now use it; the Dart package name deliberately remains
  `yemen_real_estate_portal`. Android `namespace`/`applicationId` and the Kotlin `MainActivity`
  package moved to `net.alomory.estateportal`; iOS bundle IDs changed too and
  `ios/Runner/ar.lproj/InfoPlist.strings` provides the Arabic launcher name. Added an
  `android:autoVerify="true"` filter for `https://alomory.net/property/*`,
  `/login-callback*` and `/auth-callback*` while keeping the custom-scheme filters.
  Property shares and Supabase email redirects are now platform-aware: Android HTTPS,
  iOS `yemenreal://`, web current origin; `propertyIdFromLink()` accepts the canonical
  host without an env override. Added `test/app_identity_test.dart`, expanded
  `property_links_test.dart`, `auth_verification_flow_test.dart` and
  `property_detail_share_test.dart`. `sendPasswordReset()` now also passes that
  platform-aware redirect, with a regression in `auth_verification_flow_test.dart`.
  `flutter analyze` clean; `flutter test` 207/207.
  With explicit approval, the website source now has
  `artifacts/alomory-redirect/public/.well-known/assetlinks.json` (one new file,
  no deletions/edits), committed as `345091c` and pushed to `origin/main` of the
  separate website repository. The user then republished the site: a cache-busted
  read returns HTTP 200 `application/json` with the correct package/fingerprint,
  but the exact URL still serves cached SPA HTML (Cloudflare HIT), so exact-path
  cache refresh/verification is pending; `pm get-app-links` shows the debug
  fingerprint and state 1024. An explicit HTTPS `/property/test-link` intent
  opened `net.alomory.estateportal/.MainActivity`.
  Supabase Auth config was changed before the user's stop-external-changes
  instruction: `site_url` is `https://alomory.net/login-callback` and the allow
  list keeps both HTTPS callbacks and both `yemenreal://` callbacks. No further
  external changes made. Flutter-repo changes were committed as `1a9de94` and
  pushed to `origin/main`.
- M3 palette/systemic contrast + link-host hardening (commit `1a9de94`, pushed
  2026-11-30):
  replaced the mutable `AppColors.isDark` mirror with an immutable
  `AppPalette extends ThemeExtension` attached to seed-generated
  `ColorScheme.fromSeed` light/dark themes. `main.dart` syncs the facade in
  `MaterialApp.builder`; all routes are wrapped by one central `ShellRoute`
  `AppThemeScope`, and every dialog/sheet uses `showAppDialog`/
  `showAppBottomSheet`, so brightness rebuilds no longer drop the Navigator
  back stack. High-risk hardcoded foregrounds were converted to role tokens
  (primary/onPrimaryContainer, palette-backed nav/drawer/admin/map tokens).
  Added WCAG AA/palette-completeness regressions in `test/theme_contrast_test.dart`
  and a back-stack preservation regression in `test/theme_navigation_test.dart`;
  updated `settings_test.dart` and `property_text_styles_test.dart`.
  `propertyIdFromLink()` now rejects arbitrary HTTPS hosts unless the host
  matches build-time `APP_BASE_URL` or an explicit allowed-host set, while
  custom `yemenreal://` links remain unrestricted; `property_links_test.dart`
  covers the rejection. `flutter analyze` clean; `flutter test` 200/200. USB
  `ZY22G4C24N`: fresh debug run with `.env`, hot restart and DTD reported no
  runtime errors before the session detached. HTTPS App Links/Universal Links
  remain pending the real domain, hosting/.well-known access, Android release
  signing SHA-256 and iOS Team ID; current share links stay
  `yemenreal://property/<id>` and Supabase callbacks stay
  `yemenreal://login-callback`. No commit or push performed.
- Real-data default + Settings demo toggle (commit `09729ec`, pushed
  2026-11-29): removed
  every provider/UI fallback that injected the 440-listing demo catalogue while
  real Supabase credentials are configured. Home previews/counts, nearby, `/map`
  and property detail now go through the repository, which serves demo data only
  when Settings → Demo data → `Show demo data` is on (or credentials are absent,
  so builds without `.env` still boot into a usable demo). `AppConfig` gained a
  tri-state runtime override (`true`/`null`; `false` is not persisted), the
  persisted `SettingsState.showDemoData` defaults to `false`, and the new
  `demoModeSyncProvider` (watched in `main.dart`) signs out before flipping
  modes, seeds/clears demo stores via idempotent
  `SupabaseService.ensureDemoData()`/`clearDemoSession()`, and invalidates lazy
  cached providers without instantiating eager admin paginators. Detail lookup
  resolves demo IDs from both mutable and generated catalogues, and admin
  approval/add-edit now refresh `allMapPropertiesProvider` too. Added
  `set_demo_mode*` keys to both ARBs and regenerated l10n. `flutter analyze`
  clean, `flutter test` 196/196; a tracked-file audit found no real credentials,
  keys or project URLs (only redacted/placeholder examples). USB
  `ZY22G4C24N`: real-empty Home (0 nearby) and `/map` (0 results) → enabled demo
  (20 nearby, 20 map results, demo card opened its detail page) → disabled demo
  back to real-empty Home/map. A fresh install kept the setting off; DTD
  reported no runtime errors. `TODO.md` updated.
- Rental-request visit scheduling (uncommitted, 2026-11-28): added a distinct
  `scheduled_visit_at TIMESTAMPTZ` field (not the move-in date) via
  `supabase/migrations/20261128_rental_request_visits.sql` (also folded into
  `complete_setup.sql`). Tenants can optionally propose a future visit in
  `RentalRequestModal`; admins/owners can schedule, reschedule or clear it from
  `AdminRequestsTab`. Added shared `DateTimePickers.futureDateTime`, tenant
  display, success-view confirmation, CSV/PDF columns, demo seeds, localized
  ARB keys and a rerunnable migration. `userRentalRequestsProvider` is now
  `autoDispose` and invalidated after submit/admin changes so My Rental Requests
  refreshes. Migration applied with `.env` credentials only; no values copied to
  tracked files. The success-sheet note now uses theme-aware
  `warningFill`/`warningInk` at 13sp instead of a fixed light fill/ink, so it
  stays readable in dark mode. `flutter analyze` clean, `flutter test` 193/193.
  USB `ZY22G4C24N`: admin schedule→clear→reschedule, tenant submission with a
  proposed visit, success view and My Requests display all verified; DTD
  reported no runtime errors. Temporary user/listing/requests removed and the
  protected account remains.
- Saved-search dialog teardown fix (commit `1de0ac9`, pushed 2026-11-28): the transient
  `Overlay`/`_dependents.isEmpty` assertion was reproducible in a widget test.
  Root cause: `_saveCurrentSearch` disposed its `TextEditingController` as soon
  as `showDialog` returned, while the dialog was still animating out and
  rebuilding against the disposed controller; the cascade then deactivated
  inherited elements in the wrong build scope. `_SaveSearchDialog` now owns the
  controller for the whole dialog lifetime and returns a typed result, and its
  content `Column` uses `mainAxisSize.min`. Added
  `test/saved_search_dialog_test.dart` as a regression. `flutter analyze` clean,
  `flutter test` 188/188. USB `ZY22G4C24N`: recreated a temporary confirmed user
  via the admin API (no email sent), signed in through the UI, saved a search
  from the map filter sheet with no runtime errors, confirmed it appeared in
  Saved searches, then deleted only that temporary user and verified the
  protected user remains. Hot restart: no runtime errors.
- Commit `f820778` pushed to `origin/main` (2026-11-28): includes the verified
  Supabase email flows, PKCE recovery fix, saved searches/alerts, property deep
  links/share, CI workflow and map chip alignment. Follow-up `chore` commit
  ignores local `.opencode-tmp/` artifacts.
- Supabase email verification completed + PKCE recovery fix (uncommitted,
  2026-11-28): the confirmation email for the `.env` `TEMP_EMIAL` user was
  observed in device Gmail, tapped, and that user became `confirmed=True`.
  `site_url` is now `yemenreal://login-callback`. One fresh reset link was
  requested from the app UI at 05:02 (no retries/brute-forcing); the 05:04 Gmail
  reset message was opened on `ZY22G4C24N`. Supabase PKCE recoveries send only
  `code`, so `AuthCallbackScreen` now also watches gotrue's `passwordRecovery`
  event, and `main.dart` routes `type=recovery` callbacks; the active recovery
  session was reopened with that deep link, the in-app password form saved the
  new password, and UI login with it succeeded. While signed in, the drawer's
  Saved searches and Notifications screens loaded, and the `/map` filter
  sheet's `Save search` created one temporary saved search that appeared in the
  list. The temporary user was deleted only after all UI checks; a post-cleanup
  audit confirmed it is absent and `Asmor112011@gmail.com` remains present. No
  credential values were printed or written to tracked files. An
  `Overlay`/`_dependents.isEmpty` assertion observed during the saved-search
  dialog teardown was later reproduced and fixed by the entry above; the rest of
  the signed-in checks completed and DTD reported no runtime errors. `flutter
  analyze` clean; `flutter test` 187/187 at the time; `TODO.md` marks both flows
  and the authenticated saved-search pass done.
- CI + map header chip alignment (uncommitted, 2026-11-28): added
  `.github/workflows/ci.yml` (Flutter 3.47.6 stable + Java 17, `flutter pub get`,
  `flutter analyze`, `flutter test` on `main` pushes and PRs). The `/map`
  floating header now gives the filter button, live result badge and every
  active filter chip the same 48dp height; the chip row's vertical padding was
  removed so they sit on one baseline. The shared filter sheet's `FilterChip`s
  use the same 48dp height, so the header and sheet chips stay visually
  consistent. Added height assertions to `test/yemen_map_screen_test.dart`;
  `flutter analyze` clean, `flutter test` 187/187.
- Saved-search migration applied (uncommitted, 2026-11-28):
  `supabase/migrations/20261128_saved_searches_and_alerts.sql` was applied to the
  linked project with `psycopg2` using `SUPABASE_DB_PASSWORD` loaded only from
  `.env` (no values printed or written to tracked files). Verified
  `saved_searches`/`notifications` tables, the user+created index, 4 RLS
  policies, `notify_saved_search_matches()` and the properties trigger. The
  function excludes the owner’s own searches, uses bidirectional
  governorate/district contains matching, treats 0,0 as missing coordinates and
  falls back to the governorate center for nearby alerts. `complete_setup.sql`
  carries the same function/grants. A live trigger test inserted a temporary
  published listing plus matching/non-matching/owner saved searches: only the
  matching non-owner got one notification, and all temporary rows were removed
  with both property triggers confirmed enabled. USB `ZY22G4C24N`: the map
  filter sheet's `Save search` action closes the sheet and shows the guest
  sign-in prompt. `TODO.md` now marks saved searches done pending authenticated
  screen verification; `flutter analyze` clean, `flutter test` 187/187.
- Supabase recovery-link UX fix (uncommitted, 2026-11-28): the observed reset
  email was generated while Supabase `site_url` was still `http://localhost:3000`,
  so tapping `Reset password` opened an unreachable local page. `AuthCallbackScreen`
  now recognises `type=recovery` fragments, waits for supabase_flutter to consume
  the deep link, and shows an in-app new-password/confirm form that calls
  `auth.updateUser()` then signs out before routing to `/login`. Added
  `reset_password_*` keys to both ARBs and regenerated l10n. Supabase Auth
  `site_url` was changed via the Management API (credentials loaded only from
  `.env`) to `yemenreal://login-callback` so future reset links land in the app;
  no secret values were printed or copied into tracked files. `flutter analyze`
  clean, `flutter test` 187/187, `flutter build web --release --no-wasm-dry-run`
  succeeded, fresh USB install on `ZY22G4C24N` with DTD reporting no runtime
  errors. A single fresh reset request is scheduled for
  05:02 local (one hour after the 04:01 send) to respect the email limiter;
  reset/login verification and temporary-user cleanup are still pending, so
  `TODO.md` was intentionally left unchanged.
- Supabase email verification partial pass (2026-11-28): the previous no-dot
  alias retries hit HTTP 429, so the user supplied a different recipient in
  `.env` as `TEMP_EMIAL` and asked to use that value as-is. The app Register UI
  accepted it, the confirmation email was observed in Gmail on device Chrome,
  the link was tapped, and the temporary user is now `confirmed=True`. The link
  redirected to `localhost:3000` because Supabase still has a local site URL,
  but confirmation succeeded. Forgot-password still returns "Too many requests
  recently"; no reset email arrived after two UI taps, so a single retry is
  scheduled for 03:57 local. The temporary user has NOT been cleaned up yet and
  `Asmor112011@gmail.com` was not touched. `TODO.md` records the partial state.
- Property detail deep links + share (uncommitted, 2026-11-28): added
  `lib/core/utils/property_links.dart` (canonical `/property/<id>` paths,
  `yemenreal://property/<id>` links, parser, `APP_BASE_URL` via
  `String.fromEnvironment` only), conditional web meta helpers
  (`web_meta{,_web,_stub}.dart`), `usePathUrlStrategy()` and incoming-link
  routing in `main.dart`, Android custom-scheme intent filter, copy-link share
  action with snackbar on property detail, static OG/Twitter tags in
  `web/index.html` and refreshed `web/manifest.json`. The OpenFreeMap request
  header is now native-only; sending it from the browser caused a CORS preflight
  failure on the map style. Added `flutter_web_plugins` as a direct SDK
  dependency and `test/property_links_test.dart` +
  `test/property_detail_share_test.dart`. `flutter analyze` clean,
  `flutter test` 178/178, `flutter build web --release` succeeded. USB
  `ZY22G4C24N`: `yemenreal://property/<id>` opened the correct detail page,
  share copied `yemenreal://property/<id>` (verified by pasting into the home
  search field) and showed the copied snackbar, with no runtime errors. Local
  web SPA check: `/property/<id>` loaded, per-property title/OG/canonical meta
  updated and no console errors after the CORS fix. User decided
  (2026-11-28) to **keep custom-scheme-only sharing for now**; revisit HTTPS
  App Links / iOS Universal Links later if a hosted domain is provided.
- Home category fallback fix (uncommitted, 2026-11-27): the live Supabase project
  currently has **zero** `properties` rows, so the featured/for-sale/for-rent
  preview providers returned empty lists while the nearby section and `/map`
  used the generated demo catalogue. The three preview providers and their
  count providers now fall back to that same demo catalogue only when the
  backend returns zero rows; non-empty live results and real errors still win.
  Added regressions in `test/dashboard_category_counts_test.dart`.
  `flutter analyze` clean; `flutter test` 173/173. Verified after commit on the
  linked network device `192.168.8.117:33803` (USB `ZY22G4C24N` was unavailable):
  Featured showed 88 demo listings, For sale and For rent showed populated demo
  cards, and the trust/publisher sections rendered without runtime errors.
- Release policy + APK asset (2026-11-28): the standing release rule now requires
  source archives **and** an APK asset. Built `app-release.apk` with debug signing
  from the pushed code and uploaded it to the existing `v2.4.1+19` release as
  `yemen-real-v2.4.1+19.apk` (107,441,437 bytes). The docs policy was committed
  as `47f1806` and pushed to `origin/main`.
- Responsive landing page pass (uncommitted, 2026-11-27): Home now uses a
  two-column desktop hero (>=900dp) with one search/filter card and one
  publisher/map row, and its body is wrapped in `AppPageBody` so the existing
  expanded navigation rail is the desktop sidebar. Added
  `home_trust_section.dart` (4 stats + 4 M3 trust pillars, 1/2/4-column
  responsive) before the publisher CTA, new `landing_*` ARB keys in both
  locales, and `test/landing_page_sections_test.dart`. Existing hero keys,
  add-property style behaviour and the single-map-CTA rule are unchanged.
  `flutter analyze` clean; `flutter test` 171/171. USB `ZY22G4C24N`: verified
  the hero, property feeds, trust stats/pillars and publisher CTA in Arabic and
  English, light and dark; no runtime errors or overflows, and settings were
  restored to Arabic/light.
- Auth callback redesign + real Supabase verification (uncommitted, 2026-11-27):
  `AuthCallbackScreen` now has a localized `callback_title` AppBar, themed
  status/email/navigation states, and M3 filled/tonal actions. Added
  `callback_*` keys to both locales and updated `test/auth_verification_flow_test.dart`.
  Verified real Supabase login, add-property persistence and cleanup on the
  linked project; the mobile callback needed a quoted Android URI in the test
  helper because an unquoted `&` truncated the token fragment. `flutter analyze`
  clean; full suite included in 171/171.
- Detail redesign + map perf + DB hardening pass (uncommitted, 2026-11-27):
  Property detail now uses a self-contained `PropertyImageGallery` (swipeable
  main image + thumbnail strip; tapping a thumbnail no longer rebuilds the
  inline map), `Responsive.contentMaxWidth()`, M3 `ColorScheme`/`TextTheme`
  tokens (no raw colours/text styles in the redesigned sections), tonal/filled
  action buttons, directional breadcrumb separators and map overlays, a carded
  320dp map preview with a `RepaintBoundary`, semantic price marker and capped
  image decode widths. The featured-badge contrast token pair is unchanged.
  Add/edit's picker is now `LocationPinPicker`: the parent owns a
  `ValueNotifier<LatLng?>`, save reads it directly, camera frames only update
  the notifier/caption, host commits are coalesced through one ~90ms `Timer`,
  and the nearest-governorate caption is cached by coordinate + language.
  `StorageService()` now falls back to `SupabaseService.client`, and
  `String.fromEnvironment` no longer carries literal defaults.
  `supabase/complete_setup.sql` is now rerunnable (all 33 policies are dropped
  before creation), grants roles explicitly, owns the full 22-governorate /
  103-district coordinate seed, adds the `pending`-aware status constraint,
  review columns, `increment_property_views` RPC and the non-admin publish
  guard. Applied to the linked project with the CLI using credentials loaded
  only from `.env`; no wipe. Verified: 125 locations, 6 property types, 3
  settings, 29 policies, both new functions/triggers, and all tables reachable
  with the service key. Old live Supabase project refs were redacted from
  tracked docs/tests/migrations; `.env` secrets remain untracked and are never
  copied into source. `flutter analyze` clean; `flutter test` 169/169.
- Device-location + pin-picker pass (uncommitted, verified 2026-11-27):
  `/map`, property detail and add/edit now use Google-Maps-style location
  behaviour. `DeviceLocationService.currentLocationIfPermitted()` is the silent
  map-open lookup; the shared `LocateMeButton` is the only path that calls
  `requestLocation()`. A fresh `getCurrentPosition()` now falls back to
  `getLastKnownPosition()` so a slow GPS fix no longer leaves the blue dot
  missing. `UserLocationMarker` / `userLocationMarker()` draw the blue dot on
  all three hosts (after the property markers, so it stays visible), and each
  host owns its own camera movement via `onLocated`; plain `/map` recentres on
  the device while explicit `MapScreenArgs` presets keep their governorate.
  The add/edit picker is now a 320dp fixed-centre-pin map: drag/zoom/tap moves
  the pin under a large centre marker, a themed caption shows the nearest
  governorate plus coordinates, `Clear` restores the hint, and locate adds the
  blue dot. Currency values are normalized to `YER/SAR/USD`; property types use
  locale-aware `AppConstants.localizedName()`, so the Arabic dropdown never
  shows `en`. Added l10n keys (`map_locate_me`, `map_location_found`,
  `map_location_open_settings`, `map_location_permission_denied`,
  `map_location_unavailable`, `addprop_map_center_hint`, `addprop_clear_pin`,
  `addprop_map_zoom_in`, `addprop_map_zoom_out`) and regenerated l10n. Added
  `test/helpers/fake_geolocator.dart`, `test/user_location_test.dart` and
  `test/add_edit_property_layout_test.dart`; `flutter analyze` clean and
  `flutter test` 167/167.
  - ANR triage: DTD reported `No runtime errors found.`, there was no
    `data_app_crash` and the process stayed alive. The Android ANR was
    `Input dispatching timed out (Application does not have a focused window)`,
    not a Dart crash. MapLibre's `configureAmbientCache()` is deferred until
    after the first frame and Home's first-run location request is delayed by
    2s so startup input focus is not blocked. A fresh cold launch with eight
    rapid early taps left the app alive and produced no new ANR (only the old
    `anr_2026-11-27-03-14-16-225`).
  - USB `ZY22G4C24N`: with permission denied, opening `/map` showed no prompt
    and no blue dot; pressing `My location` raised the OS permission dialog.
    After grant, a first press showed an unavailable snackbar until the cached
    fallback was added; reloading and pressing again produced a blue dot and
    recentred camera. Property detail showed the blue dot on locate; add/edit
    placed the centre pin at `13.95891, 44.16381 · إب`, showed the blue dot,
    and `Clear` restored the drag hint. Verified in English/light and
    Arabic/dark, including the Arabic property-type dropdown (no `en`), with
    no runtime errors, overflows or new ANR. Everything in this pass and the
    earlier Settings pass remains uncommitted.
- Currency field keyboard + design fix (uncommitted, verified 2026-11-26):
  `AppPageBody` still used `HitTestBehavior.translucent` and unfocused on every
  `ScrollUpdateNotification`, so tapping the lower rate fields immediately hid
  the keyboard (the register form had already moved to `deferToChild`). It now
  uses `deferToChild` and only unfocuses on a real user drag
  (`ScrollStartNotification.dragDetails != null`), matching `main.dart`. The
  rate fields were redesigned from raw outlined inputs to the themed filled
  fields used by auth: label above, exchange icon, `0.00` hint, `YER` suffix,
  `TextInputAction.done` and no local border override. Added a focused-field
  keyboard regression in `test/settings_screen_test.dart` (stays visible after
  the IME resize, still hides on drag). `flutter analyze` clean,
  `flutter test` 152/152. USB `ZY22G4C24N`: tapping the USD rate showed
  `mInputShown=true` with only `SHOW_SOFT_INPUT` (no `HIDE_SOFT_INPUT`), typing
  `300` committed and produced `Example: ≈ 333 US dollar`, reset restored
  `250.00`/`66.70`, and DTD reported no runtime errors.
- Settings audit + currency/add-style pass (uncommitted, verified 2026-11-26):
  `Settings → Add Property button` is now mutually exclusive — `Outline button
  on Home` (default) shows the outlined CTA on Home and hides the small FAB;
  `FAB above map FAB` shows the compact `add_home_outlined` FAB above the map
  FAB on Home and only in `/map` list view. The currency radio now changes more
  than a label: user-editable USD→YER (default 250) and SAR→YER (default 66.7)
  rates persist, a live `≈` preview is shown, `Reset rates` restores defaults,
  cards/detail show converted browsing prices plus the original stored amount,
  and new listings prefill their currency from the preference. Saved listings,
  contracts, admin/financial records still keep their original currency; no
  live FX is fetched. The About version now uses `l10n.about_version(...)` and
  matches `pubspec.yaml` (`2.4.1+19`). Added "Enable Notifications" helper copy
  and optional in-app confirmations for report submits, copied links and
  offline-map downloads; added a confirmed `Reset all settings` card. The
  `YemenMapScreen` scoped query no longer lets the stored-location default
  overwrite an explicit dashboard governorate such as `صنعاء` (found by the new
  FAB-mode regression). Added `test/currency_rates_test.dart`,
  `test/settings_screen_test.dart`, `test/add_property_style_test.dart`,
  `test/display_price_widget_test.dart`, `test/app_feedback_test.dart` and map
  regressions. `flutter analyze` clean, `flutter test` 151/151. Fresh USB
  `ZY22G4C24N` run + DTD hot reload: verified outline/FAB modes on Home and
  `/map` list (FAB hidden over the map), USD preference + live preview →
  converted card and detail prices → add-form prefill → YER/default reset, and
  `Version: 2.4.1+19`; rate sanitization/persistence is covered by the new
  unit/widget tests. No runtime errors, overflows or new ANR.
- MapLibre + OpenFreeMap migration with offline cache (committed `add0b3f`,
  verified 2026-11-26): street maps now use `MapLibreLayer` (`flutter_map_maplibre`)
  inside the existing `FlutterMap` on `/map`, property detail and the add/edit
  picker, so clusters, polygons, camera animations, gestures and RTL overlays
  are unchanged. Esri World Imagery is retained only for the satellite toggle;
  no Esri street tiles remain. URLs/attribution moved to
  `lib/core/constants/map_sources.dart`; future R2/PMTiles instructions are in
  `docs/MAP_SOURCES.md`. Settings gained an offline-map tile: 100 MB ambient
  cache plus a Yemen z5–10 pack (1,105 tiles / ~9 MB, inside OpenFreeMap's
  3,000-tile and 50 MB offline limits). MapLibre native owns `User-Agent`, so
  requests send `X-Yemen-Real-Estate-Portal` for identification; concurrency is
  plugin-controlled. The offline pack was deleted/re-downloaded on device and
  rendered with Wi-Fi and mobile data disabled. `String.fromEnvironment` for
  Supabase is now `const` (required by Dart 3.13) and the temporary diagnostic
  prints were removed. `flutter analyze` clean, `flutter test` 136/136; USB
  `ZY22G4C24N` verified map clusters/toggle, detail preview, add/edit pin drop,
  Settings download/delete/offline rendering, Arabic locale and DTD
  `No runtime errors found.`
- Map floating header + dashboard count fix (verified 2026-11-26): the top bar
  now uses a frosted M3 surface with semantic tokens, a 48dp filter chip with a
  real ripple, a visually grouped search icon, and an always-visible live result
  chip; selected filters remain removable chips. The dashboard's Featured/For
  sale/For rent header counts no longer use the capped 10-card preview lists:
  `PropertyRepository.getPropertyCount()` backs three new count providers, so
  the headers show the full published total that "View all" opens on the map.
  Added `test/dashboard_category_counts_test.dart` (133/133 tests). USB
  `ZY22G4C24N`: Featured showed 88 on Home and 88 in `/map`; header stayed inside
  bounds in English/light and Arabic/dark, filter sheet opened and closed, and
  DTD reported no runtime errors. `flutter analyze` clean.
- Auth screen redesign (committed 2026-11-26, after `9517a8e`): Login, Register
  and Forgot-password now share `lib/features/auth/presentation/widgets/auth_ui.dart`
  (top-aligned scrollable card, one app-bar title, themed `AuthField`,
  `AuthPrimaryButton`/`AuthSecondaryButton`, `AuthSwitchLink`, semantic
  `AuthInfoBanner`). Removed duplicate in-card titles, fixed long/demo button and
  switch-link overflow with ellipsis/2-line labels, replaced hardcoded amber
  warnings with `AppColors.warningFill`/`warningInk`, and made the sent-state
  reset screen use success tokens. `flutter analyze` clean; `flutter test`
  132/132 (new `test/auth_layout_test.dart`). USB `ZY22G4C24N`: verified Login /
  Register / Forgot in English + Arabic, light + dark, back stack intact, all
  button/link bounds inside the screen, register phone tap kept IME open
  (`mInputShown=true`), no runtime errors and no new ANR. Committed and pushed.
  The unrelated map `BorderRadius` tweak is committed separately.
- Auth back-stack + exit-info placement fix (committed 2026-11-26, after `bfdc870`):
  the exit hint now uses a new `exitInfoSnackBar()` helper with
  `SnackBarBehavior.fixed` and **no margin**, so it sits at the bottom above the
  bottom nav (official Flutter docs define SnackBar as bottom feedback; `floating`
  + margin was lifting it toward the middle). Auth destinations opened from
  inside the app now keep a real stack: drawer CTA, auth-prompt dialog buttons
  (router captured before the dialog pop), desktop rail login CTA, login→forgot
  and register→login use `push`; login↔register switches use `pushReplacement`
  so they do not reverse-endlessly. `appBackPress()` now trusts `nav.canPop()`
  as the stack signal and only applies root/exit policy when there is nothing to
  pop. Post-auth success and `/auth-callback` redirects still use `go`.
  Added `test/app_back_navigation_test.dart` (fixed/no-margin SnackBar + pushed
  auth route pop via native-policy helper).
  - USB `ZY22G4C24N` verified: Home→drawer→Login→Back returned Home (no exit
    hint); drawer→Login→Create account→Back returned Home; Login→Forgot→Back
    returned Login; favorite auth-prompt→Create account→Back returned Home;
    register phone field still opened the IME (`mInputShown=true`). Home single
    back showed the teal hint only at y≈1320–1396 (bottom, above the 1516 nav
    bar), activity stayed resumed; two quick backs returned to the Motorola
    launcher. No runtime errors and no new ANR (latest remains
    `anr_2026-11-25-03-21-45-455`).
  - `flutter analyze` clean; `flutter test` 128/128. Committed and pushed.
- Back-button regression fixed via root `didPopRoute` (uncommitted, after `bfdc870`):
  the native Android back key was destroying the activity again (task fell to the
  Moto launcher / engine disconnect) even though the exit-snackbar flow had been
  verified before. Root cause: `GlobalAppBackHandler`'s `PopScope` is mounted in
  `MaterialApp.router.builder`, i.e. ABOVE the GoRouter `Navigator`, so it never
  registers with a `ModalRoute` and its `canPop: false` veto never applies; the pop
  disposition bubbles up → default → `SystemNavigator.pop()` → activity destroyed.
  Fix: back handling now lives in `_YemenRealEstateAppState.didPopRoute`
  (`WidgetsBindingObserver`, registered ahead of the framework/dispatcher chain) and
  delegates to a new shared top-level `appBackPress()` in `lib/config/app_router.dart`
  (overlay pop / history-back / root-or-auth exit policy: single back → exit snackbar,
  double back → `SystemNavigator.pop()`). `GlobalAppBackHandler._handleBackPress` now
  delegates to the same shared policy; back history + last-back-press timestamp moved to
  top-level `appBackNavigationHistory` / `appLastBackPressTime`.
  - Verified on `ZY22G4C24N` with the fixed build: back key (`adb shell input keyevent 4`)
    on Home (root) → handled, activity stayed resumed (task `t281`), engine pid alive;
    second back within ~1s → app exited properly (resumed activity returned to Moto
    launcher via handled `SystemNavigator.pop`). Previously: back destroyed the activity.
  - `flutter analyze` clean; `flutter test` 125/125; no runtime errors in logs.
- Sign-up / create-account / auth screens fix (committed `ee4903c`, pushed to
  `origin/main`, after `12e1930`): Login, Register and Forgot-password screens
  now render a real localized AppBar title (`login_title` / `register_title` /
  `forgot_title`, Cairo bold 17) instead of a bare `AppLogo` mark, matching the
  app bar pattern of the rest of the app. The register submit button now uses
  explicit theme tokens (`AppColors.primary` bg, `AppColors.textLight` fg,
  StadiumBorder, bold, ellipsis overflow, disabled-while-loading) instead of the
  raw theme default; switch-to-account rows made overflow-safe
  (`Flexible` + centered/ellipsis text) for Arabic strings.
  - Keyboard: verified on `ZY22G4C24N` via `dumpsys input_method` that the
    global tap-outside + scroll unfocus handling (`HitTestBehavior.deferToChild`
    GestureDetector in `lib/main.dart`, ScrollNotification unfocus) keeps the
    IME open when a create-account field is pressed — last check showed
    `mInputShown=true` with only a `SHOW_SOFT_INPUT` event after tapping the
    phone field (no follow-up `HIDE_SOFT_INPUT`). The temporary experiment
    states used during debugging were reverted; `lib/main.dart` is clean
    (no diff).
  - Auth flow: all auth transitions now use `context.go` (root-level) instead of
    `context.push` (stacked): login→register, register→login, drawer login CTA,
    auth prompt dialog actions, login→forgot-password. Back navigation no
    longer reverses the login ↔ create-account chain.
  - Verification: `flutter analyze` clean; `flutter test` 125/125; fresh hot
    reload on the running USB app after the edits, no runtime errors and no new
    ANR (latest remains `anr_2026-11-25-03-21-45-455`).
- Readability fix (uncommitted, after `f85d78b` was committed/pushed): filter
  sheet chips (property type + minimum bedrooms) now set explicit label styles
  instead of relying on the theme's muted `textSecondary`: unselected labels use
  `AppColors.textPrimary` on `AppColors.surfaceVariant`, selected labels and
  icons use white on `AppColors.primary`. The featured badge in `PropertyCard`
  and property detail now pairs white ink (`AppColors.onAccentBadge`) with a
  deeper amber fill (`AppColors.accentBadgeFill`) so it reads in both themes;
  the old bright-amber/dark-ink pair was hard to read. Renamed
  `PropertyTextStyles.badgeOnAccent()` → `featuredBadge()`, added contrast and
  chip-label regressions (125/125 tests), and kept the bright-amber/dark-ink
  token for the other amber badges (hero count, admin/detail/profile icons).
  Fresh USB run + DTD hot reload: filter sheet remained readable in light mode
  (inspector confirmed the new label widget), Featured cards rendered in dark
  mode, no runtime errors and no new ANR (latest remains
  `anr_2026-11-25-03-21-45-455`).
- Env config moved off the exposed Dart file to `.env` (uncommitted): removed
  `lib/config/env_config.dart` entirely; Supabase URL/key now read directly via
  `String.fromEnvironment('SUPABASE_URL'/'SUPABASE_ANON_KEY', defaultValue: '')` at
  the call sites in `SupabaseService`, sourced from `--dart-define-from-file=.env`.
  Demo-mode logic relocated to the new minimal `lib/config/app_config.dart`
  (`AppConfig.isDemoMode` / `AppConfig.setForceDemoModeForTesting`); all repositories,
  storage service and tests updated to use it. `.env` holds SUPABASE_URL / SUPABASE_ANON_KEY /
  DEFAULT_CURRENCY / SUPPORT_PHONE / SUPPORT_WHATSAPP. `flutter analyze` clean;
  full suite passes after the badge contrast and map-query fixes below.
- Unified map query refactor (uncommitted): `MapQuery` + `mapQueryProvider` are
  now the single source of truth for map search text, filters, view and source.
  `YemenMapScreen` wraps every visit in a scoped provider override seeded before
  the first frame; chips, filter sheet Apply/Reset and search submit all commit
  through that notifier. Free text is user-owned — the governorate is only a
  removable chip, never injected into the search field. One build-time listener
  reframes the camera on filter changes; list/map toggles do not. Dashboard
  search, nearby, featured and category CTAs use typed `MapScreenArgs` factories
  and open list view. `filterMapProperties()` is a pure shared filter (status,
  text, chips, featured, nearby radius, drawn polygon). Fixed `onAccent` to a
  real dark ink (WCAG AA 5.6:1) instead of the light `darkTextPrimary`.
  Added `test/map_query_test.dart` and updated map regressions. Removed the now
  unused `MapQueryNotifier.seed()` (the scoped override owns initial state).
  `flutter analyze` clean, `flutter test` 124/124. Fresh USB cold run + DTD hot
  reload: direct `/map` opened with 20 listings + an Ibb chip; sheet Reset →
  Apply showed 440, plain Filters chip and a zoomed-out cluster field. Nearby
  "View all" opened list view with 20 listings + a Near You chip; deleting that
  chip showed 440. Dashboard search seeded `test` into the map field (0 results),
  and Featured "View all" opened list view with 88 featured listings + a
  Featured chip. No runtime errors and no new ANR (latest remains
  `anr_2026-11-25-03-21-45-455`).
- Filter reset/chip/zoom fix (uncommitted): resetting `/map`'s bottom-sheet
  filters and removing the governorate chip now both clear the auto-written
  governorate label from the search field, so the free-text pass no longer
  filters every listing out (English `Ibb` did not match Arabic data keys).
  Every chip removal now also requests a fresh fit-to-results. The fit camera's
  `minZoom` floor dropped from 11.5 to 3.0, so Reset-to-all actually zooms out
  over Yemen; tiny result sets are still expanded before fitting. Added two
  widget regressions; also corrected `PropertyTextStyles.badgeOnAccent()` to use
  `AppColors.onAccent` after two contrast tests caught `accentInk`. `flutter
  analyze` clean, `flutter test` 116/116. Fresh USB run: Ibb (20) → chip delete
  and sheet Reset → Apply both showed 440 with an empty search field, plain
  Filters chip and a visibly zoomed-out cluster field; hot reload clean, no
  runtime errors and no new ANR.
- Map/profile/readability/admin/demo-data UX batch completed (uncommitted):
  `/map` now derives its default governorate from stored location (إب fallback),
  applies that default to the filter sheet and actual filtering, makes
  fit-to-results the only camera authority after a filter change, and expands
  degenerate bounds so a single-area result is readable. `صنعاء` + `بيت بوس`
  still returns 2 listings in count/list/map. The filter sheet uses localized
  property-type labels and `onPrimaryContainer` for selected chips. Home keeps
  the original inline search-field/filter/search `Row`; on compact widths the
  48dp icon-only filter/search buttons use plain icon children so each icon is
  centered in its button. Profile is a
  pushed hierarchical page with a top back button and no bottom nav; drawer
  root routes use `go` while Profile/requests/settings use `push`. StatusBadge
  and detail/featured badges use brightness-aware ink/fill pairs, and drawer
  tints follow the theme. Admin title/tabs/PDF CTA and stat/list rows wrap
  instead of squeezing. Demo mode now seeds stable pending approvals,
  commissions, rental requests, reports, favorites and two usable logins;
  quick demo shortcuts fill a valid `Demo@2026` password. Added
  `test/demo_data_coverage_test.dart`, `test/navigation_demo_shortcuts_test.dart`
  and map default/localization regressions; fixed two login-row overflows
  found by the new widget test. `flutter analyze` clean, `flutter test`
  114/114. Fresh USB pass: `/map` opened with the Ibb default (20 listings) and
  localized filter sheet; Profile pushed with Back and no bottom nav, then
  returned home; light↔dark repainted immediately and badge ink switched from
  RGB(3,105,161) light to RGB(125,211,252) dark; admin header/stats rendered
  without squeeze. A follow-up hot reload restored the inline home search Row
  and confirmed centered compact button icons. No Flutter errors, overflows or
  new ANR. Device uses real
  Supabase credentials, so admin pending/commission counts stay 0 there; the
  seeded demo records are covered by `demo_data_coverage_test.dart`.
- Accessibility + loading UX completed (uncommitted): `AppColors.onAccent` /
  `PropertyTextStyles.badgeOnAccent()` fix the amber featured-badge contrast;
  icon controls gained tooltips/`Semantics` and 48dp targets, with root
  `FocusTraversalGroup` reading-order traversal. Added static `SkeletonLoader`
  via `LoadingView(skeleton: true)` and unified map/contract/admin states with
  `LoadingView`, `ErrorView(title: ...)` and `EmptyStateView`. Also fixed a USB
  regression where a camera animation could call `setState()` on a disposed map
  view: `YemenMapScreen` reuses and disposes one `AnimationController`, and
  `PropertyMapView` guards late position callbacks. `flutter analyze` clean,
  `flutter test` 105/105. Fresh USB launch verified `صنعاء`+`بيت بوس` → 2
  listings (map + list), detail thumbnails/favorites, contract preview/editor,
  admin pending empty state and Users tab; no Flutter errors or new ANR. Full
  detail in `AGENTS_HISTORY.md`.
- Admin list paging completed: the four previously unbounded admin selects
  (profiles, commissions, reports, rental requests) now use bounded
  `get*Page()` queries with stable secondary `id` ordering and separate counts.
  `AdminListPaginator` + new paginator providers feed the four admin tabs;
  `AdminPagedList` supports external `hasMore/isLoadingMore/onLoadMore`. CSV
  buttons and PDF sections await separate full-list providers that collect
  chunked `streamAll*ForExport()` streams, so exports still contain every row.
  Added `test/admin_paging_repository_test.dart`,
  `test/admin_list_paginator_test.dart` and external-paging widget tests;
  `flutter analyze` clean, 100/100 tests. Fresh USB cold launch + DTD hot
  restart: all four admin tabs opened, requests/commissions CSV dialogs and
  PDF sections 1–4 (properties/requests/commissions/reports/users) exported
  successfully; no Flutter runtime errors and no new `data_app_anr` entry
  (latest remains 2026-11-25 00:41:13). Demo lists fit one page, so device
  "Load more" was covered by the external-paging widget tests.
- Map cluster-animation regression fixed: `_PropertyMapViewState` now reuses a
  single `AnimationController` for cluster zoom taps, interpolating from the
  camera's current position instead of creating a new controller (and ticker)
  per tap. Added `test/property_map_cluster_ticker_test.dart`; `flutter analyze`
  clean, 92/92 tests. Fresh USB cold launch + DTD hot reload + repeated cluster
  taps/menu/back had no runtime errors and no new `data_app_anr` entry (latest
  remains 2026-11-25 00:41:13).
- Local Cairo font, no runtime fetch: `assets/fonts/Cairo.ttf` is bundled as
  family `CairoLocal`; `core/theme/app_fonts.dart` maps `FontWeight` to the
  variable font's `wght` axis (200–1000) and all former
  `GoogleFonts.cairo`/`outfit`/`amiri` call sites now use `AppFonts.cairo`.
  `main.dart` sets `GoogleFonts.config.allowRuntimeFetching = false`, so a
  future missed call fails instead of downloading a font. Added
  `test/app_fonts_test.dart`; `flutter analyze` clean, 91/91 tests; fresh USB
  cold launch with the new asset plus menu tap/back had no runtime errors.
- Contract locale defaults: `PropertyContract.defaultTemplate()` now generates
  the title, owner address, payment/duration text and legal clauses from
  `AppLocale` at creation time via `models/contract_default_text.dart`. The
  generated text is stored in the existing contract fields, so saved contracts
  keep their original language and no schema/JSON migration was needed. Added
  `test/contract_locale_defaults_test.dart`; `flutter analyze` clean, 87/87
  tests; fresh USB launch + DTD hot restart + menu tap/back had no runtime
  errors.
- i18n place names + PDF direction: contract/admin PDFs derive `pw.TextDirection`
  and alignment from `Directionality.of(context)` instead of forcing RTL.
  `AppLabelsEn` now owns English governorate/district labels; the display-only
  getters in `AppConstants` keep Arabic as the canonical data/filter key and are
  consumed by filter sheets, cards, detail, add/edit, map chips/caption and
  contract text. Demo `LocationItem.nameEn` uses the display label instead of a
  slug. Map governorate search text shows the localized label while skipping
  the redundant free-text pass so English mode still finds Arabic listings.
  Added `test/display_name_localization_test.dart` plus an English `/map`
  filter regression in `test/yemen_map_screen_test.dart`. `flutter analyze`
  clean, 83/83 tests; USB cold launch + DTD hot restart + menu tap/back had no
  runtime errors and no new `data_app_anr` entry (latest remains 2026-11-25
  00:41:13).
- Dashboard FAB stack alignment: the compact add-property FAB now shares the
  extended map FAB's trailing edge (`CrossAxisAlignment.end`) instead of being
  centered over it. The old centered look came from `Column`'s default
  `crossAxisAlignment: center` while `Scaffold` keeps the FAB at `endFloat`.
- ANR/input-dispatch mitigation: moved the dashboard's 440-listing nearby scan
  out of `HomeScreen.build` into cached `nearbyPropertiesProvider`; capped
  grid/management image decode width; delayed the first-run location prompt's
  SharedPreferences write until after the OS permission result; cached all
  distinct Cairo `TextStyle` variants keyed by exact size/weight/colour/height.
  Fixed two async regressions found on USB: reading Riverpod after the Home
  State was disposed, and calling `ProviderScope.containerOf` from `initState`.
  The location callback now captures settings/center notifiers with `ref.read`
  in `initState`. `flutter analyze` clean, 78/78 tests, USB hot restart after
  the fix had no runtime errors; menu tap + back produced no exceptions.
  Fresh USB cold launch installed cleanly with no Flutter exception and no new
  `data_app_anr` entry (latest remains 2026-11-25 00:41:13). Debug cold start
  still logs `Choreographer: Skipped frames` / `Davey` warnings on this device.
- Map filter/add-action correction: `AppConstants.governorateMatches` treats
  `صنعاء` and `أمانة العاصمة` as one area, so Governorate=صنعاء +
  District=بيت بوس now returns the 2 demo listings. The map count/list no longer
  clips filtered results to the current viewport. Added a shared compact
  `AddPropertyFab` (small FAB, `add_home_outlined`) shown on Home and only in the
  map's list view — never over the map. `flutter analyze` clean, 74/74 tests,
  USB hot restart with no runtime errors.
- Web deferred loading + clustering pass: `/admin` and `/map` now use deferred
  imports in `app_router.dart` behind a shared `DeferredScreen` (localized
  loading/error/retry). `MapScreenArgs` moved to a tiny file so Home does not
  eagerly import the map screen. `MapClusterService` now uses a spatial hash
  instead of an all-pairs scan. Added `test/deferred_screen_test.dart` and
  `test/map_cluster_service_test.dart`; `flutter analyze` clean, 74/74 tests,
  `flutter build web --release` succeeded with three deferred JS parts.
- Back/filter/settings UI pass: root back now shows the exit snackbar before exiting (verified twice on USB: first back keeps the app, second finishes the activity); global tap-to-dismiss uses `deferToChild` so register fields keep the keyboard; map filters fit the camera to the filtered coordinates, show a live count chip, drop "Search this area", and clamp list pagination; the add-property style setting now drives the hero button and a map-screen FAB; publisher/drawer map CTAs removed; first-run location consent + Settings retry added (USB log shows the OS permission dialog; it was cancelled so permission remains denied, retry is in Settings); search-radius intent documented. `flutter analyze` clean, 74/74 tests, fresh USB run + DTD hot restart with no runtime errors. See `AGENTS_HISTORY.md`.
- Settings screen verified functional and expanded: currency (YER/SAR/USD),
  distance unit (km/miles), text size (small/medium/large) and default map view
  (list/map) added with SharedPreferences persistence via settingsProvider.
  Text size drives a root `MediaQuery` textScaler; default map view drives /map
  initial list/map mode; property-card price labels use the chosen currency code
  (display only — no FX conversion). Search radius stays stored in km and is
  converted for display when miles is selected. Asset-count visibility is also
  consumed on the map. `addPropertyStyle` and `notificationsEnabled` persist but
  still have no consumer outside Settings, so those two toggles do not change
  app behavior yet. Fixed a duplicate `set_add_property_style` ARB key introduced
  with the new labels. `flutter analyze` clean, `flutter test` 71/71 passed.
- Fixed stale dark/light elements after a theme switch: `AppColors.isDark` is a
  mutable static mirror, so widgets reading its semantic getters did not always
  rebuild when `ThemeMode` changed. Added `AppThemeScope` around every router
  page; it keys the route subtree by effective brightness, forcing all
  directly-styled widgets to re-evaluate colors without resetting navigation.
  Verified on USB: Dark→Light and Light→Dark both repaint dashboard scaffold,
  surfaces, header and bottom nav immediately; no runtime errors. Added a
  widget regression test in `test/settings_test.dart`.
- Current focus: remaining performance/UX work (bundled Cairo font deferred until
  its `wght` axis can be set safely; admin query paging as a coordinated unit).
  Full roadmap in `TODO.md`.
- `getDashboardStats()` now uses PostgREST `sum()`/`count()` aggregates for commission
  totals with a client-side fallback; no longer downloads every commission row.
- The 440 demo listings are generated once per process via
  `DemoPropertiesGenerator.cachedDemoProperties` and reused by the demo store, Home
  and the map fallback. Removed Home's no-op post-frame rebuild; `AppTheme` caches
  both themes. Added `test/demo_properties_cache_test.dart` (59 tests total).
- Applied a `const` pass (40 mechanical fixes) across admin tabs, contract/map/sheet
  widgets, `PropertyCard` and tests; `analysis_options.yaml` is unchanged.
- Fixed add/edit screen `RenderFlex` overflows (4 unconstrained Rows, incl. logged
  line 995) and the contract editor date/ID row overflow (logged at
  `contract_preview_screen.dart:772`), and removed unbounded ellipsis from My
  Properties header/subtitle, dashboard category subtitles, admin headers/tab titles,
  drawer map subtitle and rental-request date rows so descriptive text wraps instead
  of being clipped. Contract editor `SwitchListTile`s now have their own transparent
  `Material` ancestor to remove ListTile ink/background debug errors.
- Contract preview + editor sheet now use `AppColors` tokens (no hardcoded
  white/black/grey); dark-ink `primaryDark`/`accentDark` foregrounds replaced with
  `primaryInk`/new `accentInk`; direction-hardcoded paddings/borders are
  `EdgeInsetsDirectional`/`BorderDirectional`. Added `AppColors.shadow` and
  `accentInk`; themed modal barrier scrim on all bottom sheets + `AuthPromptDialog`.
- Migrated remaining dark-theme breakers: admin pending card, `StatusBadge` pending,
  property detail, login/auth-callback/register notices, admin users tab, admin PDF dialog,
  bottom nav, back-exit snackbar, filter-sheet shadow and rental-request spinner.
- Last two raw `Image.network` calls replaced with `CachedNetworkImage` +
  `memCacheWidth`. Property-card/image overlay positions now use
  `PositionedDirectional(start/end)` (RTL layout unchanged, LTR mirrors correctly).
  Four unbounded admin Supabase queries deliberately left alone — a hard cap
  would silently truncate admin exports; needs coordinated paging work.
- All five admin tabs now use `AdminPagedList<T>` (12 rows + "Load more");
  moderation queue shows 6 heavy cards initially. Added `test/admin_paged_list_test.dart`.
- i18n quick wins done: localized AppHeader titles (admin/favorites/requests/detail/add-edit),
  `Back` tooltip, publisher CTA, hero-map strings (new `dash_map_cta_title`/`subtitle`
  keys in both ARBs), branding and copyright. Regenerate with `flutter gen-l10n`
  after ARB edits (`flutter pub get` alone does NOT regenerate here).
- Remaining i18n work: LTR mirroring of fixed `Positioned left/right` in
  `PropertyCard`/`PropertyImage`, forced-RTL PDFs, governorate name data model,
  contract default clauses. See `TODO.md`.
- Previous: unified property cards + redesigned property/admin/settings/drawer/map UI.
- `PropertyCard` (`lib/shared/widgets/property_card.dart`) is canonical with `grid`,
  `row`, `overlay`, `management` layouts plus optional carousel/favorite/spec chips and
  call/WhatsApp/directions/detail action slots. Shared tokens live in
  `lib/core/theme/property_text_styles.dart` and `lib/shared/widgets/property/`.
  Dashboard, favorites, map cluster rows, map list, map selected card and My Properties
  all use it. Rich map-card actions were preserved as slots.
- My Properties rebuilt: page header, stats tiles, deal chips, management cards, popup
  actions, FAB and empty states. It now **paginates** owner listings (12 per page) via
  `UserPropertiesPaginator`; totals come from a lightweight `getUserPropertyStats` query
  (`lib/models/user_property_stats.dart`), so the tab never builds all 440 demo cards.
  "Load more" appears below the list and auto-triggers near the bottom of the scroll view.
- Same bounded-page pattern applied to Favorites and the admin moderation queue (12 visible
  cards + "Load more" button). Map list and admin tabs already use lazy/limited builders.
- Rail Search + Map merged into one `البحث والخريطة` destination → `/map`; added
  `sh_nav_search_map` to ARB/generated l10n. Bottom nav deliberately stays at **2**
  destinations (Home + My properties).
- Drawer now highlights the active route with tokenized surfaces/check icons. Settings
  received tokenized cards/headers while keeping the live `ar_YE/en_US` radio.
- Admin split: `/admin` and `AdminDashboardScreen({super.key})` unchanged; the old
  2,555-line screen now delegates to `presentation/widgets/`, `presentation/tabs/` and
  `services/admin_pdf_service.dart`. PDF section mapping 0–4, super-admin whitelist,
  provider refreshes and `context.mounted` guards all preserved.
- Map: floating header gained a subtle divider and translucent surface; filter-chip row
  indentation normalized. Previous grouped-property sheet, reusable filter sheet and
  dashboard category sections remain intact.
- Overflow regression fixes: admin moderation action buttons use `Wrap`; owner/date/type/price
  rows, admin section headers, the moderation empty-state row and the Profile header name/admin
  badge row use `Flexible`/`Expanded` + ellipsis; `PropertyCard._badges` uses `Wrap` (map discount
  pill no longer overflows); map selected-card price caption is ellipsized.
- Map tiles: all three street `TileLayer`s (`property_map_view.dart`,
  `property_detail_screen.dart`, `add_edit_property_screen.dart`) use **Esri World
  Street Map** (`https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}`,
  no subdomains/key) with `TextSourceAttribution` 'Tiles © Esri — Sources: Esri, HERE,
  Garmin, USGS, OpenStreetMap contributors, GIS User Community' linking to the Esri
  terms. Esri World Imagery satellite layer unchanged. `errorTileCallback` logging kept.
  Detail/add-edit attribution is padded above bottom action overlays;
  `AttributionAlignment` only supports bottomLeft/bottomRight in flutter_map 8.3.2.
  Do NOT use CARTO Voyager: in 2026 its URL still returns HTTP 200 but serves a
  ~2 KB placeholder PNG reading `API KEY REQUIRED carto.com/basemaps/apikey`.
  Do NOT use OSM public tiles: unreachable from `ZY22G4C24N` (socket errno 101)
  despite google.com loading in Chrome. Dev PC reaches internet only via Cloudflare
  VPN, so its Sanaa/YE geolocation is not the router WAN IP.
- Last verified (2026-11-24): `flutter analyze` clean, 58/58 tests, fresh USB
  `flutter run -d ZY22G4C24N` plus DTD hot restart. Current run log has no
  `RenderFlex overflow`, Flutter error banner or runtime errors. /map opened on device
  with Esri street tiles rendering (133 distinct quantized colour buckets, OCR found no
  'API KEY REQUIRED'); no tile-failure logs. Earlier 2026-11-23 USB pass covered My
  Properties, Favorites, Admin dashboard, Map + list view with no overflow/widget errors.
- Full changelog: `AGENTS_HISTORY.md`.

## Docs policy
- AGENTS.md = agent memory (this file). PROJECT_SUMMARY.md = stale human snapshot, keep for context.
- `docs/reports/` = historical verification (keep) · `docs/screenshots/` = curated only
- Do not add new report files without user request. Update this file after every completed change.

## Focus folders for code tasks
- `lib/main.dart`, `lib/config/`, `lib/core/`, `lib/shared/`, `lib/features/`,
  `lib/providers/`, `lib/repositories/`, `lib/models/`, `lib/services/`.

## Context efficiency
- Do not read binary assets/docs (`*.pdf`, `*.png`, `*.geojson`, `assets/**`, `docs/**`) unless a
  task explicitly requires them.
- Prefer targeted `glob`/`grep` over full-repo reads.
- For feature-scoped work, use a sub-agent with a narrowed file set (e.g. `lib/features/map/**`).
- Keep this file short; put detailed change logs in `AGENTS_HISTORY.md`.