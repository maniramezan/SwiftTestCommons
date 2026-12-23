import SwiftTestCommonsUI
import SwiftUI
import Testing

@MainActor
struct UIConsumerTests {
    @Test func `a target that links only SwiftTestCommonsUI can render a view offscreen`() throws {
        let size = CGSize(width: 4, height: 2)
        let frame = try ViewRendering.renderedFrame(rendering: Color.red, size: size)
        #expect(frame.pixelSize == size)
    }
}
