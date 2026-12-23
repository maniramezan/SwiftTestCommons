import SwiftUI

/// A list in a sheet, under a navigation bar and with a number pad up, so a drag that starts on the
/// bar moves the sheet instead of the list.
struct SheetListScreen: View {
    @State private var isPresented = true

    var body: some View {
        Text(isPresented ? "Sheet: open" : "Sheet: closed")
            .accessibilityIdentifier("sheet-state")
            .sheet(isPresented: $isPresented) { SheetList() }
    }

    private struct SheetList: View {
        @State private var amount = ""

        var body: some View {
            NavigationStack {
                List {
                    TextField("Amount", text: $amount)
                        .accessibilityIdentifier("amount")
                        .keyboardType(.numberPad)
                    ForEach(0..<40) { index in
                        Text("Item \(index)")
                            .accessibilityIdentifier("item-\(index)")
                    }
                }
                .accessibilityIdentifier("items")
                .scrollDismissesKeyboard(.never)
                .navigationTitle("Items")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
}
