//
//  Renderer.swift
//  SDL
//
//  Created by Alsey Coleman Miller on 6/6/17.
//

import SDL2

/// SDL Renderer
public final class Renderer {
    
    // MARK: - Properties
    
    internal let internalPointer: OpaquePointer
    
    // MARK: - Initialization
    
    deinit {
        SDL_DestroyRenderer(internalPointer)
    }
    
    /// Create a 2D rendering context for a window.
    public init(window: Window,
                driver: Renderer.Driver = .default,
                options: Renderer.Option = []) throws {
        
        let internalPointer = SDL_CreateRenderer(window.internalPointer, Int32(driver.rawValue), options.rawValue)
        self.internalPointer = try internalPointer.sdlThrow(type: type(of: self))
    }
    
    /// The color used for drawing operations (Rect, Line and Clear).
    public func drawColor() throws -> (red: UInt8, green: UInt8, blue: UInt8, alpha: UInt8) {
        
        var red: UInt8 = 0
        var green: UInt8 = 0
        var blue: UInt8 = 0
        var alpha: UInt8 = 0
        
        try SDL_GetRenderDrawColor(internalPointer, &red, &green, &blue, &alpha).sdlThrow(type: type(of: self))
        
        return (red, green, blue, alpha)
    }
    
    /// Set the color used for drawing operations (Rect, Line and Clear).
    public func setDrawColor(red: UInt8, green: UInt8, blue: UInt8, alpha: UInt8 = .max) throws {
        
         try SDL_SetRenderDrawColor(internalPointer, red, green, blue, alpha).sdlThrow(type: type(of: self))
    }
    
    /// Current rendering target texture.
    public private(set) var target: Texture?
    
    /// Set a texture as the current rendering target.
    public func swapTarget(_ newValue: Texture?) throws -> Texture? {
        
        let result = self.target
        try setTarget(newValue)
        return result
    }
    
    /// Set a texture as the current rendering target.
    public func setTarget(_ newValue: Texture?) throws {
        
        try SDL_SetRenderTarget(internalPointer, newValue?.internalPointer).sdlThrow(type: type(of: self))
        self.target = newValue
    }
    
    /// The blend mode used for drawing operations (Fill and Line).
    public func drawBlendMode() throws -> BlendMode {
        
        var value = BlendMode.none
        try SDL_GetRenderDrawBlendMode(internalPointer, &value).sdlThrow(type: type(of: self))
        return value
    }
    
    /// Set the blend mode used for drawing operations (Fill and Line).
    ///
    /// - Note: If the blend mode is not supported, the closest supported mode is chosen.
    public func setDrawBlendMode(_ newValue: BlendMode) throws {
        
        try SDL_SetRenderDrawBlendMode(internalPointer, newValue).sdlThrow(type: type(of: self))
    }
    
    /// Set a device independent resolution for rendering
    public func setLogicalSize(width: Int32, height: Int32) throws {
        
        try SDL_RenderSetLogicalSize(internalPointer, width, height).sdlThrow(type: type(of: self))
    }

    /// Set the viewport for rendering. A nil rectangle restores the whole render target.
    public func setViewport(_ rect: Rect?) throws {
        guard var rect else {
            try SDL_RenderSetViewport(internalPointer, nil).sdlThrow(type: type(of: self))
            return
        }
        try SDL_RenderSetViewport(internalPointer, &rect).sdlThrow(type: type(of: self))
    }

    /// The current viewport for rendering.
    public func getViewport() -> Rect {
        var rect = Rect()
        SDL_RenderGetViewport(internalPointer, &rect)
        return rect
    }

    /// Set the horizontal and vertical scale used by rendering operations.
    public func setScale(x: Float, y: Float) throws {
        try SDL_RenderSetScale(internalPointer, x, y).sdlThrow(type: type(of: self))
    }

    /// The current horizontal and vertical rendering scale.
    public func getScale() -> (x: Float, y: Float) {
        var x: Float = 1
        var y: Float = 1
        SDL_RenderGetScale(internalPointer, &x, &y)
        return (x, y)
    }
    
    public func setClipRect(_ rect:Rect?) throws {
        guard var copy = rect else {
            let ptr:UnsafePointer<Rect>? = nil
            try SDL_RenderSetClipRect(internalPointer, ptr).sdlThrow(type: type(of: self))
            return
        }
        try SDL_RenderSetClipRect(internalPointer, &copy).sdlThrow(type: type(of: self))
    }
    
    public func getClipRect() -> Rect {
        var rect = Rect()
        SDL_RenderGetClipRect(internalPointer, &rect)
        return rect
    }
    
