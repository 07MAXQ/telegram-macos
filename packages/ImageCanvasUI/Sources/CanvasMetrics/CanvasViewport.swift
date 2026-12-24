import Foundation

public struct CanvasViewport {
    public var size: CGSize
    public let imageSize: CGSize
    public private(set) var zoom: CGFloat = 1
    private var offset = CGPoint()

    public init(size: CGSize, imageSize: CGSize) {
        self.size = size
        self.imageSize = imageSize.width > 0 && imageSize.height > 0 && imageSize.width.isFinite && imageSize.height.isFinite ? imageSize : .zero
    }

    private var scaled: CGSize {
        let scale = scale
        return CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
    }

    public var contentFrame: CGRect {
        func origin(_ side: CGFloat, _ content: CGFloat, _ offset: CGFloat) -> CGFloat {
            let centered = (side - content) / 2
            return content > side ? min(0, max(side - content, centered + offset)) : centered
        }
        let content = scaled
        return CGRect(origin: CGPoint(x: origin(size.width, content.width, offset.x), y: origin(size.height, content.height, offset.y)), size: content)
    }

    public var scale: CGFloat {
        guard imageSize != .zero else { return 1 }
        return zoom * min(1, max(1, size.width) / imageSize.width, max(1, size.height) / imageSize.height)
    }

    public var center: CGPoint { CGPoint(x: size.width / 2, y: size.height / 2) }

    public func reference(_ point: CGPoint) -> CGPoint {
        let origin = contentFrame.origin, scale = scale
        return CGPoint(x: (point.x - origin.x) / scale, y: (point.y - origin.y) / scale)
    }

    public func canvas(_ point: CGPoint) -> CGPoint {
        let origin = contentFrame.origin, scale = scale
        return CGPoint(x: origin.x + point.x * scale, y: origin.y + point.y * scale)
    }

    public mutating func setZoom(_ value: CGFloat, anchor: CGPoint?) {
        let anchor = anchor ?? center, held = reference(anchor)
        zoom = max(1, min(3, value))
        let content = scaled, scale = scale
        offset = CGPoint(x: anchor.x - held.x * scale - (size.width - content.width) / 2, y: anchor.y - held.y * scale - (size.height - content.height) / 2)
        clamp()
    }

    public mutating func scroll(_ dx: CGFloat, _ dy: CGFloat) {
        offset = CGPoint(x: offset.x + dx, y: offset.y + dy)
        clamp()
    }

    private mutating func clamp() {
        let content = scaled
        let shown = contentFrame.origin
        offset = CGPoint(x: shown.x - (size.width - content.width) / 2, y: shown.y - (size.height - content.height) / 2)
    }
}
