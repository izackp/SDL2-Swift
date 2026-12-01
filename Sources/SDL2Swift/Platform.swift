//
//  Platform.swift
//  SDL
//

import SDL2

public extension SDL {

    /// A video driver name. Open: the set depends on the platform and how SDL was built, so
    /// any name works through `init(rawValue:)`.
    struct VideoDriver: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        /// SDL's video driver with no window system (DUMMYVID_DRIVER_NAME).
        public static let dummy = VideoDriver(rawValue: "dummy")
    }

    /// The initialized video driver (SDL_GetCurrentVideoDriver), or nil before the video
    /// subsystem is initialized.
    static func currentVideoDriver() -> VideoDriver? {
        guard let name = SDL_GetCurrentVideoDriver() else { return nil }
        return VideoDriver(rawValue: String(cString: name))
    }

    /// The directory holding the application (SDL_GetBasePath), ending in a path separator.
    /// Some Unix and macOS paths fail without setting an SDL error; those throw the wrapper's
    /// own message.
    static func basePath(file: String = #file, function: String = #function, line: UInt = #line) throws -> String {
        guard let path = SDL_GetBasePath() else {
            let debugInformation = SDLError.DebugInformation(file: file, type: SDL.self, function: function, line: line)
            throw SDLError.current(debugInformation: debugInformation)
                ?? SDLError(errorMessage: "SDL could not determine the base path", debugInformation: debugInformation)
        }
        defer { SDL_free(path) }
        return String(cString: path)
    }

    /// The value of an environment variable (SDL_getenv), or nil when it is not set.
    static func environmentVariable(_ name: String) -> String? {
        guard let value = SDL_getenv(name) else { return nil }
        return String(cString: value)
    }
}
