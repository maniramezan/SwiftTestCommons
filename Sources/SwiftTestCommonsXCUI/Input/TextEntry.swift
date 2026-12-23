#if XCUI_GESTURES
    import XCTest

    extension XCUIElement {
        /// Focuses this field and types `text` at the caret, failing the test when the field is not
        /// hittable in time.
        ///
        /// Existing text stays; use ``replaceText(with:caretOffset:in:timeout:answering:lookFirst:named:file:line:)``
        /// to start over. After the tap it waits up to a second for the field's focus or the software
        /// keyboard, then types either way, because a simulator with a hardware keyboard shows
        /// neither.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, macOS, and visionOS.
        /// - Parameters:
        ///   - text: The text to type.
        ///   - caretOffset: Where to tap, as a fraction of the field's size. The default puts the
        ///     caret after left-to-right text.
        ///   - app: The application showing this element, for its keyboard. Pass it when the app was
        ///     launched by bundle identifier; `nil` uses `XCUIApplication()`.
        ///   - timeout: The nonnegative time for the whole call.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the field, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the text was typed. A false result has already failed the test.
        @available(watchOS, unavailable, message: "watchOS edits text on a separate screen.")
        @discardableResult
        public func enterText(
            _ text: String, caretOffset: CGVector = CGVector(dx: 0.95, dy: 0.5), in app: XCUIApplication? = nil,
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Field", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            let budget = WaitBudget(timeout)
            guard
                waitToBeHittable(
                    timeout: timeout, answering: prompts, lookFirst: lookFirst, named: name, file: file, line: line)
            else { return false }
            focus(caretOffset: caretOffset, in: app, budget: budget)
            typeText(text)
            return true
        }

        /// Replaces the text of a plain field and waits for the field to report it, failing the test
        /// when it does not.
        ///
        /// A value equal to the field's placeholder counts as empty, both before typing and when the
        /// replacement is empty. On macOS and Mac Catalyst the old text is selected with Command-A.
        /// Elsewhere one delete is typed for each Unicode scalar, so text with combining marks or
        /// joiners is cleared completely. For a secure field use
        /// ``replaceSecureText(with:caretOffset:in:timeout:answering:lookFirst:named:file:line:)``.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, macOS, and visionOS.
        /// - Parameters:
        ///   - text: The replacement. An empty string clears the field.
        ///   - caretOffset: Where to tap, as a fraction of the field's size, to put the caret after the
        ///     existing text. The default fits left-to-right text.
        ///   - app: The application showing this element, for its keyboard. Pass it when the app was
        ///     launched by bundle identifier; `nil` uses `XCUIApplication()`.
        ///   - timeout: The nonnegative time for the whole call.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the field, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the field reported the replacement in time. A false result has already failed the
        ///   test.
        @available(watchOS, unavailable, message: "watchOS edits text on a separate screen.")
        @discardableResult
        public func replaceText(
            with text: String, caretOffset: CGVector = CGVector(dx: 0.95, dy: 0.5), in app: XCUIApplication? = nil,
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Field", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            replaceContents(
                with: text, caretOffset: caretOffset, in: app, timeout: timeout, answering: prompts,
                lookFirst: lookFirst, name: name, file: file, line: line
            ) { placeholder in
                let match: TextMatch = text.isEmpty ? .empty(placeholder: placeholder) : .equals(text)
                return .matching("value \(match)") { match.matches(fieldText($0.value)) }
            }
        }

        /// Clears a plain field and waits for it to report no text, failing the test when it does not.
        ///
        /// It works as ``replaceText(with:caretOffset:in:timeout:answering:lookFirst:named:file:line:)``
        /// does with an empty replacement.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, macOS, and visionOS.
        /// - Parameters:
        ///   - caretOffset: Where to tap, as a fraction of the field's size, to put the caret after the
        ///     existing text.
        ///   - app: The application showing this element, for its keyboard. Pass it when the app was
        ///     launched by bundle identifier; `nil` uses `XCUIApplication()`.
        ///   - timeout: The nonnegative time for the whole call.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the field, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the field was empty in time. A false result has already failed the test.
        @available(watchOS, unavailable, message: "watchOS edits text on a separate screen.")
        @discardableResult
        public func clearText(
            caretOffset: CGVector = CGVector(dx: 0.95, dy: 0.5), in app: XCUIApplication? = nil, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Field", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            replaceText(
                with: "", caretOffset: caretOffset, in: app, timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }

        /// Replaces the text of a secure field and waits for it to show one bullet for each character,
        /// failing the test when it does not.
        ///
        /// A secure field reports bullets instead of its contents, so only the length is checked. The
        /// text never appears in a failure message, though XCTest names typed text in the test's
        /// activities, so use a test-only value.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, macOS, and visionOS.
        /// - Parameters:
        ///   - text: The replacement. An empty string clears the field.
        ///   - caretOffset: Where to tap, as a fraction of the field's size, to put the caret after the
        ///     existing text.
        ///   - app: The application showing this element, for its keyboard. Pass it when the app was
        ///     launched by bundle identifier; `nil` uses `XCUIApplication()`.
        ///   - timeout: The nonnegative time for the whole call.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the field, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the field reported the replacement's length in time. A false result has already failed the
        ///   test.
        @available(watchOS, unavailable, message: "watchOS edits text on a separate screen.")
        @discardableResult
        public func replaceSecureText(
            with text: String, caretOffset: CGVector = CGVector(dx: 0.95, dy: 0.5), in app: XCUIApplication? = nil,
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Secure field", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            replaceContents(
                with: text, caretOffset: caretOffset, in: app, timeout: timeout, answering: prompts,
                lookFirst: lookFirst, name: name, file: file, line: line
            ) { placeholder in
                .matching("shows \(text.count) bullets") { snapshot in
                    characterCount(of: fieldText(snapshot.value), placeholder: placeholder) == text.count
                }
            }
        }

        @available(watchOS, unavailable)
        private func replaceContents(
            with text: String, caretOffset: CGVector, in app: XCUIApplication?, timeout: Duration,
            answering prompts: [SystemPrompt], lookFirst: Bool, name: String, file: StaticString, line: UInt,
            expecting expected: (_ placeholder: String?) -> ElementCondition
        ) -> Bool {
            let budget = WaitBudget(timeout)
            guard
                waitToBeHittable(
                    timeout: timeout, answering: prompts, lookFirst: lookFirst, named: name, file: file, line: line)
            else { return false }
            // One snapshot gives both the value and the placeholder.
            let field = try? snapshot()
            guard let field else {
                XCTFail("\(name) could not be read.\n\(debugDescription)", file: file, line: line)
                return false
            }
            let placeholder = field.placeholderValue
            let current = fieldText(field.value)
            focus(caretOffset: caretOffset, in: app, budget: budget)
            let deletions = deletionCount(for: current, placeholder: placeholder)
            #if os(macOS) || targetEnvironment(macCatalyst)
                if deletions > 0 { typeKey("a", modifierFlags: .command) }
                let keys = replacementKeys(deletions: min(deletions, 1), text: text)
            #else
                let keys = replacementKeys(deletions: deletions, text: text)
            #endif
            if !keys.isEmpty { typeText(keys) }
            return wait(for: expected(placeholder), timeout: budget.remaining, named: name, file: file, line: line)
        }

        /// Taps the field and gives it a moment to take focus, without requiring it.
        @available(watchOS, unavailable)
        private func focus(caretOffset: CGVector, in app: XCUIApplication?, budget: WaitBudget) {
            coordinate(withNormalizedOffset: caretOffset).tap()
            let timeout = min(WaitTuning.focusWait, budget.remaining)
            #if XCUI_SOFTWARE_KEYBOARD
                let application = app ?? XCUIApplication()
                let appFrame = application.frame
                _ = poll(timeout: timeout) {
                    application.keyboardVisibility(appFrame: appFrame) == .shown
                        || ElementCondition.focused.holds(ElementLook(self))
                }
            #else
                _ = satisfies(.focused, within: timeout)
            #endif
        }
    }

    /// The text of a field, where an empty field's snapshot may carry no value at all.
    func fieldText(_ value: Any?) -> String {
        textValue(value) ?? ""
    }

    /// The deletes needed to clear `value`, or zero when it is only the placeholder.
    ///
    /// One delete removes at least one Unicode scalar, so the scalar count is enough even when a
    /// delete removes a whole grapheme cluster. Surplus deletes in an empty field have no effect.
    func deletionCount(for value: String, placeholder: String?) -> Int {
        isPlaceholder(value, placeholder) ? 0 : value.unicodeScalars.count
    }

    /// The characters a field shows, or zero when it shows only its placeholder. Nil without a value.
    func characterCount(of value: String?, placeholder: String?) -> Int? {
        value.map { isPlaceholder($0, placeholder) ? 0 : $0.count }
    }

    /// The deletes and the text as one string, so they are typed in one event.
    func replacementKeys(deletions: Int, text: String) -> String {
        String(repeating: XCUIKeyboardKey.delete.rawValue, count: deletions) + text
    }

    private func isPlaceholder(_ value: String, _ placeholder: String?) -> Bool {
        guard let placeholder, !placeholder.isEmpty else { return false }
        return value == placeholder
    }
#endif
