# ``SwiftTestCommonsXCUI/XCUIAutomation/XCUIElement``

Waits, interactions, and scrolling for one element.

## Topics

### Existence and state

- ``wait(for:timeout:answering:lookFirst:named:file:line:)``
- ``satisfies(_:within:answering:lookFirst:)``
- ``waitToExist(timeout:answering:lookFirst:named:file:line:)``
- ``waitToDisappear(timeout:answering:lookFirst:named:file:line:)``
- ``waitToBeHittable(timeout:answering:lookFirst:named:file:line:)``
- ``waitToBeOnScreen(in:timeout:answering:lookFirst:named:file:line:)``
- ``waitToBeEnabled(timeout:answering:lookFirst:named:file:line:)``
- ``waitToBeSelected(timeout:answering:lookFirst:named:file:line:)``
- ``waitToBeFocused(timeout:answering:lookFirst:named:file:line:)``
- ``waitForAny(_:toBe:timeout:answering:lookFirst:named:file:line:)``
- ``waitForStableFrame(quietPeriod:includingContent:timeout:answering:lookFirst:named:file:line:)``
- ``isSafelyHittable(within:)``

### Labels and values

- ``waitForLabel(_:timeout:answering:lookFirst:named:file:line:)``
- ``waitForValue(_:timeout:answering:lookFirst:named:file:line:)``

### Tapping and controls

- ``tapWhenHittable(timeout:answering:lookFirst:named:file:line:)``
- ``setSwitch(on:timeout:answering:lookFirst:named:file:line:)``
- ``adjustSlider(toNormalizedPosition:tolerance:timeout:answering:lookFirst:named:file:line:)``
- ``selectPickerWheelValue(_:timeout:answering:lookFirst:named:file:line:)``

### Text entry

- ``enterText(_:caretOffset:in:timeout:answering:lookFirst:named:file:line:)``
- ``replaceText(with:caretOffset:in:timeout:answering:lookFirst:named:file:line:)``
- ``clearText(caretOffset:in:timeout:answering:lookFirst:named:file:line:)``
- ``replaceSecureText(with:caretOffset:in:timeout:answering:lookFirst:named:file:line:)``

### Scrolling

- ``scroll(revealing:until:maxAttempts:by:in:)``
- ``scrollToHittable(_:revealing:maxAttempts:by:in:named:file:line:)``
- ``scrollToEdge(_:maxAttempts:in:)``
- ``pullToRefresh(in:)``

### Diagnostics

- ``attachScreenshot(named:lifetime:)``
