import SwiftUI

/// A list that counts how often it was refreshed.
struct RefreshScreen: View {
    @State private var refreshes = 0

    var body: some View {
        List {
            Text("Refreshes: \(refreshes)")
                .accessibilityIdentifier("refreshes")
            ForEach(0..<40) { index in
                Text("Entry \(index)").accessibilityIdentifier("entry-\(index)")
            }
        }
        .accessibilityIdentifier("entries")
        .refreshable { refreshes += 1 }
    }
}
