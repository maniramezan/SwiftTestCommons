import SwiftUI

/// Readable text beside text whose contrast an accessibility audit rejects.
struct AuditScreen: View {
    var body: some View {
        VStack(spacing: 40) {
            Text("Readable text")
                .font(.title)
                .accessibilityIdentifier("readable")
            Text("Faint text")
                .font(.title)
                .foregroundStyle(Color(white: 0.85))
                .accessibilityIdentifier("faint")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.white)
        .environment(\.colorScheme, .light)
    }
}
