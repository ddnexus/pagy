### Changes in 43.8.11

<!-- changes_start -->
- Stop caching unknown I18n locales and match the RFC 4647 language range
  - An unknown locale falls back to "en" without growing the locales cache
  - The locale pattern accepts the 1 letter first subtag of RFC 4647 (e.g. x-mylang)
  - Reported by WillieChu (boy00720) in GHSA-w98v-vjjf-7wjj
<!-- changes_end -->

[CHANGELOG](https://ddnexus.github.io/pagy/changelog)

Upgrading from version 9 or earlier? See the [Upgrade Guide](https://ddnexus.github.io/pagy/guides/upgrade-guide).

<!-- whats_new_start -->
<!-- whats_new_end -->
