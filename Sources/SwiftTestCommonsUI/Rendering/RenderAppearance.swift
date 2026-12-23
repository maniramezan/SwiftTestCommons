#if canImport(SwiftUI)
    import SwiftUI

    /// Appearance and environment overrides for hosted and offscreen renders.
    ///
    /// The same value works with ``HostedView`` and with the offscreen renderers in
    /// ``ViewRendering``, on every Apple platform. Each override is set in the SwiftUI environment
    /// of the rendered content. A hosted view also passes the overrides on as platform traits, so
    /// controls backed by AppKit or UIKit follow them where the platform has a matching trait.
    ///
    /// `nil` keeps the value the content would have had. An override applies to the root of the
    /// content, so a modifier inside the content still wins.
    ///
    /// ## Topics
    ///
    /// ### Creating an appearance
    /// - ``init(colorScheme:colorSchemeContrast:layoutDirection:dynamicTypeSize:legibilityWeight:locale:horizontalSizeClass:verticalSizeClass:)``
    ///
    /// ### Color
    /// - ``colorScheme``
    /// - ``colorSchemeContrast``
    ///
    /// ### Text and language
    /// - ``dynamicTypeSize``
    /// - ``legibilityWeight``
    /// - ``locale``
    ///
    /// ### Layout
    /// - ``layoutDirection``
    /// - ``horizontalSizeClass``
    /// - ``verticalSizeClass``
    public struct RenderAppearance: Sendable, Equatable {
        /// The light or dark appearance, or nil to keep the system appearance.
        public var colorScheme: ColorScheme?
        /// The contrast between foreground and background colors, or nil to keep the system setting.
        ///
        /// AppKit has no per-view contrast, so on macOS controls backed by AppKit, and dynamic
        /// `NSColor` values, keep the system setting.
        public var colorSchemeContrast: ColorSchemeContrast?
        /// The horizontal layout direction, or nil to keep the system direction.
        public var layoutDirection: LayoutDirection?
        /// The text size, or nil to keep the system size.
        ///
        /// macOS text styles have one size, so there the value reaches the environment, and
        /// `ScaledMetric` or views that read it, without resizing system text styles.
        public var dynamicTypeSize: DynamicTypeSize?
        /// The bold-text setting, or nil to keep the system setting.
        public var legibilityWeight: LegibilityWeight?
        /// The locale for formatting and localized text, or nil to keep the current locale.
        public var locale: Locale?
        /// The horizontal size class, or nil to keep the platform's value.
        public var horizontalSizeClass: UserInterfaceSizeClass?
        /// The vertical size class, or nil to keep the platform's value.
        public var verticalSizeClass: UserInterfaceSizeClass?

        /// Creates appearance overrides; omitted values keep the system setting.
        /// - Parameters:
        ///   - colorScheme: The light or dark appearance.
        ///   - colorSchemeContrast: The contrast between foreground and background colors.
        ///   - layoutDirection: The horizontal layout direction.
        ///   - dynamicTypeSize: The text size.
        ///   - legibilityWeight: The bold-text setting.
        ///   - locale: The locale for formatting and localized text. It does not change
        ///     ``layoutDirection``.
        ///   - horizontalSizeClass: The horizontal size class.
        ///   - verticalSizeClass: The vertical size class.
        public init(
            colorScheme: ColorScheme? = nil, colorSchemeContrast: ColorSchemeContrast? = nil,
            layoutDirection: LayoutDirection? = nil, dynamicTypeSize: DynamicTypeSize? = nil,
            legibilityWeight: LegibilityWeight? = nil, locale: Locale? = nil,
            horizontalSizeClass: UserInterfaceSizeClass? = nil, verticalSizeClass: UserInterfaceSizeClass? = nil
        ) {
            self.colorScheme = colorScheme
            self.colorSchemeContrast = colorSchemeContrast
            self.layoutDirection = layoutDirection
            self.dynamicTypeSize = dynamicTypeSize
            self.legibilityWeight = legibilityWeight
            self.locale = locale
            self.horizontalSizeClass = horizontalSizeClass
            self.verticalSizeClass = verticalSizeClass
        }

        /// Writes the overrides that are set into an environment.
        func apply(to environment: inout EnvironmentValues) {
            if let colorScheme {
                environment.colorScheme = colorScheme
            }
            if let colorSchemeContrast {
                // `colorSchemeContrast` is read-only; SwiftUI declares this settable counterpart.
                environment._colorSchemeContrast = colorSchemeContrast
            }
            if let layoutDirection {
                environment.layoutDirection = layoutDirection
            }
            if let dynamicTypeSize {
                environment.dynamicTypeSize = dynamicTypeSize
            }
            if let legibilityWeight {
                environment.legibilityWeight = legibilityWeight
            }
            if let locale {
                environment.locale = locale
            }
            if let horizontalSizeClass {
                environment.horizontalSizeClass = horizontalSizeClass
            }
            if let verticalSizeClass {
                environment.verticalSizeClass = verticalSizeClass
            }
        }
    }
#endif
