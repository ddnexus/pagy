### Changes in 43.8.14

<!-- changes_start -->
- Ignore the integer params longer than a 64-bit integer
  - An oversized page or limit param falls back to its default, without costing CPU or memory
  - Reported by Zac (7a6163) in GHSA-2jw8-hhc7-wjjv
- Keep the client params out of the url_for options in the Rails page segment override (close #954)
<!-- changes_end -->

[CHANGELOG](https://ddnexus.github.io/pagy/changelog)

Upgrading from version 9 or earlier? See the [Upgrade Guide](https://ddnexus.github.io/pagy/guides/upgrade-guide).

<!-- whats_new_start -->
<!-- whats_new_end -->
