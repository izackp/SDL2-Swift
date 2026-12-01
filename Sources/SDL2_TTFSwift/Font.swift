//
//  Font.swift
//  SDL2_TTFSwift
//
//  Created by Isaac Paul on 6/24/22.
//

import SDL2_TTF
import SDL2Swift

enum TTFError: Error {
    case convertToUInt32(char:Character)
}

extension TTFError {
    public var errorDescription: String? {
        get {
            switch self {
            case .convertToUInt32(let char): return "Can't convert \(char) to UInt32"
            }
        }
    }
}

extension Bool {
    func toSDLBool() -> SDL_bool {
        if (self) {
            return SDL_TRUE
        }
        return SDL_FALSE
    }
}

extension String {
    internal func toSurface(_ block:(_ cStr:UnsafePointer<CChar>) -> (UnsafeMutablePointer<SDL_Surface>?)) throws -> Surface {
        try self.withCString { (cStr:UnsafePointer<CChar>) in
            let result = block(cStr)
            let surface = try result.sdlThrow(type: type(of: self))
            return Surface(ptr: surface)
        }
    }
}

public struct MeasureResult {
    public init(extent: Int, count: Int) {
        self.extent = extent
        self.count = count
    }
    
    public let extent:Int // Calculated width
    public let count:Int //Num characters
}

extension Character {
    internal func toUInt32() throws -> UInt32 {
        let scaler = self.unicodeScalars.first?.value
        guard let ch = scaler else { throw TTFError.convertToUInt32(char: self)}
        return ch
    }
    
    internal func toSurface(_ block:(_ ch:UInt32) -> (UnsafeMutablePointer<SDL_Surface>?)) throws -> Surface {
        let ch = try toUInt32()
        let result = block(ch)
        let surface = try result.sdlThrow(type: type(of: self))
        return Surface(ptr: surface)
    }
}

public final class Font {
    
    // MARK: - Properties
    
    internal let internalPointer: OpaquePointer
    /// The stream SDL_ttf reads glyphs from, for fonts opened from bytes. SDL_ttf reads it
    /// lazily and does not own it, so it lives as long as the font; `deinit` closes the font
    /// first, then this is released.
    private let source: RWops?

    // MARK: - Initialization
    public init(fontPtr:OpaquePointer) {
        self.internalPointer = fontPtr
        self.source = nil
    }

    /// Opens a font from bytes, for example a font file's contents. The bytes are copied.
    public init<Bytes: Collection>(bytes:Bytes, ptSize:Int, index:Int = 0, hdpi:UInt32 = 0, vdpi:UInt32 = 0) throws where Bytes.Element == UInt8 {
        let source = try RWops(copying: bytes)
        let fontPtr = TTF_OpenFontIndexDPIRW(source.stream, 0, Int32(ptSize), CLong(index), hdpi, vdpi)
        self.internalPointer = try fontPtr.sdlThrow(type: Font.self)
        self.source = source
    }
    
    public convenience init(file:String, ptSize:Int, index:Int = 0, hdpi:UInt32 = 0, vdpi:UInt32 = 0) throws {
        
        var fontPtr:OpaquePointer? //TODO: does this work if TTF_OpenFont returns null
        file.withCString { (ptr:UnsafePointer<CChar>) in
            fontPtr = TTF_OpenFontIndexDPI(ptr, Int32(ptSize), CLong(index), hdpi, vdpi)
        }
        
        let ptr = try fontPtr.sdlThrow(type: type(of: self))
        self.init(fontPtr:ptr)
    }
    
    deinit {
        TTF_CloseFont(internalPointer)
    }
    
    //MARK: - Attributes
    public static func byteSwappedUnicode(_ swapped:Bool) {
        TTF_ByteSwappedUNICODE(swapped.toSDLBool())
    }
    
    
    /// TTF_STYLE_* macros, which API notes cannot reach. `[]` is the normal style.
    public struct FontStyle: OptionSet, Sendable {
        public let rawValue: Int32
        public init(rawValue: Int32) { self.rawValue = rawValue }

        public static let bold = FontStyle(rawValue: 0x01)
        public static let italic = FontStyle(rawValue: 0x02)
        public static let underline = FontStyle(rawValue: 0x04)
        public static let strikethrough = FontStyle(rawValue: 0x08)
    }
    
    public func getStyle() -> FontStyle {
        return FontStyle(rawValue: TTF_GetFontStyle(internalPointer))
    }
    
    public func setStyle(_ style:FontStyle) {
        TTF_SetFontStyle(internalPointer, style.rawValue)
    }
    
    public func getOutline() -> Int {
        let outline = TTF_GetFontOutline(internalPointer)
        return Int(outline)
    }
    
    public func setOutline(_ outline:Int) {
        TTF_SetFontOutline(internalPointer, Int32(outline))
    }
    
    public enum Hinting: Int32 {
        case normal = 0
        case light = 1
        case mono = 2
        case none = 3
        case lightSubpixel = 4
    }
    
