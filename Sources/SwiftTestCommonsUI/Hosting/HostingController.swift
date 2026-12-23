#if HOSTING
    import SwiftUI
    #if HOSTING_APPKIT
        import AppKit
        typealias HostingController = NSHostingController
        typealias HostingWindow = NSWindow
    #else
        import UIKit
        typealias HostingController = UIHostingController
        typealias HostingWindow = UIWindow
    #endif

    extension HostingController {
        #if HOSTING_APPKIT
            /// Passes the overrides that AppKit has a counterpart for to platform-backed controls.
            func apply(_ appearance: RenderAppearance) {
                if let colorScheme = appearance.colorScheme {
                    view.appearance = NSAppearance(named: colorScheme == .dark ? .darkAqua : .aqua)
                }
                if let layoutDirection = appearance.layoutDirection {
                    view.userInterfaceLayoutDirection = layoutDirection == .rightToLeft ? .rightToLeft : .leftToRight
                }
            }
        #else
            /// Passes the overrides that UIKit has a trait for to platform-backed controls.
            func apply(_ appearance: RenderAppearance) {
                if let colorScheme = appearance.colorScheme {
                    overrideUserInterfaceStyle = UIUserInterfaceStyle(colorScheme)
                }
                if let contrast = appearance.colorSchemeContrast {
                    traitOverrides.accessibilityContrast = UIAccessibilityContrast(contrast)
                }
                if let layoutDirection = appearance.layoutDirection {
                    traitOverrides.layoutDirection = UITraitEnvironmentLayoutDirection(layoutDirection)
                }
                if let dynamicTypeSize = appearance.dynamicTypeSize {
                    traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(dynamicTypeSize)
                }
                if let legibilityWeight = appearance.legibilityWeight {
                    traitOverrides.legibilityWeight = UILegibilityWeight(legibilityWeight)
                }
                if let horizontalSizeClass = appearance.horizontalSizeClass {
                    traitOverrides.horizontalSizeClass = horizontalSizeClass == .compact ? .compact : .regular
                }
                if let verticalSizeClass = appearance.verticalSizeClass {
                    traitOverrides.verticalSizeClass = verticalSizeClass == .compact ? .compact : .regular
                }
            }
        #endif
    }
#endif
