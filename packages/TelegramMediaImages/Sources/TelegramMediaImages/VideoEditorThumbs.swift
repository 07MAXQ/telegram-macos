import SwiftSignalKit
import Foundation
import LoomUI
import VideoThumbnailTiming

private func videoEditorThumbnailImage(_ image: CGImage, geometry: VideoThumbnailGeometry, blurred: Bool) -> CGImage? {
    guard let size = geometry.aspectFit(sourceWidth: image.width, sourceHeight: image.height) else { return nil }
    var drawing = LoomPictureDrawing(size: size, space: CGColorSpaceCreateDeviceRGB())
    drawing.draw(image, in: drawing.bounds, quality: .high)
    guard let thumbnail = drawing.image() else { return nil }
    return blurred ? blurredImage(thumbnail, radius: 15, iterations: 1) : thumbnail
}

public protocol VideoThumbnailSource {
    typealias Time = (value: Int64, timescale: Int32)
    typealias Reply = (Int64, Int32, Int64, CGImage?) -> Void
    var duration: Time? { get }
    func thumbnailTime(at seconds: Double) -> Time?
    func generate(size: CGSize, ticks: [Int64], timescale: Int32, reply: @escaping Reply) -> () -> Void
}

public extension VideoThumbnailSource {
    private func request(size: CGSize, count: Int, seconds: Double? = nil, gradually: Bool, update: @escaping ([CGImage?], Bool) -> Void) -> Disposable {
        let request = VideoThumbnailRequest<CGImage>(gradually: gradually, requests: {
            if let seconds {
                guard let time = self.thumbnailTime(at: seconds) else { return nil }
                return VideoThumbnailRequests(ticks: [time.value], timescale: time.timescale)
            }
            guard let duration = self.duration, let schedule = VideoThumbnailSchedule(durationTicks: duration.value, timescale: duration.timescale, count: count) else { return nil }
            return VideoThumbnailRequests(ticks: schedule.ticks, timescale: schedule.timescale)
        }, generate: { requests, reply in
            self.generate(size: size, ticks: requests.ticks, timescale: requests.timescale, reply: reply)
        }, update: update)
        return ActionDisposable { request.cancel() }
    }

    func scrubber(size: CGSize, count: Int, gradually: Bool, blur: Bool) -> Signal<([CGImage], Bool), NoError> {
        return Signal { subscriber in
            guard let geometry = VideoThumbnailGeometry(scaledSize: size.multipliedByScreenScale()), count > 0, count <= VideoThumbnailSchedule.maximumCount else {
                subscriber.putNext(([], true))
                subscriber.putCompletion()
                return EmptyDisposable
            }
            var placeholder: CGImage?
            return self.request(size: geometry.pixels, count: count, gradually: gradually) { images, complete in
                let frames = filledVideoThumbnails(images) { first in
                    if blur, placeholder == nil { placeholder = videoEditorThumbnailImage(first, geometry: geometry, blurred: true) ?? first }
                    return placeholder
                }
                subscriber.putNext((frames, complete))
                if complete { subscriber.putCompletion() }
            }
        }
    }

    func avatarPreview(highSize: CGSize, lowSize: CGSize, at seconds: Double) -> Signal<(CGImage?, CGImage?), NoError> {
        return Signal { subscriber in
            guard let high = VideoThumbnailGeometry(scaledSize: highSize.multipliedByScreenScale()),
                  let low = VideoThumbnailGeometry(scaledSize: lowSize.multipliedByScreenScale()),
                  seconds.isFinite, seconds >= 0 else {
                subscriber.putNext((nil, nil))
                subscriber.putCompletion()
                return EmptyDisposable
            }
            return self.request(size: high.pixels, count: 1, seconds: seconds, gradually: false) { images, _ in
                let image = images.first ?? nil
                let thumbnail = image.flatMap { videoEditorThumbnailImage($0, geometry: low, blurred: false) }
                subscriber.putNext((image, thumbnail))
                subscriber.putCompletion()
            }
        }
    }
}
