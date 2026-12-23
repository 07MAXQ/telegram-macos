import VideoThumbnailTiming
import XCTest

final class VideoThumbnailGeometryTests: XCTestCase {
    func testFractionalPixelsRoundUpAndKeepTheInclusiveLimit() throws {
        let geometry = try XCTUnwrap(VideoThumbnailGeometry(scaledSize: CGSize(width: 4096, height: 15.1)))
        XCTAssertEqual(geometry.pixels, CGSize(width: 4096, height: 16))
        XCTAssertEqual(VideoThumbnailGeometry(scaledSize: CGSize(width: 0.1, height: 1))?.pixels, CGSize(width: 1, height: 1))
    }

    func testInvalidSizesAreRejectedOnBothAxes() {
        for side in [CGFloat.zero, -1, .nan, .infinity, -.infinity, CGFloat(4096).nextUp] {
            XCTAssertNil(VideoThumbnailGeometry(scaledSize: CGSize(width: side, height: 1)))
            XCTAssertNil(VideoThumbnailGeometry(scaledSize: CGSize(width: 1, height: side)))
        }
    }

    func testAspectFitUsesTheLimitingSideAndRoundsDown() throws {
        let geometry = try XCTUnwrap(VideoThumbnailGeometry(scaledSize: CGSize(width: 103, height: 81)))
        XCTAssertEqual(geometry.aspectFit(sourceWidth: 200, sourceHeight: 125), CGSize(width: 103, height: 64))
        XCTAssertEqual(geometry.aspectFit(sourceWidth: 150, sourceHeight: 200), CGSize(width: 60, height: 81))
        XCTAssertEqual(geometry.aspectFit(sourceWidth: 10, sourceHeight: 10), CGSize(width: 81, height: 81))
    }

    func testThinImagesKeepOnePixelAndEmptySourcesAreRejected() throws {
        let geometry = try XCTUnwrap(VideoThumbnailGeometry(scaledSize: CGSize(width: 32, height: 32)))
        XCTAssertEqual(geometry.aspectFit(sourceWidth: 1, sourceHeight: 1024), CGSize(width: 1, height: 32))
        XCTAssertEqual(geometry.aspectFit(sourceWidth: 1024, sourceHeight: 1), CGSize(width: 32, height: 1))
        XCTAssertNil(geometry.aspectFit(sourceWidth: 0, sourceHeight: 10))
        XCTAssertNil(geometry.aspectFit(sourceWidth: 10, sourceHeight: -1))
    }
}
