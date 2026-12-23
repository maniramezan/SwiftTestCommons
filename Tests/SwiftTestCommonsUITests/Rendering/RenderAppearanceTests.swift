#if canImport(SwiftUI)
    import SwiftUI
    import Testing
    import SwiftTestCommonsUI

    extension RenderingTests {
        @MainActor
        struct RenderAppearanceTests {
            /// Fills itself with blue when an environment value matches, and with red otherwise.
            private struct EnvironmentProbe<Value: Equatable>: View {
                @Environment private var value: Value
                private let expected: Value

                init(_ keyPath: KeyPath<EnvironmentValues, Value>, expected: Value) {
                    _value = Environment(keyPath)
                    self.expected = expected
                }

                var body: some View {
                    value == expected ? Color(red: 0, green: 0, blue: 1) : Color(red: 1, green: 0, blue: 0)
                }
            }

            private let size = CGSize(width: 4, height: 4)

            @Test func `an appearance created without arguments overrides nothing`() {
                let appearance = RenderAppearance()
                #expect(appearance.colorScheme == nil)
                #expect(appearance.colorSchemeContrast == nil)
                #expect(appearance.layoutDirection == nil)
                #expect(appearance.dynamicTypeSize == nil)
                #expect(appearance.legibilityWeight == nil)
                #expect(appearance.locale == nil)
                #expect(appearance.horizontalSizeClass == nil)
                #expect(appearance.verticalSizeClass == nil)
            }

            // Each value is checked with both of its settings, so a default cannot pass for an override.
            @Test func `every appearance override reaches the environment of the rendered view`() throws {
                for scheme in [ColorScheme.light, .dark] {
                    try expect(\.colorScheme, scheme, with: RenderAppearance(colorScheme: scheme))
                }
                for contrast in [ColorSchemeContrast.standard, .increased] {
                    try expect(\.colorSchemeContrast, contrast, with: RenderAppearance(colorSchemeContrast: contrast))
                }
                for direction in [LayoutDirection.leftToRight, .rightToLeft] {
                    try expect(\.layoutDirection, direction, with: RenderAppearance(layoutDirection: direction))
                }
                for typeSize in [DynamicTypeSize.xSmall, .accessibility3] {
                    try expect(\.dynamicTypeSize, typeSize, with: RenderAppearance(dynamicTypeSize: typeSize))
                }
                for weight in [LegibilityWeight.regular, .bold] {
                    try expect(\.legibilityWeight, weight, with: RenderAppearance(legibilityWeight: weight))
                }
                for locale in [Locale(identifier: "de_DE"), Locale(identifier: "ja_JP")] {
                    try expect(\.locale, locale, with: RenderAppearance(locale: locale))
                }
                for sizeClass in [UserInterfaceSizeClass.compact, .regular] {
                    try expect(\.horizontalSizeClass, sizeClass, with: RenderAppearance(horizontalSizeClass: sizeClass))
                    try expect(\.verticalSizeClass, sizeClass, with: RenderAppearance(verticalSizeClass: sizeClass))
                }
            }

            @Test func `environment modifiers inside the content win over the appearance`() throws {
                let probe = EnvironmentProbe(\.layoutDirection, expected: .leftToRight)
                    .environment(\.layoutDirection, .leftToRight)
                let frame = try ViewRendering.renderedFrame(
                    rendering: probe, size: size, appearance: RenderAppearance(layoutDirection: .rightToLeft))
                #expect(Array(frame.pixelData.prefix(4)) == [0, 0, 255, 255])
            }

            #if HOSTING_APPKIT
                @Test func `the hosting view takes its color scheme and layout direction from the appearance`() {
                    let cases: [(ColorScheme, NSAppearance.Name)] = [(.light, .aqua), (.dark, .darkAqua)]
                    for (scheme, name) in cases {
                        withHostedView(Color.red, size: size, appearance: RenderAppearance(colorScheme: scheme)) {
                            #expect($0.view.appearance?.name == name)
                        }
                    }
                    withHostedView(Color.red, size: size) { #expect($0.view.appearance == nil) }
                    for direction in [LayoutDirection.leftToRight, .rightToLeft] {
                        withHostedView(
                            Color.red, size: size, appearance: RenderAppearance(layoutDirection: direction)
                        ) {
                            #expect(
                                ($0.view.userInterfaceLayoutDirection == .rightToLeft) == (direction == .rightToLeft))
                        }
                    }
                }
            #endif

            /// Checks an environment value in an offscreen render and, where tests can host, a hosted one.
            private func expect<Value: Equatable>(
                _ keyPath: KeyPath<EnvironmentValues, Value>, _ expected: Value, with appearance: RenderAppearance,
                sourceLocation: SourceLocation = #_sourceLocation
            ) throws {
                let probe = EnvironmentProbe(keyPath, expected: expected)
                let offscreen = try ViewRendering.renderedFrame(rendering: probe, size: size, appearance: appearance)
                #expect(
                    Array(offscreen.pixelData.prefix(4)) == [0, 0, 255, 255], "offscreen",
                    sourceLocation: sourceLocation)
                #if HOSTING_APPKIT
                    // Displays convert colors, so compare the dominant channel instead of exact bytes.
                    let hosted = try withHostedView(probe, size: size, scale: 1, appearance: appearance) {
                        try $0.render()
                    }
                    #expect(hosted.pixelData[2] > hosted.pixelData[0], "hosted", sourceLocation: sourceLocation)
                #endif
            }
        }
    }
#endif
