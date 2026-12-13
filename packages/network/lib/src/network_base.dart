import 'dart:io';

///
/// Ignores certificates in developermode for limited set of domains
/// Simplifies development in corporate self signed environment
/// Configures the emulator or simulator proxy if passed proxy port.
/// Assumes there is a proxy running locally if proxy port provided
/// Proxy only used for mobile devices. We assume browser is already configured.
///
class DevelopmentHttpConfig extends HttpOverrides {
  /// Accepts bad certificates from any of [certExclusionDomains] and their
  /// subdomains. When [proxyPort] is given, Android emulators and iOS
  /// simulators send requests through a proxy on that port.
  new({
    required this.certExclusionDomains,
    this.iosProxyHost = '127.0.0.1',
    this.androidProxyHost = '10.0.2.2',
    this.proxyPort,
  });

  /// Proxy used for android
  /// Defaults to the 10.0.2.x network
  String androidProxyHost;

  /// Proxy used for IOS because it uses the host network. defaults to 127.0.0.1
  /// Android has its own network
  String iosProxyHost;

  /// Domains whose certificates are not checked.
  ///
  /// `mydomain.com` covers `mydomain.com` and `api.mydomain.com`, but not
  /// `notmydomain.com`. Matching ignores case.
  List<String> certExclusionDomains;

  /// proxyPort != null means setup the proxy if isAndroid or isIOS
  int? proxyPort;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final exclusion = super.createHttpClient(context);

    // ignore self signed certs in these domains
    exclusion.badCertificateCallback = (cert, host, port) =>
        isExcludedHost(host);

    if (proxyPort != null) {
      if (Platform.isAndroid) {
        exclusion.findProxy = (url) => 'PROXY $androidProxyHost:$proxyPort';
      }
      if (Platform.isIOS) {
        exclusion.findProxy = (url) => 'PROXY $iosProxyHost:$proxyPort';
      }
    }
    return exclusion;
  }

  /// Whether [host] is one of [certExclusionDomains] or a subdomain of one.
  bool isExcludedHost(String host) {
    final name = host.toLowerCase();
    return certExclusionDomains.any((domain) {
      final excluded = domain.toLowerCase();
      return excluded.isNotEmpty &&
          (name == excluded || name.endsWith('.$excluded'));
    });
  }
}
