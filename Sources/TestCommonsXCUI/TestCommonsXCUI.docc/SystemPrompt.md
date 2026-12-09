# ``TestCommonsXCUI/SystemPrompt``

A system prompt that can cover the app under test, and how to answer it harmlessly.

## Overview

Pass prompts to ``waitForExistence(_:timeout:answering:lookFirst:named:file:line:)``,
``waitForHittability(_:timeout:answering:lookFirst:named:file:line:)`` or
``waitForAbsence(_:timeout:answering:lookFirst:named:file:line:)``, or to
``waitAnsweringSystemPrompts(_:timeout:lookFirst:until:)`` for any other condition.
A prompt is looked for in the app under test and in its owner while the owner runs. The app
under test is `XCUIApplication()`, which needs the UI test target's Target Application; name
another app with ``appearing(in:)``.

tvOS has no taps, so ``savePassword`` and the button-label initializer are unavailable there;
describe a tvOS prompt with ``init(name:ownerBundleIdentifier:answer:)``.

## Topics

### Known prompts

- ``savePassword``

### Describing a prompt

- ``init(name:ownerBundleIdentifier:titlePrefixes:buttonLabels:)``
- ``init(name:ownerBundleIdentifier:answer:)``
- ``appearing(in:)``
- ``name``
- ``ownerBundleIdentifier``
