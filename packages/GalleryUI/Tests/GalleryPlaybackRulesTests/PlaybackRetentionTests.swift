import XCTest
@testable import GalleryPlaybackRules

final class PlaybackRetentionTests: XCTestCase {
    func testDistantLoadedUnplayedVideoReleasesPlayer() {
        let retention = GalleryPlaybackRetention()
        retention.requestRelease(isLoaded: false, isPictureInPicture: false, isFullscreen: false, position: { (0, 30) }, release: { XCTFail() })
        retention.requestRelease(isLoaded: true, isPictureInPicture: false, isFullscreen: false, position: { (0, 30) }, release: { XCTAssertTrue(retention.isReleased) })
        XCTAssertEqual(retention.restore(), 0)
    }

    func testPictureInPictureAndFullscreenDoNotReleaseThePlayer() {
        let retention = GalleryPlaybackRetention()
        for (pip, fullscreen) in [(true, false), (false, true), (true, true)] {
            retention.requestRelease(isLoaded: true, isPictureInPicture: pip, isFullscreen: fullscreen,
                                     position: { XCTFail("Should not sample position"); return (0, 0) },
                                     release: { XCTFail("Should keep the player") })
        }
        XCTAssertNil(retention.restore())
    }

    func testVisiblePlayerDefersReleaseUntilHidden() {
        let retention = GalleryPlaybackRetention()
        retention.appeared()
        retention.requestRelease(isLoaded: true, isPictureInPicture: false, isFullscreen: false,
                                 position: { XCTFail("Should not sample position yet"); return (0, 0) },
                                 release: { XCTFail("Should defer release") })
        XCTAssertTrue(retention.disappeared())
        XCTAssertFalse(retention.disappeared())

        var releases = 0
        for _ in 0..<2 {
            retention.requestRelease(isLoaded: true, isPictureInPicture: false, isFullscreen: false,
                                     position: { (12, 30) }, release: { releases += 1 })
        }
        XCTAssertEqual(releases, 1)
        XCTAssertEqual(retention.restore(), 12)
        XCTAssertNil(retention.restore())
    }

    func testReturningToTheItemCancelsDeferredRelease() {
        let retention = GalleryPlaybackRetention()
        retention.appeared()
        retention.requestRelease(isLoaded: true, isPictureInPicture: false, isFullscreen: false,
                                 position: { XCTFail("Should not sample position yet"); return (0, 0) },
                                 release: { XCTFail("Should defer release") })
        retention.cancelPendingRelease()
        XCTAssertFalse(retention.disappeared())
    }

    func testResumeTimestampRestartsNearTheEndAndRejectsNonfiniteValues() {
        XCTAssertEqual(galleryPlaybackResumeTimestamp(timestamp: 29, duration: 30), 29)
        XCTAssertEqual(galleryPlaybackResumeTimestamp(timestamp: 29.5, duration: 30), 0)
        XCTAssertEqual(galleryPlaybackResumeTimestamp(timestamp: 31, duration: 30), 0)
        XCTAssertEqual(galleryPlaybackResumeTimestamp(timestamp: .nan, duration: 30), 0)
        XCTAssertEqual(galleryPlaybackResumeTimestamp(timestamp: 1, duration: .infinity), 0)
    }
}
