import SwiftUI

/// What the app sees of its launch configuration and the device's state.
struct EnvironmentScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage("environment.launches") private var launches = 0

    var body: some View {
        VStack(spacing: 12) {
            Text(TimeZone.current.identifier).accessibilityIdentifier("time-zone")
            Text(Locale.current.identifier).accessibilityIdentifier("locale")
            Text(ProcessInfo.processInfo.environment["FIXTURE_FLAG"] ?? "unset").accessibilityIdentifier("flag")
            Text(colorScheme == .dark ? "dark" : "light").accessibilityIdentifier("appearance")
            Text(dynamicTypeSize.isAccessibilitySize ? "accessibility" : "standard")
                .accessibilityIdentifier("text-size")
            Text("\(launches)").accessibilityIdentifier("launches")
        }
        .onAppear { launches += 1 }
    }
}
