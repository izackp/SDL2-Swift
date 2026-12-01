//
//  App.swift
//  SDL
//

import SDL2

public extension SDL {

    /// Runs `main` inside UIKit's app loop on iOS/tvOS (SDL_UIKitRunApp) and calls it
    /// directly elsewhere.
    ///
    /// Windows needs nothing here: SDL registers its window class itself when the video
    /// subsystem starts (`SDL_RegisterApp(NULL, 0, NULL)` in WIN_CreateDevice).
    static func runApp(_ main: @escaping () -> Void) {
        #if os(iOS) || os(tvOS)
        // SDL_UIKitRunApp takes a C function pointer, which cannot capture; park the closure.
        appMain = main
        _ = SDL_UIKitRunApp(CommandLine.argc, CommandLine.unsafeArgv) { _, _ in
            SDL.appMain?()
            return 0
        }
        #else
        main()
        #endif
    }
}

#if os(iOS) || os(tvOS)
private extension SDL {
    nonisolated(unsafe) static var appMain: (() -> Void)?
}
#endif
