import SwiftUI

/// Routes a launch argument to the screen a UI test exercises.
struct FixtureScreen: View {
    let name: String

    var body: some View {
        switch name {
        case "split": SplitScrollScreen()
        case "carousel": CarouselScreen()
        case "states": StatesScreen()
        case "selection": SelectionScreen()
        case "on-screen": OnScreenScreen()
        case "motion": MotionScreen()
        case "controls": ControlsScreen()
        case "text": TextScreen()
        case "row": RowScreen()
        case "refresh": RefreshScreen()
        case "environment": EnvironmentScreen()
        case "audit": AuditScreen()
        case "prompts": PromptsScreen()
        case "sheet-list": SheetListScreen()
        case "sheet-list-accessory": SheetListScreen(showsKeyboardAccessory: true)
        case "bottom-bars": BottomBarsScreen()
        default: Text("Unknown fixture screen").accessibilityIdentifier("unknown")
        }
    }
}
