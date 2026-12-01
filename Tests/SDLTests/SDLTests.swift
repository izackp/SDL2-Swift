import XCTest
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

    static var allTests: [(String, (SDLTests) -> () -> Void)] = [
        ("testExample", testExample),
        ("testPerformanceCounterMeasuresElapsedTime", testPerformanceCounterMeasuresElapsedTime),
        ("testHintPriorityBlocksLowerPriority", testHintPriorityBlocksLowerPriority),
    ]
}