    public func isClipEnabled() -> Bool {
        return SDL_RenderIsClipEnabled(internalPointer) == SDL_TRUE
    }
    
    // MARK: - Methods
    
    /// Clear the current rendering target with the drawing color
    /// This function clears the entire rendering target, ignoring the viewport.
    public func clear() throws {
        
        try SDL_RenderClear(internalPointer).sdlThrow(type: type(of: self))
    }
    
    /// Update the screen with rendering performed.
    public func present() {
        
        SDL_RenderPresent(internalPointer)
    }
    
    /// Copy a portion of the texture to the current rendering target.
    public func copy(_ texture: Texture, source: Rect, destination: Rect) throws {
        var s = source
        var d = destination
        try SDL_RenderCopy(internalPointer, texture.internalPointer, &s, &d).sdlThrow(type: type(of: self))
    }
    
    /// Copy a portion of the texture to the current rendering target.
    public func copy(_ texture: Texture, source s: inout Rect, destination d: inout Rect) throws {
        try SDL_RenderCopy(internalPointer, texture.internalPointer, &s, &d).sdlThrow(type: type(of: self))
    }
    
    /// Copy a portion of the texture to the current rendering target.
    public func copy(_ texture: Texture, source: Rect) throws {
        var s = source
        try SDL_RenderCopy(internalPointer, texture.internalPointer, &s, nil).sdlThrow(type: type(of: self))
    }
    
    /// Copy a portion of the texture to the current rendering target.
    public func copy(_ texture: Texture, source s: inout Rect) throws {
        try SDL_RenderCopy(internalPointer, texture.internalPointer, &s, nil).sdlThrow(type: type(of: self))
    }
    
    /// Copy a portion of the texture to the current rendering target.
    public func copy(_ texture: Texture, destination: Rect) throws {
        var d = destination
        try SDL_RenderCopy(internalPointer, texture.internalPointer, nil, &d).sdlThrow(type: type(of: self))
    }
    
    /// Copy a portion of the texture to the current rendering target.
    public func copy(_ texture: Texture, destination d: inout Rect) throws {
        try SDL_RenderCopy(internalPointer, texture.internalPointer, nil, &d).sdlThrow(type: type(of: self))
    }
    
    /// Copy a portion of the texture to the current rendering target.
    public func copyF(_ texture: Texture, _ source: Rect, _ destination: FRect) throws {
        var s = source
        var d = destination
        try SDL_RenderCopyF(internalPointer, texture.internalPointer, &s, &d).sdlThrow(type: type(of: self))
    }
    
    /// Copy a portion of the texture to the current rendering target.
    public func copyEx(_ texture: Texture, _ source: Rect, _ destination: Rect, _ angle:Double = 0, _ center:Point = Point(x: 0, y: 0), _ flip:Flip = []) throws {
        var s = source
        var d = destination
        var c = center
        try SDL_RenderCopyEx(internalPointer, texture.internalPointer, &s, &d, angle, &c, flip).sdlThrow(type: type(of: self))
    }

    /// Copy a portion of the texture to the current rendering target.
    public func copyExF(_ texture: Texture, _ source: Rect, _ destination: FRect, _ angle: Double = 0,
                        _ center: FPoint = FPoint(x: 0, y: 0), _ flip: Flip = []) throws {
        var s = source
        var d = destination
        var c = center
        try SDL_RenderCopyExF(internalPointer, texture.internalPointer, &s, &d, angle, &c, flip).sdlThrow(type: type(of: self))
    }
    
    /// Fill a rectangle on the current rendering target with the drawing color.
    public func fill(rect: Rect? = nil) throws {
        
        // The pointer is only valid inside the closure. Returning it out of the closure worked in
        // debug builds and drew garbage rectangles in optimized ones.
        if var rect = rect {
            try SDL_RenderFillRect(internalPointer, &rect).sdlThrow(type: type(of: self))
        } else {
            try SDL_RenderFillRect(internalPointer, nil).sdlThrow(type: type(of: self))
        }
    }
    
    public func drawPoint(x:Int32, y:Int32) throws {
        try SDL_RenderDrawPoint(internalPointer, x, y).sdlThrow(type: type(of: self))
    }
    
    public func setVSync(value:Bool) throws {
        let targetV:Int32
        if (value) {
            targetV = 1
        } else {
            targetV = 0
        }
        try SDL_RenderSetVSync(internalPointer, targetV).sdlThrow(type: type(of: self))
    }
    
