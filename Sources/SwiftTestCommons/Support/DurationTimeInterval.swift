import Foundation

extension Duration {
    /// The duration in seconds, for APIs that take a `TimeInterval`.
    package var timeInterval: TimeInterval { self / .seconds(1) }
}
