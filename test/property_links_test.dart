import 'package:flutter_test/flutter_test.dart';
import 'package:yemen_real_estate_portal/core/constants/app_identity.dart';
import 'package:yemen_real_estate_portal/core/utils/property_links.dart';

void main() {
  test('builds custom-scheme property links on iOS', () {
    expect(propertyAppUri('abc').toString(), 'yemenreal://property/abc');
    expect(
      propertyShareUrl('abc', platform: PropertyLinkPlatform.ios),
      'yemenreal://property/abc',
    );
  });

  test('builds HTTPS property links on Android', () {
    expect(
      propertyShareUrl('abc', platform: PropertyLinkPlatform.android),
      '${AppIdentity.webOrigin}/property/abc',
    );
  });

  test('builds web property links from an explicit origin', () {
    expect(propertyPath('a/b'), '/property/a%2Fb');
    expect(
      propertyShareUrl(
        'a b',
        webOrigin: 'https://example.com/app/',
        platform: PropertyLinkPlatform.web,
      ),
      'https://example.com/property/a%20b',
    );
  });

  test('falls back to the custom scheme for an invalid web origin', () {
    expect(
      propertyShareUrl(
        'abc',
        webOrigin: 'not a url',
        platform: PropertyLinkPlatform.android,
      ),
      'yemenreal://property/abc',
    );
  });

  test('parses custom-scheme and canonical web property links', () {
    expect(propertyIdFromLink(Uri.parse('yemenreal://property/abc')), 'abc');
    expect(propertyIdFromLink(Uri.parse('yemenreal:///property/abc')), 'abc');
    expect(
      propertyIdFromLink(Uri.parse('https://alomory.net/property/abc')),
      'abc',
    );
    expect(
      propertyIdFromLink(
        Uri.parse('https://example.com/property/abc?ref=share'),
        allowedWebHosts: {'example.com'},
      ),
      'abc',
    );
    expect(
      propertyIdFromLink(Uri.parse('yemenreal://property/?id=abc')),
      'abc',
    );
  });

  test('ignores auth callbacks and unrelated links', () {
    expect(
      propertyIdFromLink(
        Uri.parse('yemenreal://login-callback#access_token=token'),
      ),
      isNull,
    );
    expect(propertyIdFromLink(Uri.parse('https://example.com/about')), isNull);
    expect(
      propertyIdFromLink(Uri.parse('https://evil.example/property/abc')),
      isNull,
    );
    expect(
      propertyIdFromLink(
        Uri.parse('https://evil.example/property/abc'),
        allowedWebHosts: {'example.com'},
      ),
      isNull,
    );
  });
}
