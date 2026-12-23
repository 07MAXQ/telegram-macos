import Foundation

/// Validated pixel geometry shared by thumbnail generation and placeholder drawing.
package struct VideoThumbnailGeometry {
    private static let maximumSide: CGFloat = 4096
    package let pixels: CGSize

    package init?(scaledSize: CGSize) {
        guard scaledSize.width.isFinite, scaledSize.height.isFinite,
              scaledSize.width > 0, scaledSize.height > 0,
              scaledSize.width <= Self.maximumSide, scaledSize.height <= Self.maximumSide else { return nil }
        pixels = CGSize(width: ceil(scaledSize.width), height: ceil(scaledSize.height))
    }

    package func aspectFit(sourceWidth: Int, sourceHeight: Int) -> CGSize? {
        guard sourceWidth > 0, sourceHeight > 0 else { return nil }
        let width = CGFloat(sourceWidth), height = CGFloat(sourceHeight)
        let scale = min(pixels.width / width, pixels.height / height)
        return CGSize(width: max(1, floor(width * scale)), height: max(1, floor(height * scale)))
    }
}
