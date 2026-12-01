//
//  Window.swift
//  SDL
//
//  Created by Alsey Coleman Miller on 6/6/17.
//

import SDL2

/// SDL Window
public final class Window {
    
    // MARK: - Properties
    
    internal let internalPointer: OpaquePointer
    
    // MARK: - Initialization
    
    deinit {
        SDL_DestroyWindow(internalPointer)
    }
    
    /// Create a window with the specified position, dimensions, and flags.
    public init(title: String,
                frame: (x: Position, y: Position, width: Int, height: Int),
                options: Window.Option = []) throws {
        
        let internalPointer = SDL_CreateWindow(title, frame.x.rawValue, frame.y.rawValue, Int32(frame.width), Int32(frame.height), options.rawValue)
        
        self.internalPointer = try internalPointer.sdlThrow(type: type(of: self))
    }
    
    // MARK: - Accessors
    
    /// Get the numeric ID of a window, for logging purposes.
    public var identifier: UInt {
        return UInt(SDL_GetWindowID(internalPointer))
    }
    
    /// Fill in information about the display mode used when a fullscreen window is visible.
    public func displayMode() throws -> DisplayMode {
        
        var sdlDisplayMode = SDL_DisplayMode()
        try SDL_GetWindowDisplayMode(internalPointer, &sdlDisplayMode).sdlThrow(type: type(of: self))
        return DisplayMode(sdlDisplayMode)
    }
    
    public func getPtr() -> OpaquePointer {
        return internalPointer
    }

    
    /// Use this function to get the size of a window's client area (in points).
    public var size: (width: Int, height: Int) {
        
        get {
            
            var width: Int32 = 0
            var height: Int32 = 0
            SDL_GetWindowSize(internalPointer, &width, &height)
            
            return (Int(width), Int(height))
        }
        
        set { SDL_SetWindowSize(internalPointer, Int32(newValue.width), Int32(newValue.height)) }
    }
    
    public var position: (x: Int, y: Int) {
        get {
            var x: Int32 = 0
            var y: Int32 = 0
            SDL_GetWindowPosition(internalPointer, &x, &y)
            return (Int(x), Int(y))
        }
        set { SDL_SetWindowPosition(internalPointer, Int32(newValue.x), Int32(newValue.y)) }
    }
    
    /// Size of a window's underlying drawable in pixels (for use with glViewport).
    ///
    /// This may differ from `size` if we're rendering to a high-DPI drawable,
    /// i.e. the window was created with `.allowRetina` on a platform with Retina support.
    public var drawableSize: (width: Int, height: Int) {
        
        var width: Int32 = 0
        var height: Int32 = 0
        SDL_GL_GetDrawableSize(internalPointer, &width, &height)
        
        return (Int(width), Int(height))
    }
    
    /// Raise a window above other windows and set the input focus
    public func raise() {
        
        SDL_RaiseWindow(internalPointer)
    }
    
    /// The output size in pixels of a rendering context.
    public var rendererSize: (width: Int, height: Int)? {
        
        var width: Int32 = 0
        var height: Int32 = 0
        guard SDL_GetRendererOutputSize(internalPointer, &width, &height) >= 0
            else { return nil }
        
        return (Int(width), Int(height))
    }
    
    // MARK: - Methods
    
    /// Copy the window surface to the screen.
    public func updateSurface() throws {
        
        try SDL_UpdateWindowSurface(internalPointer).sdlThrow(type: type(of: self))
    }
    
    /// Set the display mode to use when a window is visible at fullscreen
    /// (SDL_SetWindowDisplayMode). nil uses the window's size and the desktop's format and
    /// refresh rate.
    public func setDisplayMode(_ mode: DisplayMode?) throws {
        if var internalValue = mode?.internalValue {
            try SDL_SetWindowDisplayMode(internalPointer, &internalValue).sdlThrow(type: type(of: self))
        } else {
            try SDL_SetWindowDisplayMode(internalPointer, nil).sdlThrow(type: type(of: self))
        }
    }
    
    /// Set the title of a window
    public var title: String {
        
        get {
            
            return String(cString: SDL_GetWindowTitle(internalPointer))
            
        }
        set {
            
            SDL_SetWindowTitle(internalPointer, newValue)
            
        }
    }
    
    ///Get the size of a window's client area.
    public func getWindowSize() throws -> (Int, Int) {
        var width:Int32 = 0
        var height:Int32 = 0
        SDL_GetWindowSize(internalPointer, &width, &height)
        return (Int(width), Int(height))
    }

    /// Switch between windowed and fullscreen.
    public func setFullscreen(_ mode: FullscreenMode) throws {
        let flags: Window.Option
        switch mode {
        case .windowed: flags = []
        case .exclusive: flags = .fullscreen
        case .desktop: flags = .fullscreenDesktop
        }
        try SDL_SetWindowFullscreen(internalPointer, flags.rawValue).sdlThrow(type: type(of: self))
    }
}

public extension Window {

    /// The modes `SDL_SetWindowFullscreen` accepts.
    enum FullscreenMode: Sendable {
        /// A normal window.
        case windowed
        /// Fullscreen with a video mode change.
        case exclusive
        /// Fullscreen at the desktop's resolution, without a mode change.
        case desktop
    }
}

// MARK: - Supporting Types

private var SDL_WINDOWPOS_UNDEFINED: CInt { return 0x1FFF0000 }
private var SDL_WINDOWPOS_CENTERED: CInt { return 0x2FFF0000 }

public extension Window {
        
    enum Position: RawRepresentable {
        
        case undefined
        case centered
        case point(Int)
        
        public init?(rawValue: CInt) {
            
            switch rawValue {
            case SDL_WINDOWPOS_UNDEFINED: self = .undefined
            case SDL_WINDOWPOS_CENTERED: self = .centered
            default: self = .point(Int(rawValue))
            }
        }
        
        public var rawValue: CInt {
            
            switch self {
            case .undefined: return SDL_WINDOWPOS_UNDEFINED
            case .centered: return SDL_WINDOWPOS_CENTERED
            case let .point(point): return CInt(point)
            }
        }
    }
}

public extension Window {
    
    /// Window state and creation flags (WindowFlags), as an OptionSet.
    typealias Option = WindowFlags
}
