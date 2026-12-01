//
//  RWops.swift
//
//  Swift owner of an `SDL_RWops` stream.
//

import SDL2

/// A read-only SDL stream over a private copy of some bytes.
///
/// SDL consumers such as SDL_ttf read their stream lazily, long after the caller's buffer is
/// gone, so the stream copies the bytes and frees the copy when it closes. A consumer that
/// closes the stream itself (SDL `freesrc = 1`) takes it with `transferOwnership()`. A stream
/// that was never transferred closes on `deinit`.
///
/// The stream is an app-defined `SDL_AllocRW` stream with its own callbacks, not
/// `SDL_RWFromConstMem`. sdl2-compat (SDL2 on SDL3) backs `SDL_RWFromConstMem` with an SDL3
/// stream and leaves `hidden.mem` empty, so a stream built on that cannot own its memory.
public final class RWops {
    private var stream: UnsafeMutablePointer<SDL_RWops>?

    public init(copying bytes: UnsafeRawBufferPointer) throws {
        guard let source = bytes.baseAddress, bytes.count > 0 else {
            throw SDLError(errorMessage: "RWops needs at least 1 byte", debugInformation: nil)
        }
        let stream = try SDL_AllocRW().sdlThrow(type: RWops.self)
        let copy = UnsafeMutableRawPointer.allocate(byteCount: bytes.count, alignment: 1)
        copy.copyMemory(from: source, byteCount: bytes.count)
        let state = UnsafeMutablePointer<MemoryStreamState>.allocate(capacity: 1)
        state.initialize(to: MemoryStreamState(base: copy, count: bytes.count, position: 0))

        stream.pointee.type = SDL_RWOPS_UNKNOWN
        stream.pointee.hidden.unknown.data1 = UnsafeMutableRawPointer(state)
        stream.pointee.size = { context in
            guard let state = MemoryStreamState.of(context) else { return -1 }
            return Sint64(state.pointee.count)
        }
        stream.pointee.seek = { context, offset, whence in
            guard let state = MemoryStreamState.of(context) else { return -1 }
            let origin: Int
            switch whence {
            case RW_SEEK_SET: origin = 0
            case RW_SEEK_CUR: origin = state.pointee.position
            case RW_SEEK_END: origin = state.pointee.count
            default: return -1
            }
            let target = Int64(origin) + offset
            guard target >= 0, target <= Int64(state.pointee.count) else { return -1 }
            state.pointee.position = Int(target)
            return target
        }
        stream.pointee.read = { context, destination, size, maxCount in
            guard let state = MemoryStreamState.of(context), let destination, size > 0 else { return 0 }
            let available = state.pointee.count - state.pointee.position
            let objects = min(maxCount, available / size)
            let byteCount = objects * size
            destination.copyMemory(from: state.pointee.base + state.pointee.position, byteCount: byteCount)
            state.pointee.position += byteCount
            return objects
        }
        stream.pointee.write = { _, _, _, _ in 0 }
        stream.pointee.close = { context in
            guard let context else { return 0 }
            if let state = MemoryStreamState.of(context) {
                state.pointee.base.deallocate()
                state.deinitialize(count: 1)
                state.deallocate()
            }
            SDL_FreeRW(context)
            return 0
        }
        self.stream = stream
    }

    /// Gives the stream to a consumer that closes it. The `RWops` is empty afterwards.
    public func transferOwnership() throws -> UnsafeMutablePointer<SDL_RWops> {
        guard let stream else {
            throw SDLError(errorMessage: "RWops stream was already transferred", debugInformation: nil)
        }
        self.stream = nil
        return stream
    }

    deinit {
        if let stream { SDL_RWclose(stream) }
    }
}

/// The bytes and read position behind an `RWops` stream, kept in `hidden.unknown.data1`.
private struct MemoryStreamState {
    let base: UnsafeMutableRawPointer
    let count: Int
    var position: Int

    static func of(_ context: UnsafeMutablePointer<SDL_RWops>?) -> UnsafeMutablePointer<MemoryStreamState>? {
        context?.pointee.hidden.unknown.data1?.assumingMemoryBound(to: MemoryStreamState.self)
    }
}
