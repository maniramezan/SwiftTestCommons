#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct LaunchConfigurationTests {
        @Test func localeArgumentsAreAppendedAfterAppFlags() {
            let arguments = localeLaunchArguments(["-UITesting"], language: "ar", locale: "ar_EG")
            #expect(arguments == ["-UITesting", "-AppleLanguages", "(ar)", "-AppleLocale", "ar_EG"])
        }

        @Test func priorLocaleArgumentsAreReplacedWithoutTouchingOtherFlags() {
            let arguments = localeLaunchArguments(
                ["-AppleLanguages", "(en)", "-Reset", "-AppleLocale", "en_US", "-AppleLanguages", "(de)"],
                language: "ar", locale: "ar_SA")
            #expect(arguments == ["-Reset", "-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"])
        }

        @Test func aTrailingKeyWithoutAValueIsRemoved() {
            let arguments = localeLaunchArguments(["-Flag", "-AppleLocale"], language: "en", locale: "en_GB")
            #expect(arguments == ["-Flag", "-AppleLanguages", "(en)", "-AppleLocale", "en_GB"])
        }

        @Test func layoutDirectionSetsBothDirectionKeys() {
            #expect(
                layoutDirectionLaunchArguments(["-UITesting"], .rightToLeft) == [
                    "-UITesting", "-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES",
                ])
            #expect(
                layoutDirectionLaunchArguments(
                    ["-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES"], .leftToRight) == [
                        "-AppleTextDirection", "NO", "-NSForceRightToLeftWritingDirection", "NO",
                    ])
        }

        @Test func contentSizeReplacesAnEarlierCategory() {
            let arguments = contentSizeLaunchArguments(
                ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"],
                "UICTContentSizeCategoryAccessibilityXXXL")
            #expect(arguments == ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        }

        @Test func environmentVariablesAreSetKeptAndRemoved() {
            let merged = mergedEnvironment(
                ["KEEP": "1", "TZ": "GMT", "DROP": "x"], with: ["TZ": "Asia/Tokyo", "DROP": nil])
            #expect(merged == ["KEEP": "1", "TZ": "Asia/Tokyo"])
        }
    }
#endif
