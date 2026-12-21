import SwiftUI

/// A row of items whose order follows the forced layout direction.
struct RowScreen: View {
    var body: some View {
        HStack(spacing: 12) {
            ForEach(1...4, id: \.self) { item in
                Text("\(item)")
                    .frame(width: 44, height: 44)
                    .accessibilityIdentifier("item-\(item)")
            }
        }
    }
}