    public func getHinting() -> Hinting {
        let result = TTF_GetFontHinting(internalPointer)
        return Hinting(rawValue: result)!// ?? FontHinting.normal
    }
    
    public func setHinting(_ hinting:Hinting) {
        TTF_SetFontHinting(internalPointer, hinting.rawValue)
    }
    
    public enum WrappedAlign: Int32 {
        case left = 0
        case center = 1
        case right = 2
    }
    
    public func getWrappedAlign() -> WrappedAlign {
        let result = TTF_GetFontWrappedAlign(internalPointer)
        return WrappedAlign(rawValue: result)!// ?? FontHinting.normal
    }
    
    public func setWrappedAlign(_ alignment:WrappedAlign) {
        TTF_SetFontWrappedAlign(internalPointer, alignment.rawValue)
    }
    
    public func height() -> Int {
        return Int(TTF_FontHeight(internalPointer))
    }
    
    public func ascent() -> Int {
        return Int(TTF_FontAscent(internalPointer))
    }
    
    public func descent() -> Int {
        return Int(TTF_FontDescent(internalPointer))
    }
    
    public func lineSkip() -> Int {
        return Int(TTF_FontLineSkip(internalPointer))
    }
    
    public func getKerningAllowed() -> Bool {
        return TTF_GetFontKerning(internalPointer) > 0
    }
    
    public func setKerningAllowed(_ value:Bool) {
        let conv:Int32 = value ? 1 : 0
        TTF_SetFontKerning(internalPointer, conv)
    }
    
    public func faces() -> Int {
        return Int(TTF_FontFaces(internalPointer))
    }
    
    public func facesIsFixedWidth() -> Bool {
        return TTF_FontFaceIsFixedWidth(internalPointer) > 0
    }
    
    public func faceFamilyName() -> String? {
        guard let cStr = TTF_FontFaceFamilyName(internalPointer) else { return nil }
        return String(cString: cStr)
    }
    
    public func faceStyleName() -> String? {
        guard let cStr = TTF_FontFaceStyleName(internalPointer) else { return nil }
        return String(cString: cStr)
    }
    
    public func glphyIsProvided(_ c:Character) throws -> Bool {
        let ch = try c.toUInt32()
        let result = TTF_GlyphIsProvided32(internalPointer, ch)
        return (result > 0)
    }

    public struct GlyphMetrics {
        public init(x: Int, y: Int, width: Int, height: Int, advance: Int) {
            self.x = x
            self.y = y
            self.width = width
            self.height = height
            self.advance = advance
        }
        
        public let x:Int
        public let y:Int
        public let width:Int
        public let height:Int
        public let advance:Int
    }
    
    public func glyphMetrics(c:Character) throws -> GlyphMetrics {
        var minX:Int32 = 0
        var maxX:Int32 = 0
        var minY:Int32 = 0
        var maxY:Int32 = 0
        var advance:Int32 = 0
        let ch = try c.toUInt32()
        let result = TTF_GlyphMetrics32(internalPointer, ch, &minX, &maxX, &minY, &maxY, &advance)
        try result.sdlThrow(type: type(of: self))
        
        return GlyphMetrics(x: Int(minX), y: Int(minY), width: Int(maxX - minX), height: Int(maxY - minY), advance: Int(advance))
    }
    
    public func setFontSize(ptSize:Int, hdpi:Int = 0, vdpi:Int = 0) throws {
        let result = TTF_SetFontSizeDPI(internalPointer, Int32(ptSize), UInt32(hdpi), UInt32(vdpi))
        try result.sdlThrow(type: type(of: self))
    }
    
    //Swift string is backed by UTF-8 so it doesn't make sense to support more than that.
    public func size(_ str:String) throws -> (Int,Int) {
        var w:Int32 = 0
        var h:Int32 = 0
        try str.withCString { (cStr:UnsafePointer<CChar>) in
            let result = TTF_SizeUTF8(internalPointer, cStr, &w, &h)
            try result.sdlThrow(type: type(of: self))
        }
        return (Int(w), Int(h))
    }
    
    public func measure(_ str:String, inWidth:Int) throws -> MeasureResult {
        var count:Int32 = 0
        var extent:Int32 = 0
        
        try str.withCString { (cStr:UnsafePointer<CChar>) in
            let result = TTF_MeasureUTF8(internalPointer, cStr, Int32(inWidth), &extent, &count)
            try result.sdlThrow(type: type(of: self))
        }
        return MeasureResult(extent: Int(extent), count: Int(count))
    }
    
    public func renderSolid(_ str:String, foregroundColor:SDL_Color) throws -> Surface {
        try str.toSurface {
            TTF_RenderUTF8_Solid(internalPointer, $0, foregroundColor)
        }
    }
    
    public func renderSolidWrapped(_ str:String, foregroundColor:SDL_Color, wrapLengthPxs:UInt32) throws -> Surface {
        try str.toSurface {
            TTF_RenderUTF8_Solid_Wrapped(internalPointer, $0, foregroundColor, wrapLengthPxs)
        }
    }
    
