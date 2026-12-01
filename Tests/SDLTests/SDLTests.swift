import XCTest
import SDL2
@testable import SDL2Swift

class SDLTests: XCTestCase {
    
    func testExample() {
        
        
    }

    func testPerformanceCounterMeasuresElapsedTime() {
        let frequency = PerformanceCounter.ticksPerSecond
        XCTAssertGreaterThan(frequency, 0)
        let start = PerformanceCounter.now()
        SDL.delay(milliseconds: 10)
        let end = PerformanceCounter.now()
        XCTAssertGreaterThanOrEqual(end.seconds(since: start), 0.009)
        XCTAssertEqual(start.nanoseconds(since: end), -end.nanoseconds(since: start))
        // One second of ticks is exactly one second, at any frequency.
        let later = PerformanceCounter(ticks: start.ticks + frequency)
        XCTAssertEqual(later.nanoseconds(since: start), 1_000_000_000)
    }


    func testHintPriorityBlocksLowerPriority() {
        let hint = Hint(rawValue: "SDL2SWIFT_TEST_HINT")
        XCTAssertNil(SDL.hint(hint))
        XCTAssertTrue(SDL.setHint(hint, "a", priority: .override))
        XCTAssertFalse(SDL.setHint(hint, "b"))
        XCTAssertEqual(SDL.hint(hint), "a")
        XCTAssertEqual(Hint.videoDriver.rawValue, "SDL_VIDEODRIVER")
    }

    func testPlatformInfo() throws {
        SDL_ClearError()
        let base = try SDL.basePath()
        XCTAssertEqual(base.last, "/")
        XCTAssertNil(SDL.currentVideoDriver())
        XCTAssertNotNil(SDL.environmentVariable("PATH"))
        XCTAssertNil(SDL.environmentVariable("SDL2SWIFT_UNSET_VARIABLE"))
    }

    func testNoErrorSetMeansNoError() {
        SDL_ClearError()
        XCTAssertNil(SDLError.current())
        _ = SDL_Error(SDL_ENOMEM) // SDL_SetError is variadic, unavailable in Swift
        XCTAssertEqual(SDLError.current()?.errorMessage, "Out of memory")
        XCTAssertNil(SDLError.current())
    }

    func testRGBA32IsRGBAInMemory() throws {
        let format = try PixelFormat(format: .rgba32)
        var pixel = SDL_MapRGBA(format.internalPointer, 1, 2, 3, 4)
        let bytes = withUnsafeBytes(of: &pixel) { Array($0) }
        XCTAssertEqual(bytes, [1, 2, 3, 4])
        let surface = try Surface(width: 1, height: 1, format: format)
        XCTAssertEqual(try surface.convertSurface(format: .argb8888).width, 1)
    }

    func testFillMapsColorThroughSurfaceFormat() throws {
        for format in [PixelFormat.Format.rgba32, .argb32] {
            let surface = try Surface(width: 1, height: 1, format: try PixelFormat(format: format))
            try surface.fill(color: Color(r: 1, g: 2, b: 3, a: 4))
            let bytes = try surface.withUnsafeMutableBytes { Array(UnsafeRawBufferPointer(start: $0, count: 4)) }
            XCTAssertEqual(bytes, format == .rgba32 ? [1, 2, 3, 4] : [4, 1, 2, 3])
        }
    }

    func testLogOutputReceivesMessages() {
        final class Received: @unchecked Sendable { var messages: [String] = [] }
        let received = Received()
        Log.setOutput { _, priority, text in
            if priority == .info { received.messages.append(text) }
        }
        Log.info(.application, "100% sure")
        Log.setOutput(nil)
        Log.info(.application, "after reset")
        XCTAssertEqual(received.messages, ["100% sure"])
    }

    func testAudioDeviceQueueAndCallback() throws {
        try SDL.initializeAudio(driver: .dummy)
        defer { SDL.quitAudio() }
        XCTAssertEqual(SDL.currentAudioDriver(), .dummy)
        let spec = AudioSpec(frequency: 48_000, format: .s16, channels: 2, samples: 512)

        let queued = try AudioDevice(desired: spec)
        XCTAssertEqual(queued.spec, spec)
        let bytes = [UInt8](repeating: 0, count: 64)
        try bytes.withUnsafeBytes { try queued.queue($0) }
        XCTAssertEqual(queued.queuedByteCount(), 64)

        final class Calls: @unchecked Sendable { var count = SDL_atomic_t() }
        let calls = Calls()
        let fed = try AudioDevice(desired: spec) { buffer in
            buffer.initializeMemory(as: UInt8.self, repeating: 0)
            SDL_AtomicAdd(&calls.count, 1)
        }
        XCTAssertThrowsError(try bytes.withUnsafeBytes { try fed.queue($0) })
        fed.setPaused(false)
        XCTAssertEqual(fed.status(), .playing)
        for _ in 0 ..< 200 where SDL_AtomicGet(&calls.count) == 0 { SDL.delay(milliseconds: 10) }
        XCTAssertGreaterThan(SDL_AtomicGet(&calls.count), 0)
    }

    static var allTests: [(String, (SDLTests) -> () throws -> Void)] = [
        ("testExample", testExample),
        ("testPerformanceCounterMeasuresElapsedTime", testPerformanceCounterMeasuresElapsedTime),
        ("testHintPriorityBlocksLowerPriority", testHintPriorityBlocksLowerPriority),
        ("testPlatformInfo", testPlatformInfo),
        ("testNoErrorSetMeansNoError", testNoErrorSetMeansNoError),
        ("testRGBA32IsRGBAInMemory", testRGBA32IsRGBAInMemory),
        ("testFillMapsColorThroughSurfaceFormat", testFillMapsColorThroughSurfaceFormat),
        ("testLogOutputReceivesMessages", testLogOutputReceivesMessages),
        ("testAudioDeviceQueueAndCallback", testAudioDeviceQueueAndCallback),
    ]
}
