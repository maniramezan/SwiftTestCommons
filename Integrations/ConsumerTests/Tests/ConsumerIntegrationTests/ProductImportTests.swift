import SwiftTestCommons
import SwiftTestCommonsUI
import SwiftTestCommonsXCUI
import Testing

struct ProductImportTests {
    @Test func `all three products can be imported and used in one target`() {
        let direction: ReadingDirection = .leftToRight
        let appearance = RenderAppearance()
        let reveal: ScrollReveal = .above
        #expect(direction == .leftToRight)
        #expect(appearance.colorScheme == nil)
        #expect(reveal == .above)
    }
}
