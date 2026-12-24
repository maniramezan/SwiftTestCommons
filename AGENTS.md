# Repository Guidelines

- Make changes on a feature branch and merge through a pull request. Never push directly to `main`, including force pushes or deletions.
- Enable the repository push guard in each checkout with `git config --local core.hooksPath .githooks`.
- Swift 6 language mode, swift-tools 6.2, minimum iOS 18 / macOS 15 / tvOS 18 / visionOS 2 / watchOS 11.
- `SwiftTestCommons` must stay free of XCTest, Swift Testing, and SwiftUI imports so other tools can ship it.
  Anything that imports a testing framework belongs in a separate product.
- Helpers are generic: no app, calendar, or design-system identifiers. Pass app-specific details in as parameters.
- Swift Testing (`@Test`) for this package's own tests. Comments go on their own line above the code.
- Name Swift Testing tests with raw identifiers that describe the behavior and its condition, such as
  ``@Test func `lookups follow the root after its symlink is retargeted`()``. XCTest methods keep camelCase names
  with the `test` prefix.
- One type per file, named after the type; nested types stay with their parent. Tests mirror this:
  one `<Type>Tests.swift` per type under test. Free functions live in a file named for the feature.
- `swift build`, `swift test --enable-code-coverage`, `python3 Scripts/check-coverage.py --diff-base origin/main`,
  `swift format lint --strict --recursive Package.swift Sources Tests Integrations`, and `python3 Scripts/build-documentation.py`
  before every PR. The documentation check fails on any public API without documentation, parameter and return
  docs, or a place under a heading in a `## Topics` block. It builds the archives for iOS and macOS, and
  type-checks every Swift example in the README and the DocC guides.
- `swift test` only compiles the `XCUIElement` side of `SwiftTestCommonsXCUI`. After changing that product or
  `Integrations/UITestHost`, run the `UITestHost` scheme on several simulators in parallel; the README has the
  command. Add a fixture screen and a UI test for each new helper. CI fails when one of these tests is skipped.
  The scheme also runs `UITestHostUnitTests`, the hosted `SwiftTestCommonsUI` tests that need a host application, so
  run it after changing window hosting too. After editing `project.yml`, run `xcodegen generate` and commit the
  project.
- CI fails when a target drops below its coverage floor or changed lines are under 90% covered.
  Raise floors in `Scripts/check-coverage.py` as coverage improves; never lower them to pass a PR.
  Extract XCUIElement-free logic from `SwiftTestCommonsXCUI` into internal functions so it can be unit tested.
- Documentation comments:
  - Give every public symbol a summary, and `- Parameter`, `- Returns`, and `- Throws` where they apply. Add
    `- Precondition:` wherever an argument can trap.
  - State platform limits in a sentence, such as "Available on watchOS and visionOS."
  - Link symbols with double backticks. Use single backticks for symbols of other modules and for API that does
    not exist on iOS, because the reference archive is built for iOS.
  - List a type's members in its `## Topics` block, always under `###` headings. Members added to XCTest types
    are listed in the matching extension file of the `SwiftTestCommonsXCUI` catalog.
- Platform limits: when a declaration compiles on a platform but cannot work there, mark it
  `@available(<platform>, unavailable, message:)` so callers see the reason. Leave it out with `#if` only when it
  cannot compile, for example because the framework or type is missing.
- Use the compilation conditions that `Package.swift` defines instead of spelling out platform lists:

  | Condition | Defined on |
  |---|---|
  | `HOSTING` | Platforms with windows: all Apple platforms except watchOS |
  | `HOSTING_APPKIT` | macOS |
  | `HOSTING_UIKIT` | iOS, Mac Catalyst, tvOS, visionOS |
  | `XCUI_AUTOMATION` | All Apple platforms |
  | `XCUI_GESTURES` | All Apple platforms except tvOS |
  | `XCUI_SOFTWARE_KEYBOARD` | iOS, Mac Catalyst, visionOS |

  They are defined for `SwiftTestCommonsUI`, `SwiftTestCommonsXCUI`, and their unit tests only, not for `UITestHost`.
- Prefer readability for `if` and `guard` bodies: short, obvious early exits may stay on one line
  (for example, `guard let self else { return }`). Use multiline bodies for complex conditions,
  error construction, or meaningful work. This is a review guideline, not a strict lint rule.
  Use Apple’s official `swift format` tool.
- Conventional Commits. Never add a `Co-Authored-By` trailer. Never add a `CHANGELOG.md`.

## Consumer guidance

For work in a consuming app, use the [SwiftTestCommons integration skill](skills/swifttestcommons/SKILL.md) to select test products and isolate asynchronous fixtures.
