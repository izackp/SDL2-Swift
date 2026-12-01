//
//  Audio.swift
//
//
//  Created by Isaac Paul on 5/23/23.
//

import SDL2

/// Whether a device is playing (SDL_AudioStatus).
public typealias AudioStatus = SDL2.AudioStatus

/// An audio driver name. Open: the set depends on the platform and how SDL was built, so any
/// name works through `init(rawValue:)`.
public struct AudioDriver: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// Discards output and records silence. SDL only uses it when asked for by name.
    public static let dummy = AudioDriver(rawValue: "dummy")
    /// Writes output to a file. SDL only uses it when asked for by name.
    public static let disk = AudioDriver(rawValue: "disk")
}

/// A sample format (SDL_AudioFormat): bit size, signedness, float and byte order packed in a
/// UInt16. SDL defines the formats as macros (AUDIO_*), which API notes cannot reach.
public struct AudioFormat: RawRepresentable, Hashable, Sendable {
    public let rawValue: UInt16
    public init(rawValue: UInt16) { self.rawValue = rawValue }

    public static let u8 = AudioFormat(rawValue: 0x0008)
    public static let s8 = AudioFormat(rawValue: 0x8008)
    public static let u16LSB = AudioFormat(rawValue: 0x0010)
    public static let s16LSB = AudioFormat(rawValue: 0x8010)
    public static let u16MSB = AudioFormat(rawValue: 0x1010)
    public static let s16MSB = AudioFormat(rawValue: 0x9010)
    public static let s32LSB = AudioFormat(rawValue: 0x8020)
    public static let s32MSB = AudioFormat(rawValue: 0x9020)
    public static let f32LSB = AudioFormat(rawValue: 0x8120)
    public static let f32MSB = AudioFormat(rawValue: 0x9120)

    /// This machine's byte order (AUDIO_*SYS).
    #if _endian(little)
    public static let u16 = u16LSB, s16 = s16LSB, s32 = s32LSB, f32 = f32LSB
    #else
    public static let u16 = u16MSB, s16 = s16MSB, s32 = s32MSB, f32 = f32MSB
    #endif

    /// Bits per sample (SDL_AUDIO_BITSIZE).
    public var bitSize: Int { Int(rawValue & 0xFF) }
    /// SDL_AUDIO_ISFLOAT
    public var isFloat: Bool { rawValue & (1 << 8) != 0 }
    /// SDL_AUDIO_ISBIGENDIAN
    public var isBigEndian: Bool { rawValue & (1 << 12) != 0 }
    /// SDL_AUDIO_ISSIGNED
    public var isSigned: Bool { rawValue & (1 << 15) != 0 }
}

/// The format of an audio device's stream.
public struct AudioSpec: Hashable, Sendable {
    /// Sample frames per second.
    public var frequency: Int32
    public var format: AudioFormat
    /// 1 mono, 2 stereo, up to 8.
    public var channels: UInt8
    /// Buffer size in sample frames (samples divided by channels). A power of two.
    public var samples: UInt16

    public init(frequency: Int32, format: AudioFormat, channels: UInt8, samples: UInt16) {
        self.frequency = frequency
        self.format = format
        self.channels = channels
        self.samples = samples
    }
}

/// Which parts of the requested spec SDL may change when the device cannot match them
/// (SDL_AUDIO_ALLOW_*). A part not allowed to change is converted by SDL instead.
public struct AudioSpecChanges: OptionSet, Sendable {
    public let rawValue: Int32
    public init(rawValue: Int32) { self.rawValue = rawValue }

    public static let frequency = AudioSpecChanges(rawValue: 0x1)
    public static let format = AudioSpecChanges(rawValue: 0x2)
    public static let channels = AudioSpecChanges(rawValue: 0x4)
    public static let samples = AudioSpecChanges(rawValue: 0x8)
    public static let any: AudioSpecChanges = [.frequency, .format, .channels, .samples]
}

public extension SDL {

    /// The audio drivers built into SDL, in the order SDL tries them.
    static func audioDrivers() -> [AudioDriver] {
        return (0 ..< SDL_GetNumAudioDrivers()).compactMap { index in
            SDL_GetAudioDriver(index).map { AudioDriver(rawValue: String(cString: $0)) }
        }
    }

    /// The initialized audio driver (SDL_GetCurrentAudioDriver), or nil before audio is
    /// initialized.
    static func currentAudioDriver() -> AudioDriver? {
        guard let name = SDL_GetCurrentAudioDriver() else { return nil }
        return AudioDriver(rawValue: String(cString: name))
    }

    /// Initialize audio with a specific driver, or SDL's choice when nil (SDL_AudioInit).
    /// Restarts audio if it is already running. `initSubSystem(.audio)` is the usual path.
    static func initializeAudio(driver: AudioDriver? = nil) throws {
        let result = driver.map { SDL_AudioInit($0.rawValue) } ?? SDL_AudioInit(nil)
        try result.sdlThrow(type: SDL.self)
    }

    /// Shut down the audio driver and close every device (SDL_AudioQuit).
    static func quitAudio() {
        SDL_AudioQuit()
    }
}

