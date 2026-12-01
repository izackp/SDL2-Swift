//
//  RWops.swift
//
//  Swift owner of an `SDL_RWops` stream.
//

import SDL2

/// An SDL read/write stream over a private, fixed-size copy of some bytes.
///
/// The `RWops` owns the stream and the copy, and closes both on `deinit`. A consumer that
/// reads the stream lazily (SDL_ttf) must be opened with `freesrc = 0` and keep the `RWops`
/// alive for as long as it reads; `Font` does this by storing its source.
///
/// Writes overwrite the copy in place and stop at its end, like `SDL_RWFromMem`.
///
/// The stream is an app-defined `SDL_AllocRW` stream with its own callbacks, not
/// `SDL_RWFromMem`. sdl2-compat (SDL2 on SDL3) backs `SDL_RWFromMem` with an SDL3 stream and
/// leaves `hidden.mem` empty, so a stream built on that cannot own its memory.
public final class RWops {
    package let stream: UnsafeMutablePointer<SDL_RWops>

    /// Copies `bytes`. Accepts `[UInt8]`, `Data`, buffer pointers and any other byte collection.
    public init<Bytes: Collection>(copying bytes: Bytes) throws where Bytes.Element == UInt8 {
        guard !bytes.isEmpty else {
            throw SDLError(errorMessage: "RWops needs at least 1 byte", debugInformation: nil)
        }
        let stream = try SDL_AllocRW().sdlThrow(type: RWops.self)
        let copy = UnsafeMutableRawBufferPointer.allocate(byteCount: bytes.count, alignment: 1)
        copy.copyBytes(from: bytes)
        let state = UnsafeMutablePointer<MemoryStreamState>.allocate(capacity: 1)
        state.initialize(to: MemoryStreamState(base: copy.baseAddress!, count: copy.count, position: 0))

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
            let objects = min(maxCount, (state.pointee.count - state.pointee.position) / size)
            let byteCount = objects * size
            destination.copyMemory(from: state.pointee.base + state.pointee.position, byteCount: byteCount)
            state.pointee.position += byteCount
            return objects
        }
        stream.pointee.write = { context, source, size, count in
            guard let state = MemoryStreamState.of(context), let source, size > 0 else { return 0 }
            let objects = min(count, (state.pointee.count - state.pointee.position) / size)
            let byteCount = objects * size
            (state.pointee.base + state.pointee.position).copyMemory(from: source, byteCount: byteCount)
            state.pointee.position += byteCount
            return objects
        }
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

    deinit {
        SDL_RWclose(stream)
    }
}

/// The bytes and position behind an `RWops` stream, kept in `hidden.unknown.data1`.
private struct MemoryStreamState {
    let base: UnsafeMutableRawPointer
    let count: Int
    var position: Int

    static func of(_ context: UnsafeMutablePointer<SDL_RWops>?) -> UnsafeMutablePointer<MemoryStreamState>? {
        context?.pointee.hidden.unknown.data1?.assumingMemoryBound(to: MemoryStreamState.self)
    }
}
