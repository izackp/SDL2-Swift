//
//  App.swift
//  SDL
//

import SDL2

public extension SDL {

    /// Runs `main` the way the platform needs and returns its exit code: inside UIKit's app
    /// loop on iOS (SDL_UIKitRunApp), with the window class registered around it on Windows
    /// (SDL_RegisterApp/SDL_UnregisterApp), and called directly elsewhere. `name` is the
    /// Windows window class name; other platforms ignore it.
    static func runApp(name: String, _ main: @escaping () -> Int32) throws -> Int32 {
        #if os(iOS) || os(tvOS)
        // SDL_UIKitRunApp takes a C function pointer, which cannot capture; park the closure.
        appMain = main
        return SDL_UIKitRunApp(CommandLine.argc, CommandLine.unsafeArgv) { _, _ in
            return SDL.appMain?() ?? 1
        }
        #elseif os(Windows)
        try SDL_RegisterApp(name, 0, nil).sdlThrow(type: SDL.self)
        defer { SDL_UnregisterApp() }
        return main()
        #else
        return main()
        #endif
    }
}

#if os(iOS) || os(tvOS)
private extension SDL {
    nonisolated(unsafe) static var appMain: (() -> Int32)?
}
#endif
