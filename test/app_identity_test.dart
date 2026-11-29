import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:yemen_real_estate_portal/core/constants/app_identity.dart';

void main() {
  test('exposes the canonical public identity', () {
    expect(AppIdentity.nameEn, 'Estate Portal');
    expect(AppIdentity.nameAr, 'البوابة العقارية');
    expect(AppIdentity.androidApplicationId, 'net.alomory.estateportal');
    expect(AppIdentity.iosBundleId, 'net.alomory.estateportal');
    expect(AppIdentity.webHost, 'alomory.net');
    expect(AppIdentity.webOrigin, 'https://alomory.net');
    expect(AppIdentity.nameFor(const Locale('ar')), AppIdentity.nameAr);
    expect(AppIdentity.nameFor(const Locale('en')), AppIdentity.nameEn);
  });

  test('native and web files stay aligned with the canonical identity', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(
      gradle,
      contains('namespace = "${AppIdentity.androidApplicationId}"'),
    );
    expect(
      gradle,
      contains('applicationId = "${AppIdentity.androidApplicationId}"'),
    );

    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:label="@string/app_name"'));
    expect(
      File('android/app/src/main/res/values/strings.xml').readAsStringSync(),
      contains(AppIdentity.nameEn),
    );
    expect(
      File('android/app/src/main/res/values-ar/strings.xml').readAsStringSync(),
      contains(AppIdentity.nameAr),
    );

    final pbxproj = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    expect(
      pbxproj,
      contains('PRODUCT_BUNDLE_IDENTIFIER = ${AppIdentity.iosBundleId};'),
    );
    expect(pbxproj, isNot(contains('com.yemenreal')));
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      contains(AppIdentity.nameEn),
    );
    expect(
      File('ios/Runner/ar.lproj/InfoPlist.strings').readAsStringSync(),
      contains(AppIdentity.nameAr),
    );

    final webIndex = File('web/index.html').readAsStringSync();
    expect(webIndex, contains(AppIdentity.nameEn));
    expect(webIndex, contains(AppIdentity.nameAr));
    expect(
      File('web/manifest.json').readAsStringSync(),
      contains(AppIdentity.nameAr),
    );
  });

  test('old display names are gone from app and web sources', () {
    final sources = <File>[
      ...Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')),
      ...Directory('web')
          .listSync(recursive: true)
          .whereType<File>()
          .where(
            (file) =>
                file.path.endsWith('.html') || file.path.endsWith('.json'),
          ),
    ];

    for (final source in sources) {
      final text = source.readAsStringSync();
      expect(
        text,
        isNot(contains('Yemen Real Estate Portal')),
        reason: 'Old English name remains in ${source.path}',
      );
      expect(
        text,
        isNot(contains('بوابة اليمن العقارية')),
        reason: 'Old Arabic name remains in ${source.path}',
      );
    }
  });
}
