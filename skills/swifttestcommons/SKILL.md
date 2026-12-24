---
name: swifttestcommons
description: Use when adding SwiftTestCommons to a Swift test target, choosing deterministic fixtures, testing asynchronous behavior, rendering SwiftUI views, or writing XCUITest interactions.
---

# Integrate SwiftTestCommons

Check the target’s platform, test framework and resolved package version. Read the matching README and the product’s DocC guide before choosing a helper. Releases before 0.10 use the older TestCommons product names. Consult `Sources/SwiftTestCommons/SwiftTestCommons.docc/MigratingBetweenReleases.md` when upgrading.

| Target | Product | Approach |
| --- | --- | --- |
| Logic and networking tests | `SwiftTestCommons` | Isolate state with scoped temporary directories, defaults or stubbed sessions. Script outcomes in request order. |
| SwiftUI rendering tests | `SwiftTestCommonsUI` | Choose offscreen rendering for static content. Use a host application when testing window-dependent behavior on iOS. |
| UI automation | `SwiftTestCommonsXCUI` | Launch with explicit test configuration. Select controls by stable identifiers and wait for meaningful state changes. |

For a retry test, inject the session from `withStubbedURLSession`, script a failure followed by success, and assert the request count as well as the final value. For time-dependent behavior, inject a manual clock and advance it only after the operation has started.

Use `waitUntil` for eventual success and `expectStable` when a condition must remain true throughout an interval. Prefer a synchronization point over a fixed delay. Keep mutable fixtures independent across parallel tests.

Run the affected suite on a supported platform. A successful package build only verifies compilation of UI automation helpers. Exercise the UI journey in the consuming application and report any untested platform or host requirements.
