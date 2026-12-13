## 2.0.0

- **Breaking:** require Dart 3.14 (bundled with Flutter 3.50.3).
- Update all dependencies to their latest versions, including
  `very_good_analysis` 11.
- Declare constructors with the Dart 3.14 `new` syntax, as the
  `unnecessary_type_name_in_constructor` lint now asks.
- **Breaking:** `certExclusionDomains` now matches whole domains. An entry
  covers that domain and its subdomains, ignoring case, so `mydomain.com` no
  longer also accepts bad certificates from `notmydomain.com`. An empty
  entry used to accept every host and now accepts none.
- Add `DevelopmentHttpConfig.isExcludedHost`, the check used for each
  certificate.
- Tests run against a local HTTPS server and no longer need internet access.

## 1.0.0

- Initial version.
