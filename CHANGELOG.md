# Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.2.0] - 2026-12-20

### Added

- iOS `get`, `set` and `remove` in the Keychain, readable after the first unlock and kept on this device only.
  Items left by a previous install are deleted on the first launch. Swift Package Manager and CocoaPods.

## [0.1.0] - 2026-12-20

### Added

- Android `get`, `set` and `remove`, encrypted with AES-256-GCM using an Android Keystore key, stored outside
  backups, with no plaintext fallback.
