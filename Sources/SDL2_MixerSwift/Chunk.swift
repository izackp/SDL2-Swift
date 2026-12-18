//
//  Chunk.swift
//  SDL2_MixerSwift
//
//  Owner of a decoded `Mix_Chunk`.
//

import SDL2
import SDL2_Mixer
import SDL2Swift

/// A sound fully decoded into memory (Mix_Chunk), played on a `Channel`. Freed on `deinit`;
/// SDL_mixer halts any channel still playing it first.
public final class Chunk {
    internal let pointer: UnsafeMutablePointer<Mix_Chunk>

    /// Decode a whole sound file (WAV, OGG, ...) from a stream (Mix_LoadWAV_RW). The stream is
    /// read completely here and can be released afterwards.
    public init(rwops: RWops) throws {
        pointer = try Mix_LoadWAV_RW(rwops.stream, 0).sdlThrow(type: Chunk.self)
    }

    /// Decode a sound file's bytes. The bytes are copied.
    public convenience init<Bytes: Collection>(bytes: Bytes) throws where Bytes.Element == UInt8 {
        try self.init(rwops: RWops(copying: bytes))
    }

    deinit {
        Mix_FreeChunk(pointer)
    }

    /// The chunk's own volume, 0...`Mixer.maxVolume` (Mix_VolumeChunk).
    public func getVolume() -> Int32 {
        Mix_VolumeChunk(pointer, -1)
    }

    /// Set the chunk's own volume, clamped to 0...`Mixer.maxVolume` (Mix_VolumeChunk).
    public func setVolume(_ volume: Int32) {
        Mix_VolumeChunk(pointer, min(Mixer.maxVolume, max(0, volume)))
    }

    /// The decoded length in bytes, in the device's format.
    public func byteCount() -> Int {
        Int(pointer.pointee.alen)
    }
}
