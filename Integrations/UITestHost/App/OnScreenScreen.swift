import SwiftUI

/// Elements inside, partly inside, and outside the screen and the containers that hold them.
struct OnScreenScreen: View {
    @State private var bannerShown = false
    @State private var sheetShown = false

    var body: some View {
        VStack(spacing: 16) {
            Button("Show banner") {
                Task {
                    try? await Task.sleep(for: .milliseconds(600))
                    bannerShown = true
                }
            }
            .accessibilityIdentifier("show-banner")
            // Exists from the start, beyond the leading edge of the screen.
            Text("Banner")
                .accessibilityIdentifier("banner")
                .offset(x: bannerShown ? 0 : -1000)
            Button("Show sheet") { sheetShown = true }
                .accessibilityIdentifier("show-sheet")
            // 100 points tall with rows of 40: row 2 is cut, and rows 3 to 10 lie below the scroll
            // view but still well inside the screen.
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(0..<40) { index in
                        Text("Row \(index)")
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .accessibilityIdentifier("row-\(index)")
                    }
                    Text("Twin").accessibilityIdentifier("twin")
                }
            }
            .frame(height: 100)
            .accessibilityIdentifier("rows")
            Text("Twin").accessibilityIdentifier("twin")
            LayeredBox()
                .frame(width: 200, height: 40)
            Spacer()
        }
        .sheet(isPresented: $sheetShown) {
            VStack {
                Text("Sheet").accessibilityIdentifier("sheet")
                // Looks like the first row behind the sheet, at another place.
                Text("Row 0").accessibilityIdentifier("row-0")
            }
        }
    }

    /// A UIKit container that does not clip. It holds a plain container and a text under an opaque
    /// cover, a text drawn below its bounds, and an element without a size.
    private struct LayeredBox: UIViewRepresentable {
        func makeUIView(context: Context) -> UIView {
            let box = UIView()
            box.accessibilityIdentifier = "box"
            let panel = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 40))
            panel.accessibilityIdentifier = "panel"
            panel.addSubview(label("covered", CGRect(x: 0, y: 0, width: 200, height: 20)))
            box.addSubview(panel)
            let cover = UIButton(frame: panel.frame)
            cover.backgroundColor = .gray
            cover.accessibilityIdentifier = "cover"
            box.addSubview(cover)
            box.addSubview(label("overflowing", CGRect(x: 0, y: 60, width: 200, height: 20)))
            let empty = label("empty", CGRect(x: 10, y: 10, width: 80, height: 20))
            empty.accessibilityFrame = CGRect(x: 100, y: 500, width: 0, height: 0)
            box.addSubview(empty)
            return box
        }

        func updateUIView(_ uiView: UIView, context: Context) {}

        private func label(_ identifier: String, _ frame: CGRect) -> UILabel {
            let label = UILabel(frame: frame)
            label.text = identifier.capitalized
            label.accessibilityIdentifier = identifier
            return label
        }
    }
}
