# Isolating temporary storage

Give each parallel test its own directory and preferences suite, and clean both up.

## Overview

### Use a scratch directory

``withTemporaryDirectory(prefix:_:)`` creates an empty, uniquely named directory beneath the
system temporary directory and removes it when the closure returns or throws. An asynchronous
form runs in the caller's isolation. Pass a `prefix` such as the test name to make
directories easy to identify while debugging.

```swift
import Foundation
import Testing
import SwiftTestCommons

@Test func filesSurviveARoundTrip() throws {
    try withTemporaryDirectory(prefix: "RoundTrip") { directory in
        let file = try directory.write("example", named: "nested/payload.txt")
        #expect(try String(contentsOf: file, encoding: .utf8) == "example")
    }
}
```

``TemporaryDirectory/write(_:named:)-(String,_)`` and its `Data` form create parent folders,
replace an existing file, and return its URL. Names that would leave the directory are rejected.

Finish all asynchronous work that uses the directory inside the closure. If the closure succeeds
but the directory cannot be removed, the scoped form throws the removal error, so leaked files do
not go unnoticed. If both fail, you see the error from the closure.

### Manage the lifetime yourself

Create a ``TemporaryDirectory`` directly when its lifetime does not fit one closure, such as a
directory shared by a whole suite, and call ``TemporaryDirectory/remove()`` when it ends. Copies
share one directory and do not coordinate concurrent cleanup. Removal deletes all contents,
tolerates an already missing directory, and throws other file-system errors.

### Isolate preferences writes

``withTemporaryUserDefaults(values:_:)`` creates a unique persistent suite, stores the values
you supply, and clears the suite afterward. Inject ``TemporaryUserDefaults/defaults`` instead of
changing `UserDefaults.standard`. The ``TemporaryUserDefaults/suiteName`` can reopen the same
suite to test persistence across client instances.

```swift
import Foundation
import Testing
import SwiftTestCommons

@Test func preferencesPersistAcrossInstances() throws {
    try withTemporaryUserDefaults(values: ["launchCount": 3]) { preferences in
        preferences.defaults.set(true, forKey: "enabled")
        let reopened = try #require(UserDefaults(suiteName: preferences.suiteName))
        #expect(reopened.bool(forKey: "enabled"))
        #expect(reopened.integer(forKey: "launchCount") == 3)
    }
}
```

Seed values must be property-list values; anything else throws
``TemporaryUserDefaults/CreationError/unsupportedValue(key:)``. When the code under test opens a
suite by a fixed name, take that suite over with ``TemporaryUserDefaults/init(suiteName:values:)``.
It erases what the suite held, so never pass a name whose contents matter.

``TemporaryUserDefaults/remove()`` clears the owned persistent domain and is safe
to repeat. It does not clear registered defaults, global defaults, other suites,
or the standard suite. Reads still use Foundation's normal search domains;
choose test keys carefully if other code registers fallback values.

Copies refer to the same preferences instance and suite. The type is not `Sendable`, so create
separate values for independently running tests. A value you create directly is not cleared on
deinitialization, and later writes can populate a cleared suite again.