    ///Read pixels from the current rendering target to an array of pixels.
    public func readPixels(format: PixelFormat) throws -> Surface {
        let (outputW, outputH) = try getOutputSize()
        /*
        let pitch = outputW * Int(format.bytesPerPixel)
        //TODO: Possible to get pitch and format from renderer directly?
        let blankSurface = try Surface(width: outputW, height: outputH, format: format)
        try blankSurface.withUnsafeMutableBytes { (ptr:UnsafeMutableRawPointer) in
            try SDL_RenderReadPixels(internalPointer, nil, Uint32(format.format.rawValue), ptr, Int32(pitch)) .sdlThrow(type: type(of: self))
        }
        let surface = try Surface(buffer, format.internalPointer.pointee, outputW, outputH)*/
        return try readPixels(rect: Rect(x: 0, y: 0, w: Int32(outputW), h: Int32(outputH)), format: format)
    }
    
    ///Read pixels from the current rendering target to an array of pixels.
    public func readPixels(rect: Rect, format: PixelFormat) throws -> Surface {
        let height = Int(rect.h)
        let width = Int(rect.w)
        let pitch = width * Int(format.bytesPerPixel)
        let blankSurface = try Surface(width: width, height: height, format: format)
        try withUnsafePointer(to: rect) { (rectPtr:UnsafePointer<Rect>) in
            try blankSurface.withUnsafeMutableBytes { (ptr:UnsafeMutableRawPointer) in
                let pitch32 = Int32(pitch)
                try SDL_RenderReadPixels(internalPointer, rectPtr, Uint32(format.format.rawValue), ptr, pitch32).sdlThrow(type: type(of: self))
            }
        }
        return blankSurface
        //let surface = try Surface(buffer, format.internalPointer.pointee, Int(rect.w), height)
    }
    
    /// The capabilities this renderer was created with, such as whether `present` waits for vsync.
    public func getInfo() throws -> Info {
        var info = SDL_RendererInfo()
        try SDL_GetRendererInfo(internalPointer, &info).sdlThrow(type: type(of: self))
        return Info(info)
    }
    
    public func getOutputSize() throws -> (Int, Int) {
        var width:Int32 = 0
        var height:Int32 = 0
        SDL_GetRendererOutputSize(internalPointer, &width, &height)
        return (Int(width), Int(height))
    }

}

// MARK: - Supporting Types

public extension Renderer {
    
    /// Renderer capabilities, used both to request a renderer and to report one (RendererFlags).
    typealias Option = RendererFlags

    /// Mirroring applied by `copyEx`. `[]` draws unflipped.
    typealias Flip = RendererFlip
}

public extension Renderer {
    
    /// Information on the capabilities of a render driver or context.
    struct Info {
        
        /// The name of the renderer.
        public let name: String
        
        /// Supported options.
        public let options: Renderer.Option
        
        /// The number of available texture formats.
        public let formats: [PixelFormat.Format]
        
        /// The maximimum texture size.
        public let maximumSize: (width: Int, height: Int)
        
        public init(driver: Driver) throws {
            
            // get driver info from SDL
            var info = SDL_RendererInfo()
            try SDL_GetRenderDriverInfo(Int32(driver.rawValue), &info).sdlThrow(type: type(of: self))
            
            self.init(info)
        }
        
        internal init(_ info: SDL_RendererInfo) {
            
            self.name = String(cString: info.name)
            self.options = Renderer.Option(rawValue: info.flags)
            self.maximumSize = (Int(info.max_texture_width), Int(info.max_texture_height))
            
            // copy formats array
            let formatsCount = Int(info.num_texture_formats)
            let formats = [info.texture_formats.0,
                           info.texture_formats.1,
                           info.texture_formats.2,
                           info.texture_formats.3,
                           info.texture_formats.4,
                           info.texture_formats.5,
                           info.texture_formats.6,
                           info.texture_formats.7,
                           info.texture_formats.8,
                           info.texture_formats.9,
                           info.texture_formats.10,
                           info.texture_formats.11,
                           info.texture_formats.12,
                           info.texture_formats.13,
                           info.texture_formats.14,
                           info.texture_formats.15]
            
            self.formats = formats.prefix(formatsCount).map { PixelFormat.Format(rawValue: $0) }
        }
    }
}

public extension Renderer {
    
    struct Driver: IndexRepresentable {
        
        public static var all: CountableSet<Driver> {
            
            let count = Int(SDL_GetNumRenderDrivers())
            return CountableSet<Driver>(count: count)
        }
        
        public static let `default` = Driver(rawValue: -1)
        
        public let rawValue: Int
        
        public init(rawValue: Int) {
            
            self.rawValue = rawValue
        }
    }
}
