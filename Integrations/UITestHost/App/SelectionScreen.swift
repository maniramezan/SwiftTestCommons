import SwiftUI

/// Buttons that toggle their own selected state, some selected from the start.
struct SelectionScreen: View {
    @State private var selected: Set<Int> = [0, 1]

    var body: some View {
        VStack(spacing: 16) {
            ForEach(0..<4) { index in
                Button("Option \(index)") { selected.formSymmetricDifference([index]) }
                    .accessibilityIdentifier("option")
                    .accessibilityAddTraits(selected.contains(index) ? .isSelected : [])
            }
        }
    }
}
