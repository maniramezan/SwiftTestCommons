import SwiftUI

/// A list in a sheet, under a navigation bar and with a keyboard up, so a drag that starts on the
/// bar moves the sheet instead of the list. The keyboard can carry a toolbar with a Done button.
struct SheetListScreen: View {
    var showsKeyboardAccessory = false
    @State private var isPresented = true

    var body: some View {
        Text(isPresented ? "Sheet: open" : "Sheet: closed")
            .accessibilityIdentifier("sheet-state")
            .sheet(isPresented: $isPresented) { SheetList(showsKeyboardAccessory: showsKeyboardAccessory) }
    }

    private struct SheetList: View {
        let showsKeyboardAccessory: Bool
        @State private var amount = ""
        @FocusState private var isEditing: Bool

        /// An iPad shows a number pad in a popover that blocks the list, so it gets a docked keyboard.
        private var keyboardType: UIKeyboardType {
            UIDevice.current.userInterfaceIdiom == .pad ? .default : .numberPad
        }

        var body: some View {
            NavigationStack {
                List {
                    TextField("Amount", text: $amount)
                        .accessibilityIdentifier("amount")
                        .keyboardType(keyboardType)
                        .focused($isEditing)
                    ForEach(0..<40) { index in
                        Text("Item \(index)")
                            .accessibilityIdentifier("item-\(index)")
                    }
                }
                .accessibilityIdentifier("items")
                .scrollDismissesKeyboard(.never)
                .navigationTitle("Items")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if showsKeyboardAccessory {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Done") { isEditing = false }
                                .accessibilityIdentifier("accessory-done")
                        }
                    }
                }
            }
        }
    }
}
