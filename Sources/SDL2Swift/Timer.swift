//
//  Timer.swift
//  SDL
//

import SDL2

public extension SDL {

    /// Milliseconds since SDL initialized (SDL_GetTicks64).
    static func ticks() -> UInt64 {
        return SDL_GetTicks64()
    }

    /// Wait at least `milliseconds` (SDL_Delay). The OS may wait longer.
    static func delay(milliseconds: UInt32) {
        SDL_Delay(milliseconds)
    }

    /// A reading of SDL's high-resolution counter (SDL_GetPerformanceCounter).
    ///
    /// SDL returns the counter and its frequency separately; a reading means nothing without
    /// the frequency. This type keeps the two together, so callers ask for elapsed time
    /// instead of dividing by the frequency themselves.
    struct PerformanceCounter: Comparable, Hashable, Sendable {

        /// Raw counter ticks. Only meaningful relative to another reading.
        public let ticks: UInt64

        public init(ticks: UInt64) {
            self.ticks = ticks
        }

        /// Counter ticks per second (SDL_GetPerformanceFrequency). SDL fixes it at startup.
        public static let ticksPerSecond: UInt64 = SDL_GetPerformanceFrequency()

        public static func now() -> PerformanceCounter {
            return PerformanceCounter(ticks: SDL_GetPerformanceCounter())
        }

        public static func < (lhs: PerformanceCounter, rhs: PerformanceCounter) -> Bool {
            return lhs.ticks < rhs.ticks
        }

        /// Nanoseconds from `earlier` to this reading; negative when `earlier` is later.
        public func nanoseconds(since earlier: PerformanceCounter) -> Int64 {
            if ticks >= earlier.ticks {
                return Int64(clamping: Self.nanoseconds(ticks - earlier.ticks))
            }
            return -Int64(clamping: Self.nanoseconds(earlier.ticks - ticks))
        }

        /// Seconds from `earlier` to this reading; negative when `earlier` is later.
        public func seconds(since earlier: PerformanceCounter) -> Double {
            return Double(nanoseconds(since: earlier)) / 1_000_000_000
        }

        /// Time from `earlier` to this reading; negative when `earlier` is later.
        @available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
        public func duration(since earlier: PerformanceCounter) -> Duration {
            return .nanoseconds(nanoseconds(since: earlier))
        }

        /// Exact tick-to-nanosecond conversion. Multiplies before dividing in 128 bits, so a
        /// low frequency neither truncates to zero nor divides by zero.
        private static func nanoseconds(_ elapsedTicks: UInt64) -> UInt64 {
            let frequency = ticksPerSecond
            let seconds = elapsedTicks / frequency
            let remainder = elapsedTicks % frequency
            let product = remainder.multipliedFullWidth(by: 1_000_000_000)
            let fraction = frequency.dividingFullWidth(product).quotient
            let (whole, overflow) = seconds.multipliedReportingOverflow(by: 1_000_000_000)
            if overflow { return .max }
            let (total, overflowSum) = whole.addingReportingOverflow(fraction)
            return overflowSum ? .max : total
        }
    }
}
