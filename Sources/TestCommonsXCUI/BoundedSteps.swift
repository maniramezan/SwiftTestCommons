#if XCUI_AUTOMATION
    /// Repeats `step` until `isMet`, at most `maxAttempts` times, checking before each step and after
    /// the last. A zero or negative budget only checks.
    func stepUntil(maxAttempts: Int, isMet: () -> Bool, step: () -> Void) -> Bool {
        for _ in 0..<max(0, maxAttempts) {
            if isMet() { return true }
            step()
        }
        return isMet()
    }

    /// Repeats `adjust` until `isMet` or the budget is spent, giving each adjustment up to `settle` to
    /// take effect. `isMet` waits for at most the duration it is given.
    func adjustUntilMet(
        budget: WaitBudget, settle: Duration = WaitTuning.controlSettleWait,
        isMet: (_ slice: Duration) -> Bool, adjust: () -> Void
    ) -> Bool {
        if isMet(.zero) { return true }
        repeat {
            adjust()
            if isMet(min(settle, budget.remaining)) { return true }
        } while budget.remaining > .zero
        return false
    }
#endif
