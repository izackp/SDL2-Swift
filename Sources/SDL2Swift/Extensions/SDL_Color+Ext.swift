//
//  SDL_Color+Ext.swift
//  SDL
//

import SDL2

/// SDL_Color is SDL's RGBA color: four bytes, independent of any pixel format.
public extension SDL_Color {
    static let white = SDL_Color(r: 255, g: 255, b: 255, a: 255)
    static let black = SDL_Color(r: 0, g: 0, b: 0, a: 255)
    static let clear = SDL_Color(r: 0, g: 0, b: 0, a: 0)
}
