import SwiftUI

/// A box that slides for a second when asked, and one that never rests.
struct MotionScreen: View {
    @State private var moved = false
    @State private var offset: CGFloat = 0

    var body: some View {
        VStack(spacing: 24) {
            Button("Slide") {
                Task {
                    for step in 1...10 {
                        offset = CGFloat(step) * 10
                        try? await Task.sleep(for: .milliseconds(100))
                    }
                    moved = true
                }
            }
            .accessibilityIdentifier("slide")
            Text("Box")
                .frame(width: 60, height: 60)
                .accessibilityIdentifier("box")
                .padding(.leading, offset)
            // The position repeats only after 20 seconds, longer than any wait here, so looks that
            // are slow and evenly spaced cannot keep catching it at the same place.
            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                let tick = Int(context.date.timeIntervalSinceReferenceDate * 10)
                Text("Restless")
                    .accessibilityIdentifier("restless")
                    .padding(.leading, CGFloat(tick % 200))
                    // A fixed width keeps the travel from resizing the stack and moving the box with it.
                    .frame(width: 320, alignment: .leading)
            }
            Text(moved ? "Status: moved" : "Status: still")
                .accessibilityIdentifier("status")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
