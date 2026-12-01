//
//  BlendMode.swift
//  SDL
//
//  Created by Alsey Coleman Miller on 6/8/17.
//

import SDL2

/// How `Renderer.copy()` and drawing operations combine source and destination pixels.
///
/// One mode at a time, not a bit set: `none`, `alpha`, `additive`, `modulate`, `multiply`.
/// SDL's enum, imported as a closed Swift enum through `SDL2.apinotes`.
public typealias BlendMode = SDL2.BlendMode
