import SwiftUI

/// Plain text fields, one with prefilled text and one with a placeholder and a Search return key,
/// a secure field, a field whose identifier its leading image shares, as a search bar's magnifier
/// does, and a Done button that ends editing.
struct TextScreen: View {
    private enum Field {
        case name
        case search
        case password
    }

    @State private var name = "e\u{301}a\u{200C}b"
    @State private var empty = ""
    @State private var password = "initial"
    @State private var query = ""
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
            SecureField("Password", text: $password)
                .accessibilityIdentifier("password")
                .focused($focused, equals: .password)
            HStack {
                Image(systemName: "magnifyingglass")
                    .accessibilityLabel("Query icon")
                    .accessibilityIdentifier("query")
                TextField("Query", text: $query)
                    .accessibilityIdentifier("query")
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
            Button("Done") { focused = nil }
                .accessibilityIdentifier("done")
        }
    }
}
