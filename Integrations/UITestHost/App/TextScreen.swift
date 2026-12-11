import SwiftUI

/// Plain text fields, one with prefilled text and one with a placeholder and a Search return key,
/// and a Done button that ends editing.
struct TextScreen: View {
    private enum Field {
        case name
        case search
    }

    @State private var name = "Ali\u{200C}رضا"
    @State private var empty = ""
    @FocusState private var focused: Field?

    var body: some View {
        Form {
            TextField("Name", text: $name)
                .accessibilityIdentifier("name")
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .focused($focused, equals: .name)
            TextField("Search", text: $empty)
                .accessibilityIdentifier("search")
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .focused($focused, equals: .search)
            Button("Done") { focused = nil }
                .accessibilityIdentifier("done")
        }
    }
}
