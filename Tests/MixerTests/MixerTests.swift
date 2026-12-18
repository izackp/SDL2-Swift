import XCTest
import Foundation
import SDL2Swift
@testable import SDL2_MixerSwift

/// Runs on SDL's dummy audio driver, so no sound device is needed.
final class MixerTests: XCTestCase {

    override func setUpWithError() throws {
        setenv("SDL_AUDIODRIVER", "dummy", 1)
        try SDL.initialize([.audio])
        try Mixer.initialize(formats: [.ogg])
        try Mixer.openAudio(frequency: 48_000, format: .s16, channels: 2, chunkSize: 1024)
    }

    override func tearDown() {
        Mixer.closeAudio()
        Mixer.quit()
        SDL.quit()
    }

    private func fixture(_ name: String) throws -> Data {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: nil, subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }

    func testOpenReportsSpec() throws {
        let spec = try Mixer.querySpec()
        XCTAssertEqual(spec.frequency, 48_000)
        XCTAssertEqual(spec.channels, 2)
        XCTAssertEqual(spec.format, .s16)
    }

    func testLoadsWavAndOggChunks() throws {
        let wav = try Chunk(bytes: fixture("tone.wav"))
        let ogg = try Chunk(bytes: fixture("tone.ogg"))
        // 0.25 s at 48 kHz, stereo S16 = 48_000 bytes, give or take decoder padding.
        XCTAssertEqual(Double(wav.byteCount()), 48_000, accuracy: 960)
        XCTAssertEqual(Double(ogg.byteCount()), 48_000, accuracy: 4_800)
    }

    func testBadBytesThrow() throws {
        XCTAssertThrowsError(try Chunk(bytes: fixture("bad.bin")))
        XCTAssertThrowsError(try Music(bytes: fixture("bad.bin")))
    }

    func testChannelPlayVolumePanAndHalt() throws {
        Mixer.allocateChannels(4)
        XCTAssertEqual(Mixer.channelCount(), 4)
        let chunk = try Chunk(bytes: fixture("tone.wav"))
        let channel = try Channel.all.play(chunk, loops: -1)
        XCTAssertTrue(channel.isPlaying())
        channel.setVolume(64)
        XCTAssertEqual(channel.getVolume(), 64)
        try channel.setPanning(left: 255, right: 64)
        channel.halt()
        XCTAssertFalse(channel.isPlaying())
    }

    func testMusicStreamsFromBytes() throws {
        let music = try Music(bytes: fixture("tone.ogg"))
        try music.play(loops: -1)
        XCTAssertTrue(Music.isPlaying())
        Music.setVolume(32)
        XCTAssertEqual(Music.getVolume(), 32)
        Music.halt()
        XCTAssertFalse(Music.isPlaying())
    }
}
