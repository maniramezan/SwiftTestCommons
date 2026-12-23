# ``SwiftTestCommonsXCUI/XCUIAutomation/XCUIApplication``

The app's launch configuration, lifecycle, keyboard, system prompts, and diagnostics.

## Topics

### Launch configuration

- ``configureLocale(language:locale:)``
- ``configureLayoutDirection(_:)``
- ``configureContentSizeCategory(_:)``
- ``configureTimeZone(_:)``
- ``configureEnvironment(_:)``
- ``resetPermissions(for:)``

### Lifecycle

- ``waitForState(_:timeout:answering:lookFirst:named:file:line:)``
- ``relaunch(timeout:answering:lookFirst:named:file:line:)``
- ``sendToBackground(thenReactivate:timeout:answering:lookFirst:named:file:line:)``

### Keyboard

- ``isKeyboardShown``
- ``waitForKeyboard(timeout:answering:lookFirst:file:line:)``
- ``waitForKeyboardHidden(timeout:answering:lookFirst:file:line:)``
- ``dismissKeyboard(by:timeout:file:line:)``

### System prompts

- ``answerSystemPrompts(_:)``
- ``waitAnsweringSystemPrompts(_:timeout:probeInterval:lookFirst:until:)``

### Diagnostics

- ``attachDiagnostics(named:lifetime:)``
- ``attachDiagnosticsIfFailed(_:named:)``
