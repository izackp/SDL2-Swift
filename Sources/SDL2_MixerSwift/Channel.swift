//
//  Channel.swift
//  SDL2_MixerSwift
//
//  Swift wrapper for SDL_mixer's channel functions.
//

import SDL2
import SDL2_Mixer
import SDL2Swift

/// A mixing channel: an index below `Mixer.channelCount()`. `Channel.all` (-1) addresses every
/// channel where SDL_mixer allows it, and asks for any free channel when playing.
public struct Channel: RawRepresentable, Hashable, Sendable {
    public let rawValue: Int32
    public init(rawValue: Int32) { self.rawValue = rawValue }

    /// Every channel, or the first free channel when playing.
    public static let all = Channel(rawValue: -1)

    /// Play `chunk` on this channel, or on the first free one for `.all`, and return the
    /// channel used (Mix_PlayChannelTimed). `loops` is the number of extra plays, -1 forever.
    /// `ticks` limits the play time in milliseconds, -1 for no limit.
    /// Throws when no channel is free.
    @discardableResult
    public func play(_ chunk: Chunk, loops: Int32 = 0, ticks: Int32 = -1) throws -> Channel {
        let channel = Mix_PlayChannelTimed(rawValue, chunk.pointer, loops, ticks)
        try channel.sdlThrow(type: Channel.self)
        return Channel(rawValue: channel)
    }

    /// Like `play`, fading in over `ms` milliseconds (Mix_FadeInChannelTimed).
    @discardableResult
    public func fadeIn(_ chunk: Chunk, loops: Int32 = 0, ms: Int32, ticks: Int32 = -1) throws -> Channel {
        let channel = Mix_FadeInChannelTimed(rawValue, chunk.pointer, loops, ms, ticks)
        try channel.sdlThrow(type: Channel.self)
        return Channel(rawValue: channel)
    }

    /// Stop now (Mix_HaltChannel).
    public func halt() {
        Mix_HaltChannel(rawValue)
    }

    /// Fade out over `ms` milliseconds, then stop (Mix_FadeOutChannel). Returns the number of
    /// channels set to fade.
    @discardableResult
    public func fadeOut(ms: Int32) -> Int32 {
        Mix_FadeOutChannel(rawValue, ms)
    }

    /// Pause (Mix_Pause).
    public func pause() {
        Mix_Pause(rawValue)
    }

    /// Resume after `pause` (Mix_Resume).
    public func resume() {
        Mix_Resume(rawValue)
    }

    /// Whether the channel is playing, paused included (Mix_Playing). For `.all`, whether any is.
    public func isPlaying() -> Bool {
        Mix_Playing(rawValue) != 0
    }

    /// The channel's volume, 0...`Mixer.maxVolume` (Mix_Volume). For `.all`, the average.
    public func getVolume() -> Int32 {
        Mix_Volume(rawValue, -1)
    }

    /// Set the channel's volume, clamped to 0...`Mixer.maxVolume` (Mix_Volume).
    public func setVolume(_ volume: Int32) {
        Mix_Volume(rawValue, min(Mixer.maxVolume, max(0, volume)))
    }

    /// Set the left and right gains, 0...255, until changed (Mix_SetPanning). 255/255 removes
    /// the panning effect.
    public func setPanning(left: UInt8, right: UInt8) throws {
        guard Mix_SetPanning(rawValue, left, right) != 0 else {
            try Int32(-1).sdlThrow(type: Channel.self)
            return
        }
    }
}
