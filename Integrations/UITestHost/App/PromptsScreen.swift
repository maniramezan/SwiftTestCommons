import Contacts
import SwiftUI

/// Alerts for the system-prompt helpers: one titled like a password prompt shortly after a tap, an
/// app-owned one the helpers must leave alone, and the system's own request for contacts.
struct PromptsScreen: View {
    @State private var passwordPromptShown = false
    @State private var discardPromptShown = false
    @State private var status = "Status: idle"

    var body: some View {
        VStack(spacing: 16) {
            Button("Sign in") {
                Task {
                    try? await Task.sleep(for: .milliseconds(800))
                    passwordPromptShown = true
                }
            }
            .accessibilityIdentifier("sign-in")
            Button("Discard") { discardPromptShown = true }
                .accessibilityIdentifier("discard")
            Button("Contacts") {
                Task {
                    let granted = (try? await CNContactStore().requestAccess(for: .contacts)) ?? false
                    status = granted ? "Status: contacts allowed" : "Status: contacts denied"
                }
            }
            .accessibilityIdentifier("contacts")
            Button("Continue") {}
                .accessibilityIdentifier("continue")
            Text(status)
                .accessibilityIdentifier("status")
        }
        .alert("Save Password?", isPresented: $passwordPromptShown) {
            Button("Not Now", role: .cancel) { status = "Status: not saved" }
            Button("Save") { status = "Status: saved" }
        }
        .alert("Discard draft?", isPresented: $discardPromptShown) {
            Button("Cancel", role: .cancel) { status = "Status: kept" }
        }
    }
}
