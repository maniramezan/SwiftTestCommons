# ``SwiftTestCommons``

Reusable geometry, dependency spies, and isolated resources for Swift tests and tools.

## Overview

The core product uses Foundation, conditional CoreGraphics, and Synchronization without importing
XCTest, Swift Testing, or SwiftUI. It can be linked into shipping tools as well as test
targets.

### Requirements

The package needs a Swift 6.2 toolchain and builds in Swift 6 language mode; your own targets may
use another language mode. It supports iOS 18, Mac Catalyst 18, macOS 15, tvOS 18, visionOS 2, and
watchOS 11 or later. This product also supports Linux.

### Related products

- `SwiftTestCommonsXCUI` adds XCTest assertions and UI-test interactions. Link it into UI test targets.
- `SwiftTestCommonsUI` hosts and renders SwiftUI views. Link it into hosted-view test targets.

Both are documented at the [package repository](https://github.com/maniramezan/SwiftTestCommons).
Keep application fixtures, launch settings, database schemas, and snapshot policies in
the owning application; pass only generic values and resource locations to these helpers.

### Timeouts

Every timeout and duration is a `Duration`, measured in real time on a monotonic clock, and must not be
negative. The rules are the same throughout:

- Waits for one test double or coordination type to change default to two seconds.
- Creating a ``StubbedURLSession`` defaults to ten seconds, because a free slot depends on other
  tests finishing.
- Functions that observe your own code, such as ``waitUntil(timeout:pollInterval:isolation:_:)`` and
  ``observeStream(_:maxCount:timeout:until:)``, require a timeout.
- A wait that runs out throws ``ObservationTimeout`` with the last observation. A wait that is
  cancelled throws `CancellationError`.

A wait ends as soon as its condition holds, so a generous timeout costs nothing in a passing test.

## Topics

### Guides

- <doc:CheckingReadingOrder>
- <doc:RecordingDependencyCalls>
- <doc:FakingDependenciesAndTime>
- <doc:ObservingAsynchronousState>
- <doc:LoadingFixtures>
- <doc:IsolatingTemporaryStorage>
- <doc:FindingSnapshotReferences>

### Upgrading

- <doc:MigratingBetweenReleases>

### Frame geometry

- ``ReadingDirection``
- ``ReadingOrder``
- ``FrameGeometry``

### Dependency spies and failure paths

- ``CallRecorder``
- ``TestValueBox``
- ``TestError``

### Scripted dependencies

- ``ScriptedResponder``
- ``ScriptedValues``
- ``ExhaustionPolicy``
- ``ScriptExhausted``

### HTTP stubs

- ``withStubbedURLSession(outcomes:exhaustion:configuration:isolation:_:)``
- ``withStubbedURLSession(routes:unmatched:configuration:isolation:_:)``
- ``withStubbedURLSession(configuration:handler:isolation:_:)``
- ``StubbedURLSession``
- ``StubOutcome``
- ``StubResponse``
- ``StubRoute``

### Clocks

- ``ManualClock``
- ``ImmediateClock``

### Async coordination and observation

- ``AsyncGate``
- ``waitUntil(timeout:pollInterval:isolation:_:)``
- ``waitUntil(on:timeout:pollInterval:isolation:_:)``
- ``waitUntil(timeout:pollInterval:isolation:operation:matching:)``
- ``waitUntil(on:timeout:pollInterval:isolation:operation:matching:)``
- ``ObservationTimeout``
- ``expectStable(for:pollInterval:isolation:_:)``
- ``expectStable(on:for:pollInterval:isolation:_:)``
- ``expectStable(for:pollInterval:isolation:operation:matching:)``
- ``expectStable(on:for:pollInterval:isolation:operation:matching:)``
- ``StabilityViolation``
- ``observeStream(_:maxCount:timeout:until:)``
- ``StreamObservation``

### Fixtures

- ``FixtureDirectory``
- ``jsonRoundTrip(_:encoder:decoder:)``
- ``fixtureEnvironment(base:overrides:)``

### Isolated resources

- ``withTemporaryDirectory(prefix:_:)``
- ``withTemporaryDirectory(prefix:isolation:_:)``
- ``TemporaryDirectory``
- ``withTemporaryUserDefaults(values:_:)``
- ``withTemporaryUserDefaults(values:isolation:_:)``
- ``TemporaryUserDefaults``

### Snapshot integration

- ``SnapshotReferenceDirectory``