    public func renderLCD(_ str:String, foregroundColor:SDL_Color, backgroundColor:SDL_Color) throws -> Surface {
        try str.toSurface {
            TTF_RenderUTF8_LCD(internalPointer, $0, foregroundColor, backgroundColor)
        }
    }
    
    public func renderLCDWrapped(_ str:String, foregroundColor:SDL_Color, backgroundColor:SDL_Color, wrapLengthPxs:UInt32) throws -> Surface {
        try str.toSurface {
            TTF_RenderUTF8_LCD_Wrapped(internalPointer, $0, foregroundColor, backgroundColor, wrapLengthPxs)
        }
    }
    
    public func renderShaded(_ str:String, foregroundColor:SDL_Color, backgroundColor:SDL_Color) throws -> Surface {
        try str.toSurface {
            TTF_RenderUTF8_Shaded(internalPointer, $0, foregroundColor, backgroundColor)
        }
    }
    
    public func renderShadedWrapped(_ str:String, foregroundColor:SDL_Color, backgroundColor:SDL_Color, wrapLengthPxs:UInt32) throws -> Surface {
        try str.toSurface {
            TTF_RenderUTF8_Shaded_Wrapped(internalPointer, $0, foregroundColor, backgroundColor, wrapLengthPxs)
        }
    }
    
    public func renderBlended(_ str:String, foregroundColor:SDL_Color) throws -> Surface {
        try str.toSurface {
            TTF_RenderUTF8_Blended(internalPointer, $0, foregroundColor)
        }
    }
    
    public func renderBlendedWrapped(_ str:String, foregroundColor:SDL_Color, wrapLengthPxs:UInt32) throws -> Surface {
        try str.toSurface {
            TTF_RenderUTF8_Blended_Wrapped(internalPointer, $0, foregroundColor, wrapLengthPxs)
        }
    }
    
    public func renderGlyphShaded(_ c:Character,  foregroundColor:SDL_Color, backgroundColor:SDL_Color) throws -> Surface {
        try c.toSurface { ch in
            TTF_RenderGlyph32_Shaded(internalPointer, ch, foregroundColor, backgroundColor)
        }
    }
    
    public func renderGlyphBlended(_ c:Character,  foregroundColor:SDL_Color) throws -> Surface {
        try c.toSurface { ch in
            TTF_RenderGlyph32_Blended(internalPointer, ch, foregroundColor)
        }
    }
    
    public func renderGlyphLCD(_ c:Character,  foregroundColor:SDL_Color, backgroundColor:SDL_Color) throws -> Surface {
        try c.toSurface { ch in
            TTF_RenderGlyph32_LCD(internalPointer, ch, foregroundColor, backgroundColor)
        }
    }
    
    public func renderGlyphSolid(_ c:Character,  foregroundColor:SDL_Color) throws -> Surface {
        try c.toSurface { ch in
            TTF_RenderGlyph32_Solid(internalPointer, ch, foregroundColor)
        }
    }
    
    public func getFontKerningSize(prev_c:Character, c:Character) throws -> Int {
        let prev_ch = try prev_c.toUInt32()
        let ch = try c.toUInt32()
        let result = TTF_GetFontKerningSizeGlyphs32(internalPointer, prev_ch, ch)
        try result.sdlThrow(type: type(of: self))
        return Int(result)
    }
    
    public func setFontSDF(_ onOrOff:Bool) throws {
        let result = TTF_SetFontSDF(internalPointer, onOrOff.toSDLBool())
        try result.sdlThrow(type: type(of: self))
    }
    
    public func getFontSDF() -> Bool {
        let result = TTF_GetFontSDF(internalPointer)
        return (result == SDL_TRUE)
    }
    
    //TODO: Make more swifty
    public func setDirection(_ dir:TTF_Direction) throws {
        let result = TTF_SetFontDirection(internalPointer, dir)
        try result.sdlThrow(type: type(of: self))
    }
    
    public func setFontScriptName(_ str:String) throws {
        try str.withCString {
            let result = TTF_SetFontScriptName(internalPointer, $0)
            try result.sdlThrow(type: type(of: self))
        }
    }
}

/*
 Avoiding the foundation library otherwise I would include
extension Font {
    public convenience init(data:Data, ptSize:Int, index:Int = 0, hdpi:UInt32 = 0, vdpi:UInt32 = 0) throws {
        
        var fontPtr:OpaquePointer?
        data.withUnsafeBytes { (dataPtr:UnsafeRawBufferPointer) in
            let rwops = SDL_RWFromMem(UnsafeMutableRawPointer(mutating: dataPtr.baseAddress), Int32(dataPtr.count))
            fontPtr = TTF_OpenFontIndexDPIRW(rwops, 0, Int32(ptSize), CLong(index), hdpi, vdpi)
        }
       
        self.internalPointer = try fontPtr.sdlThrow(type: type(of: self))
    }
}
*/
