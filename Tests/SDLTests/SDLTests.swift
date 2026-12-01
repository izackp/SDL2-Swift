import XCTest
import SDL2
@testable import SDL2Swift

class SDLTests: XCTestCase {
    
    func testExample() {
        
        
    }

    func testPerformanceCounterMeasuresElapsedTime() {
        let frequency = SDL.PerformanceCounter.ticksPerSecond
        XCTAssertGreaterThan(frequency, 0)
        let start = SDL.PerformanceCounter.now()
        SDL.delay(milliseconds: 10)
        let end = SDL.PerformanceCounter.now()
        XCTAssertGreaterThanOrEqual(end.seconds(since: start), 0.009)
        XCTAssertEqual(start.nanoseconds(since: end), -end.nanoseconds(since: start))
        // One second of ticks is exactly one second, at any frequency.
        let later = SDL.PerformanceCounter(ticks: start.ticks + frequency)
        XCTAssertEqual(later.nanoseconds(since: start), 1_000_000_000)
    }


    func testHintPriorityBlocksLowerPriority() {
        let hint = SDL.Hint(rawValue: "SDL2SWIFT_TEST_HINT")
        XCTAssertNil(SDL.hint(hint))
        XCTAssertTrue(SDL.setHint(hint, "a", priority: .override))
        XCTAssertFalse(SDL.setHint(hint, "b"))
        XCTAssertEqual(SDL.hint(hint), "a")
        XCTAssertEqual(SDL.Hint.videoDriver.rawValue, "SDL_VIDEODRIVER")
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
            try surface.fill(color: SDL_Color(r: 1, g: 2, b: 3, a: 4))
            let bytes = try surface.withUnsafeMutableBytes { Array(UnsafeRawBufferPointer(start: $0, count: 4)) }
            XCTAssertEqual(bytes, format == .rgba32 ? [1, 2, 3, 4] : [4, 1, 2, 3])
        }
    }

    static var allTests: [(String, (SDLTests) -> () throws -> Void)] = [
        ("testExample", testExample),
        ("testPerformanceCounterMeasuresElapsedTime", testPerformanceCounterMeasuresElapsedTime),
        ("testHintPriorityBlocksLowerPriority", testHintPriorityBlocksLowerPriority),
        ("testPlatformInfo", testPlatformInfo),
        ("testNoErrorSetMeansNoError", testNoErrorSetMeansNoError),
        ("testRGBA32IsRGBAInMemory", testRGBA32IsRGBAInMemory),
        ("testFillMapsColorThroughSurfaceFormat", testFillMapsColorThroughSurfaceFormat),
    ]
}
