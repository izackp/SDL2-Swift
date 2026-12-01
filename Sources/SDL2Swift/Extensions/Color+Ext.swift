//
//  Color+Ext.swift
//  SDL
//

import SDL2

/// Color is SDL's RGBA color: four bytes, independent of any pixel format.
public extension Color {
    static let white = Color(r: 255, g: 255, b: 255, a: 255)
    static let black = Color(r: 0, g: 0, b: 0, a: 255)
    static let clear = Color(r: 0, g: 0, b: 0, a: 0)
}
