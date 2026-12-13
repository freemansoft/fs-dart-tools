import 'dart:convert';
import 'dart:io';

import 'package:network/network.dart';
import 'package:test/test.dart';

/// Runs against a local HTTPS server using the self-signed certificate in
/// test/fixtures, so no internet access is needed.
void main() {
  late HttpServer server;
  late Uri url;

  setUpAll(() async {
    final context = SecurityContext()
      ..useCertificateChain('test/fixtures/self_signed.crt')
      ..usePrivateKey('test/fixtures/self_signed.key');
    server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      context,
    );
    server.listen((request) async {
      request.response.write('hello');
      await request.response.close();
    });
    url = Uri.https('localhost:${server.port}', '/');
  });

  tearDownAll(() => server.close(force: true));

  /// GETs [url] with [overrides] installed, returning the body.
  Future<String> get(HttpOverrides? overrides) {
    Future<String> fetch() async {
      final client = HttpClient();
      try {
        final response = await (await client.getUrl(url)).close();
        return await response.transform(utf8.decoder).join();
      } finally {
        client.close(force: true);
      }
    }

    return overrides == null
        ? fetch()
        : HttpOverrides.runWithHttpOverrides(fetch, overrides);
  }

  test('a self-signed certificate is rejected by default', () {
    expect(get(null), throwsA(isA<HandshakeException>()));
  });

  test('accepts a self-signed certificate from an excluded domain', () async {
    final config = DevelopmentHttpConfig(certExclusionDomains: ['localhost']);
    expect(await get(config), 'hello');
  });

  test('still rejects certificates from other domains', () {
    final config = DevelopmentHttpConfig(certExclusionDomains: ['example.com']);
    expect(get(config), throwsA(isA<HandshakeException>()));
  });

  test('rejects a host that only ends with the same letters', () {
    // 'localhost' ends with 'host' but is not in the domain 'host'.
    final config = DevelopmentHttpConfig(certExclusionDomains: ['host']);
    expect(get(config), throwsA(isA<HandshakeException>()));
  });

  group('isExcludedHost', () {
    final config = DevelopmentHttpConfig(
      certExclusionDomains: ['mydomain.com', 'Dev.Example.ORG', ''],
    );

    test('matches the domain itself and its subdomains', () {
      expect(config.isExcludedHost('mydomain.com'), isTrue);
      expect(config.isExcludedHost('api.mydomain.com'), isTrue);
      expect(config.isExcludedHost('a.b.mydomain.com'), isTrue);
    });

    test('does not match other domains sharing a suffix', () {
      expect(config.isExcludedHost('notmydomain.com'), isFalse);
      expect(config.isExcludedHost('mydomain.com.evil.net'), isFalse);
      expect(config.isExcludedHost('com'), isFalse);
    });

    test('ignores case', () {
      expect(config.isExcludedHost('API.MyDomain.com'), isTrue);
      expect(config.isExcludedHost('dev.example.org'), isTrue);
    });

    test('an empty domain excludes nothing', () {
      expect(config.isExcludedHost('anything.net'), isFalse);
    });
  });

  test('ignores proxyPort on platforms other than Android and iOS', () async {
    // Nothing listens on this port, so a proxied request would fail.
    final config = DevelopmentHttpConfig(
      certExclusionDomains: ['localhost'],
      proxyPort: 1,
    );
    expect(await get(config), 'hello');
  }, testOn: '!android && !ios');
}
