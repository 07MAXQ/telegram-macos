import AssetBytes
import Foundation
import MediaAssetRouting
import AVFoundation
import Postbox
import SwiftSignalKit
import TelegramMediaImages

private var mediaBoxAssetLoaderKey: UInt8 = 0

public func mediaBoxAsset(path: String, pathExtension: String, mimeType: String? = nil, options: [String: Any]? = nil) -> AVURLAsset {
    switch MediaAssetRoute.resolve(path: path, pathExtension: pathExtension, mimeType: mimeType, isProtected: MediaBoxContent.isProtected(path: path)) {
    case let .file(url):
        return AVURLAsset(url: url, options: options)
    case let .byteLoader(url, contentType):
        let asset = AVURLAsset(url: url, options: options)
        let loader = AssetByteLoader(label: "org.telegram.MediaBoxAssetResourceLoader", contentType: contentType) {
            MediaBoxContent.reader(path: path).map { reader in
                AssetByteLoader.Source(size: reader.contentSize) { reader.readData(offset: $0, count: $1) }
            }
        }
        loader.attach(to: asset)
        objc_setAssociatedObject(asset, &mediaBoxAssetLoaderKey, loader, .OBJC_ASSOCIATION_RETAIN)
        return asset
    }
}

func mediaBoxFirstFrame(path: String, maximumSize: CGSize) -> CGImage? {
    let asset = mediaBoxAsset(path: path, pathExtension: "mov")
    let generator = AVAssetImageGenerator(asset: asset)
    generator.maximumSize = maximumSize
    generator.appliesPreferredTrackTransform = true
    let time = CMTime(seconds: 0, preferredTimescale: asset.duration.timescale)
    return try? generator.copyCGImage(at: time, actualTime: nil)
}

public func videoFileScrubberThumbs(path: String, size: CGSize, count: Int) -> Signal<([CGImage], Bool), NoError> {
    return generateVideoScrubberThumbs(for: AVURLAsset(url: URL(fileURLWithPath: path)), composition: nil, size: size, count: count, gradually: true, blur: true)
}
