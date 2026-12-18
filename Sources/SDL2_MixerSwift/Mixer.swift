//
//  Mixer.swift
//  SDL2_MixerSwift
//
//  Swift wrapper for SDL_mixer's library and device functions.
//

import SDL2
import SDL2_Mixer
import SDL2Swift

/// MIX_INIT_* flags: the decoders `Mixer.initialize` loads. WAV needs no flag.
public struct MixerFormats: OptionSet, Sendable {
    public let rawValue: Int32
    public init(rawValue: Int32) { self.rawValue = rawValue }

    public static let flac = MixerFormats(rawValue: 0x01)
    public static let mod = MixerFormats(rawValue: 0x02)
    public static let mp3 = MixerFormats(rawValue: 0x08)
    public static let ogg = MixerFormats(rawValue: 0x10)
    public static let mid = MixerFormats(rawValue: 0x20)
    public static let opus = MixerFormats(rawValue: 0x40)
    public static let wavpack = MixerFormats(rawValue: 0x80)
}

/// The format SDL_mixer opened the device with (Mix_QuerySpec).
public struct MixerSpec: Hashable, Sendable {
    public let frequency: Int32
    public let format: AudioFormat
    public let channels: Int32

    public init(frequency: Int32, format: AudioFormat, channels: Int32) {
        self.frequency = frequency
        self.format = format
        self.channels = channels
    }
}

public enum Mixer {

    /// Load the decoders for `formats` (Mix_Init). Throws when any of them cannot load.
    public static func initialize(formats: MixerFormats) throws {
        let loaded = MixerFormats(rawValue: Mix_Init(formats.rawValue))
        guard loaded.isSuperset(of: formats) else {
            try Int32(-1).sdlThrow(type: Mixer.self)
            return
        }
    }

    /// Unload every decoder that `initialize` loaded (Mix_Quit).
    public static func quit() {
        Mix_Quit()
    }

    /// Open the default output device (Mix_OpenAudio). `chunkSize` is the buffer size in
    /// sample frames. SDL's audio subsystem is initialized if it is not already.
    public static func openAudio(frequency: Int32 = 48_000, format: AudioFormat = .s16,
                                 channels: Int32 = 2, chunkSize: Int32 = 1024) throws {
        try Mix_OpenAudio(frequency, format.rawValue, channels, chunkSize).sdlThrow(type: Mixer.self)
    }

    /// Close the device opened by `openAudio` (Mix_CloseAudio).
    public static func closeAudio() {
        Mix_CloseAudio()
    }

    /// The device's actual format (Mix_QuerySpec). Throws when the device is not open.
    public static func querySpec() throws -> MixerSpec {
        var frequency: Int32 = 0
        var format: UInt16 = 0
        var channels: Int32 = 0
        guard Mix_QuerySpec(&frequency, &format, &channels) != 0 else {
            // Mix_QuerySpec sets no SDL error when the device is closed.
            try Int32(-1).sdlThrow(type: Mixer.self, msg: "SDL_mixer has not opened the audio device")
            return MixerSpec(frequency: 0, format: AudioFormat(rawValue: 0), channels: 0)
        }
        return MixerSpec(frequency: frequency, format: AudioFormat(rawValue: format), channels: channels)
    }

    /// Set the number of mixing channels and return the new count (Mix_AllocateChannels).
    /// Channels past a smaller count are halted.
    @discardableResult
    public static func allocateChannels(_ count: Int32) -> Int32 {
        Mix_AllocateChannels(count)
    }

    /// The number of mixing channels (Mix_AllocateChannels(-1)).
    public static func channelCount() -> Int32 {
        Mix_AllocateChannels(-1)
    }

    /// The largest volume SDL_mixer accepts (MIX_MAX_VOLUME).
    public static let maxVolume: Int32 = 128
}
