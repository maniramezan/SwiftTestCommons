#if XCUI_AUTOMATION
    import Foundation
    import XCTest

    #if os(iOS) || os(tvOS) || os(visionOS)
        import UIKit
    #endif

    extension XCUIApplication {
        /// Sets the language and locale the app launches with.
        ///
        /// Call it before launching. It replaces earlier language and locale arguments and keeps every
        /// other one. System prompts keep following the device's language.
        /// - Parameters:
        ///   - language: The language code, such as `fr`.
        ///   - locale: The locale identifier, such as `fr_CA`.
        public func configureLocale(language: String, locale: String) {
            launchArguments = localeLaunchArguments(launchArguments, language: language, locale: locale)
        }

        /// Forces the layout direction the app launches with, whatever its language.
        ///
        /// Use right-to-left to check mirrored layouts without translating the app. Call it before
        /// launching. It replaces earlier direction arguments and keeps every other one.
        /// - Parameter direction: The layout direction to force.
        public func configureLayoutDirection(_ direction: ReadingDirection) {
            launchArguments = layoutDirectionLaunchArguments(launchArguments, direction)
        }

        #if os(iOS) || os(tvOS) || os(visionOS)
            /// Sets the Dynamic Type size the app launches with.
            ///
            /// Call it before launching. It replaces an earlier size argument and keeps every other
            /// one.
            ///
            /// Available on iOS, iPadOS, Mac Catalyst, tvOS, and visionOS.
            /// - Parameter category: The size, such as `.accessibilityExtraLarge`.
            public func configureContentSizeCategory(_ category: UIContentSizeCategory) {
                launchArguments = contentSizeLaunchArguments(launchArguments, category.rawValue)
            }
        #endif

        /// Sets the time zone the app launches with, through the `TZ` environment variable.
        ///
        /// Foundation reads the variable for the app's current time zone. Call it before launching.
        /// Processes other than the app keep the device's time zone.
        /// - Parameter timeZone: The time zone, which must have a geographic identifier such as
        ///   `America/New_York`.
        public func configureTimeZone(_ timeZone: TimeZone) {
            configureEnvironment(["TZ": timeZone.identifier])
        }

        /// Sets environment variables the app launches with.
        ///
        /// Call it before launching. Variables not named keep their values.
        /// - Parameter variables: The variables to set. A `nil` value removes the variable.
        public func configureEnvironment(_ variables: [String: String?]) {
            launchEnvironment = mergedEnvironment(launchEnvironment, with: variables)
        }
    }

    func localeLaunchArguments(_ arguments: [String], language: String, locale: String) -> [String] {
        replacingLaunchArguments(arguments, with: [("-AppleLanguages", "(\(language))"), ("-AppleLocale", locale)])
    }

    func layoutDirectionLaunchArguments(_ arguments: [String], _ direction: ReadingDirection) -> [String] {
        let rightToLeft = direction == .rightToLeft ? "YES" : "NO"
        return replacingLaunchArguments(
            arguments,
            with: [("-AppleTextDirection", rightToLeft), ("-NSForceRightToLeftWritingDirection", rightToLeft)])
    }

    func contentSizeLaunchArguments(_ arguments: [String], _ category: String) -> [String] {
        replacingLaunchArguments(arguments, with: [("-UIPreferredContentSizeCategoryName", category)])
    }

    func mergedEnvironment(_ environment: [String: String], with variables: [String: String?]) -> [String: String] {
        var environment = environment
        for (name, value) in variables {
            environment[name] = value
        }
        return environment
    }
#endif
