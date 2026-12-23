import SwiftUI

/// A list under a toolbar and a tab bar at the bottom. In landscape together they reach over the
/// place where a drag planned in the list's whole frame would start.
struct BottomBarsScreen: View {
    var body: some View {
        TabView {
            Tab("Entries", systemImage: "list.bullet") {
                NavigationStack {
                    List(0..<40, id: \.self) { index in
                        Text("Entry \(index)").accessibilityIdentifier("entry-\(index)")
                    }
                    .accessibilityIdentifier("entries")
                    .navigationTitle("Entries")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .bottomBar) { Button("Archive") {} }
                    }
                }
            }
            Tab("Settings", systemImage: "gear") { Text("Settings") }
        }
    }
}
