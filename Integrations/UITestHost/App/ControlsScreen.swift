import SwiftUI

/// A switch, a slider, and a picker wheel, each with its state as text.
struct ControlsScreen: View {
    @State private var isOn = false
    @State private var level = 0.1
    @State private var size = "Small"

    var body: some View {
        Form {
            Toggle("Alerts", isOn: $isOn)
                .accessibilityIdentifier("alerts")
            Slider(value: $level)
                .accessibilityIdentifier("level")
            Picker("Size", selection: $size) {
                ForEach(["Small", "Medium", "Large"], id: \.self) { Text($0) }
            }
            .pickerStyle(.wheel)
            Text("Size: \(size)")
                .accessibilityIdentifier("size")
        }
    }
}
