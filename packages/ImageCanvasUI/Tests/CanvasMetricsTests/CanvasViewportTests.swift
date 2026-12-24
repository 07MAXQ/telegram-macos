import CanvasMetrics
import Foundation
import XCTest

final class CanvasViewportTests: XCTestCase {
    private func check(_ point: CGPoint, _ x: Double, _ y: Double, _ message: String = "", line: UInt = #line) {
        XCTAssertEqual(Double(point.x), x, accuracy: 1e-9, message, line: line)
        XCTAssertEqual(Double(point.y), y, accuracy: 1e-9, message, line: line)
    }

    private func check(_ size: CGSize, _ width: Double, _ height: Double, line: UInt = #line) {
        check(CGPoint(x: size.width, y: size.height), width, height, line: line)
    }

    private func viewport(_ width: Double, _ height: Double, _ image: CGSize) -> CanvasViewport {
        CanvasViewport(size: CGSize(width: width, height: height), imageSize: image)
    }

    func testPhotoShrinksToFitAndNeverGrows() {
        let wide = viewport(500, 500, CGSize(width: 1000, height: 600))
        check(wide.contentFrame.size, 500, 300)
        check(wide.contentFrame.origin, 0, 100)
        XCTAssertEqual(Double(wide.scale), 0.5, accuracy: 1e-9)

        let tall = viewport(500, 400, CGSize(width: 600, height: 1000))
        check(tall.contentFrame.size, 240, 400)

        let small = viewport(500, 400, CGSize(width: 100, height: 80))
        check(small.contentFrame.size, 100, 80)
        check(small.contentFrame.origin, 200, 160)
        XCTAssertEqual(Double(small.scale), 1, accuracy: 1e-9)
    }

    func testImageEdgesAndHitTestingUseTheSameScaleAfterFractionalFit() {
        for (box, image) in [(CGSize(width: 50, height: 50), CGSize(width: 101, height: 19)),
                             (CGSize(width: 50, height: 50), CGSize(width: 19, height: 101))] {
            var canvas = CanvasViewport(size: box, imageSize: image)
            for zoom in [1.0, 1.7, 3.0] {
                canvas.setZoom(zoom, anchor: CGPoint(x: 12, y: 27))
                let frame = canvas.contentFrame
                let imageCorner = CGPoint(x: image.width, y: image.height)
                check(canvas.canvas(imageCorner), frame.maxX, frame.maxY)
                check(canvas.reference(CGPoint(x: frame.maxX, y: frame.maxY)), image.width, image.height)
                XCTAssertEqual(frame.width / frame.height, image.width / image.height, accuracy: 1e-9)
            }
        }
    }

    func testInvalidImageDimensionsDoNotDivideByZero() {
        for image in [CGSize.zero, CGSize(width: 0, height: 15), CGSize(width: CGFloat.infinity, height: 15)] {
            let canvas = viewport(100, 100, image)
            XCTAssertEqual(canvas.contentFrame.size, .zero)
            XCTAssertEqual(canvas.reference(canvas.center), .zero)
        }
    }

    func testEmptyCanvasKeepsFiniteGeometry() {
        let empty = viewport(0, 0, CGSize(width: 800, height: 600))
        for value in [empty.contentFrame.origin.x, empty.contentFrame.origin.y, empty.scale] {
            XCTAssertTrue(Double(value).isFinite)
        }
        XCTAssertGreaterThan(Double(empty.scale), 0)
    }

    func testReferenceAndCanvasPointsRoundTripAtEveryZoom() {
        var canvas = viewport(500, 500, CGSize(width: 1000, height: 600))
        for zoom in [1, 1.7, 3] {
            canvas.setZoom(CGFloat(zoom), anchor: CGPoint(x: 120, y: 210))
            let back = canvas.canvas(canvas.reference(CGPoint(x: 77, y: 133)))
            check(back, 77, 133)
        }
    }

    func testZoomKeepsThePointUnderTheAnchorAndStaysBetweenOneAndThree() {
        var canvas = viewport(500, 500, CGSize(width: 1000, height: 1000))
        let anchor = CGPoint(x: 200, y: 300), held = canvas.reference(anchor)
        canvas.setZoom(2, anchor: anchor)
        check(canvas.reference(anchor), Double(held.x), Double(held.y))
        canvas.setZoom(9, anchor: anchor)
        XCTAssertEqual(Double(canvas.zoom), 3)
        canvas.setZoom(0.2, anchor: anchor)
        XCTAssertEqual(Double(canvas.zoom), 1)
        check(canvas.contentFrame.origin, 0, 0)
    }

    func testScrollStopsAtThePhotoEdges() {
        var canvas = viewport(500, 500, CGSize(width: 1000, height: 1000))
        canvas.setZoom(2, anchor: nil)
        check(canvas.contentFrame.origin, -250, -250)
        canvas.scroll(40, -20)
        check(canvas.contentFrame.origin, -210, -270)
        canvas.scroll(5000, -5000)
        check(canvas.contentFrame.origin, 0, -500)
        canvas.scroll(-10, 10)
        check(canvas.contentFrame.origin, -10, -490)
    }

    func testAnAxisThatFitsStaysCenteredWhileTheOtherScrolls() {
        var canvas = viewport(500, 500, CGSize(width: 1000, height: 200))
        canvas.setZoom(2, anchor: nil)
        canvas.scroll(30, 30)
        check(canvas.contentFrame.origin, -220, 150)
    }
}
