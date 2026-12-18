//
//  Music.swift
//  SDL2_MixerSwift
//
//  Owner of a streamed `Mix_Music`.
//

import SDL2
import SDL2_Mixer
import SDL2Swift

/// A sound streamed while it plays (Mix_Music). SDL_mixer plays one music at a time, on its
/// own track beside the channels.
public final class Music {
    internal let pointer: OpaquePointer
    /// The stream SDL_mixer decodes from while playing. It is read lazily and not owned by
    /// SDL_mixer (`freesrc = 0`), so it lives as long as the music; `deinit` frees the music
    /// first, then this is released.
    private let source: RWops

    /// Open a music file (OGG, WAV, ...) from a stream (Mix_LoadMUS_RW).
    public init(rwops: RWops) throws {
        pointer = try Mix_LoadMUS_RW(rwops.stream, 0).sdlThrow(type: Music.self)
        source = rwops
    }

    /// Open a music file's bytes. The bytes are copied.
    public convenience init<Bytes: Collection>(bytes: Bytes) throws where Bytes.Element == UInt8 {
        try self.init(rwops: RWops(copying: bytes))
    }

    deinit {
        Mix_FreeMusic(pointer)
    }

    /// Play from the start, replacing any playing music (Mix_PlayMusic). `loops` is 0 (or 1)
    /// to play once, n > 1 to play n times, or -1 to repeat forever.
    public func play(loops: Int32 = 0) throws {
        try Mix_PlayMusic(pointer, loops).sdlThrow(type: Music.self)
    }

    /// Play from the start, fading in over `ms` milliseconds (Mix_FadeInMusic). `loops` is 0
    /// (or 1) to play once, n > 1 to play n times, or -1 to repeat forever.
    public func fadeIn(loops: Int32 = 0, ms: Int32) throws {
        try Mix_FadeInMusic(pointer, loops, ms).sdlThrow(type: Music.self)
    }

    /// Stop the music track now (Mix_HaltMusic).
    public static func halt() {
        Mix_HaltMusic()
    }

    /// Fade the music track out over `ms` milliseconds, then stop it (Mix_FadeOutMusic).
    /// Returns false when no music was playing.
    @discardableResult
    public static func fadeOut(ms: Int32) -> Bool {
        Mix_FadeOutMusic(ms) != 0
    }

    /// The music track's volume, 0...`Mixer.maxVolume` (Mix_VolumeMusic).
    public static func getVolume() -> Int32 {
        Mix_VolumeMusic(-1)
    }

    /// Set the music track's volume, clamped to 0...`Mixer.maxVolume` (Mix_VolumeMusic).
    public static func setVolume(_ volume: Int32) {
        Mix_VolumeMusic(min(Mixer.maxVolume, max(0, volume)))
    }

    /// Whether the music track is playing, paused music included (Mix_PlayingMusic).
    public static func isPlaying() -> Bool {
        Mix_PlayingMusic() != 0
    }

    /// Pause the music track (Mix_PauseMusic).
    public static func pause() {
        Mix_PauseMusic()
    }

    /// Resume the paused music track (Mix_ResumeMusic).
    public static func resume() {
        Mix_ResumeMusic()
    }
}