/// An open audio device (SDL_OpenAudioDevice). Closed when released.
///
/// The device starts paused; call `setPaused(false)` to start it. It is fed in one of two ways:
/// - a callback, which SDL calls on its audio thread to fill (or, for capture, read) a buffer;
/// - a queue (`queue`/`dequeue`), when opened without a callback.
public final class AudioDevice {

    /// Fills the buffer with output, or reads captured input from it. Called on SDL's audio
    /// thread; it must not block. The buffer is `bufferSize` bytes in the device's `spec`.
    public typealias Callback = @Sendable (UnsafeMutableRawBufferPointer) -> Void

    /// The spec SDL opened, which differs from the request only where `allowedChanges` let it.
    public let spec: AudioSpec
    /// The byte value of silence for `spec.format`.
    public let silence: UInt8
    /// The callback buffer size in bytes.
    public let bufferSize: Int
    public let isCapture: Bool

    internal let id: SDL_AudioDeviceID
    // Kept alive while SDL may call it: the device closes in deinit, before this is released.
    private let callbackBox: CallbackBox?

    /// Open the device named `name` (from `deviceNames`), or the default device when nil.
    public init(name: String? = nil, capture: Bool = false, desired: AudioSpec, allowedChanges: AudioSpecChanges = [], callback: Callback? = nil) throws {
        let box = callback.map(CallbackBox.init)
        var request = SDL_AudioSpec()
        request.freq = desired.frequency
        request.format = desired.format.rawValue
        request.channels = desired.channels
        request.samples = desired.samples
        if let box {
            request.callback = forwardToCallback
            request.userdata = Unmanaged.passUnretained(box).toOpaque()
        }
        var obtained = SDL_AudioSpec()
        let iscapture: Int32 = capture ? 1 : 0
        let id = name.map { SDL_OpenAudioDevice($0, iscapture, &request, &obtained, allowedChanges.rawValue) }
            ?? SDL_OpenAudioDevice(nil, iscapture, &request, &obtained, allowedChanges.rawValue)
        guard id != 0 else {
            throw SDLError.current() ?? SDLError(errorMessage: "SDL could not open the audio device", debugInformation: nil)
        }
        self.id = id
        self.callbackBox = box
        self.isCapture = capture
        self.spec = AudioSpec(frequency: obtained.freq, format: AudioFormat(rawValue: obtained.format), channels: obtained.channels, samples: obtained.samples)
        self.silence = obtained.silence
        self.bufferSize = Int(obtained.size)
    }

    deinit {
        SDL_CloseAudioDevice(id)
    }

    /// The names of the output (or capture) devices. Throws when audio is not initialized.
    public static func deviceNames(capture: Bool = false) throws -> [String] {
        let iscapture: Int32 = capture ? 1 : 0
        let count = SDL_GetNumAudioDevices(iscapture)
        // SDL returns -1 without setting an error when audio is not initialized.
        try count.sdlThrow(type: AudioDevice.self, msg: "Audio is not initialized.")
        return try (0 ..< count).map { index in
            String(cString: try SDL_GetAudioDeviceName(index, iscapture).sdlThrow(type: AudioDevice.self))
        }
    }

    /// Pause or start the device (SDL_PauseAudioDevice). A paused output device plays silence.
    public func setPaused(_ paused: Bool) {
        SDL_PauseAudioDevice(id, paused ? 1 : 0)
    }

    public func status() -> AudioStatus {
        return SDL_GetAudioDeviceStatus(id)
    }

    /// Append output bytes in the device's format (SDL_QueueAudio). Throws for a device opened
    /// with a callback, or a capture device.
    public func queue(_ bytes: UnsafeRawBufferPointer) throws {
        try SDL_QueueAudio(id, bytes.baseAddress, UInt32(bytes.count)).sdlThrow(type: type(of: self))
    }

    /// Bytes queued for output, or captured and not yet dequeued (SDL_GetQueuedAudioSize).
    public func queuedByteCount() -> Int {
        return Int(SDL_GetQueuedAudioSize(id))
    }

    /// Drop all queued bytes (SDL_ClearQueuedAudio).
    public func clearQueue() {
        SDL_ClearQueuedAudio(id)
    }

    /// Move captured bytes into `buffer` (SDL_DequeueAudio). Returns the byte count moved,
    /// which is 0 for a device opened with a callback, or an output device.
    public func dequeue(into buffer: UnsafeMutableRawBufferPointer) -> Int {
        return Int(SDL_DequeueAudio(id, buffer.baseAddress, UInt32(buffer.count)))
    }

    /// Run `body` while the callback cannot run (SDL_LockAudioDevice), to change data it reads.
    public func withCallbackLocked<Result>(_ body: () throws -> Result) rethrows -> Result {
        SDL_LockAudioDevice(id)
        defer { SDL_UnlockAudioDevice(id) }
        return try body()
    }
}

// SDL_AudioCallback is a C function pointer, which cannot capture a closure; userdata carries
// the box holding it.
private final class CallbackBox {
    let callback: AudioDevice.Callback
    init(_ callback: @escaping AudioDevice.Callback) { self.callback = callback }
}

private let forwardToCallback: SDL_AudioCallback = { userdata, stream, length in
    guard let userdata else { return }
    let box = Unmanaged<CallbackBox>.fromOpaque(userdata).takeUnretainedValue()
    box.callback(UnsafeMutableRawBufferPointer(start: stream, count: Int(length)))
}
