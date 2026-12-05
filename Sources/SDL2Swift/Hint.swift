//
//  Hint.swift
//  SDL
//

import SDL2

/// How strongly a hint is set (HintPriority). A hint set at a higher priority cannot be
/// replaced by one at a lower priority.
public typealias HintPriority = SDL2.HintPriority

/// An SDL hint name. Open: SDL has hundreds of hints and adds more, so any name works
/// through `init(rawValue:)`.
public struct Hint: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    // SDL_HINT_* are #defines, which API notes cannot name; these read SDL's own strings.
    public static let videoDriver = Hint(rawValue: SDL_HINT_VIDEODRIVER)
    public static let renderDriver = Hint(rawValue: SDL_HINT_RENDER_DRIVER)
    public static let timerResolution = Hint(rawValue: SDL_HINT_TIMER_RESOLUTION)
    /// "1" stops SDL_Init from installing SIGINT/SIGTERM handlers that turn the signals into SDL_QUIT.
    public static let noSignalHandlers = Hint(rawValue: SDL_HINT_NO_SIGNAL_HANDLERS)
}

public extension SDL {

    /// Set a hint (SDL_SetHintWithPriority). Returns false when a hint set at a higher
    /// priority blocks the change. `.normal` matches SDL_SetHint.
    @discardableResult
    static func setHint(_ hint: Hint, _ value: String, priority: HintPriority = .normal) -> Bool {
        return SDL_SetHintWithPriority(hint.rawValue, value, priority) == SDL_TRUE
    }

    /// The hint's current value (SDL_GetHint), or nil when it is not set.
    static func hint(_ hint: Hint) -> String? {
        guard let value = SDL_GetHint(hint.rawValue) else { return nil }
        return String(cString: value)
    }
}
