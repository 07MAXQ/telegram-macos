import MediaAssetRouting
import XCTest

final class MediaAssetRouteTests: XCTestCase {
    func testExistingExtensionUsesTheOriginalURLForAnUnprotectedFile() {
        let path = "/cache/video.final.mp4"
        let route = MediaAssetRoute.resolve(path: path, pathExtension: "mov", mimeType: "video/quicktime", isProtected: false)
        guard case let .file(url) = route else { return XCTFail("Expected a file URL") }
        XCTAssertTrue(url.isFileURL)
        XCTAssertEqual(url.path, path)
    }

    func testProtectedFileKeepsItsByteLoaderEvenWithAnExtension() {
        let route = MediaAssetRoute.resolve(path: "/cache/clip.mp4", pathExtension: "mov", mimeType: "video/mp4", isProtected: true)
        guard case let .byteLoader(url, contentType) = route else { return XCTFail("Expected the byte loader") }
        XCTAssertEqual(url.scheme, "tgmediabox")
        XCTAssertEqual(url.host, "local")
        XCTAssertEqual(url.path, "/cache/clip.mp4.mov")
        XCTAssertEqual(contentType, "public.mpeg-4")
    }

    func testExtensionlessFileUsesEscapedLoaderURLWithoutProbingProtection() {
        func probe() -> Bool { XCTFail("Extensionless assets already require the byte loader"); return false }
        let route = MediaAssetRoute.resolve(path: "cache/запись #1?", pathExtension: "wav", mimeType: nil, isProtected: probe())
        guard case let .byteLoader(url, contentType) = route else { return XCTFail("Expected the byte loader") }
        XCTAssertEqual(url.path, "/cache/запись #1?.wav")
        XCTAssertNil(url.query)
        XCTAssertNil(url.fragment)
        XCTAssertEqual(contentType, "com.microsoft.waveform-audio")
    }

    func testContentTypeUsesMimeThenExtensionThenMP4() {
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "mov"), "com.apple.quicktime-movie")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "mp4"), "public.mpeg-4")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "mp4", mimeType: "video/quicktime"), "com.apple.quicktime-movie")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "mov", mimeType: "video/mp4"), "public.mpeg-4")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "MOV", mimeType: "video/x-unknown"), "com.apple.quicktime-movie")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "m4a"), "com.apple.m4a-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "m4a", mimeType: "audio/mp4"), "public.mpeg-4-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil), "public.mpeg-4")
    }

    func testContentTypeResolvesPlayableMimeTypesAndExtensions() {
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "audio/mp3"), "public.mp3")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "audio/x-mpeg"), "public.mp3")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "audio/x-aac"), "public.aac-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "audio/vnd.wave"), "com.microsoft.waveform-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "audio/amr"), "org.3gpp.adaptive-multi-rate-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "audio/ac3"), "public.ac3-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "audio/basic"), "public.au-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "audio/3gpp"), "public.3gpp")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "video/avi"), "public.avi")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: nil, mimeType: "application/vnd.apple.mpegurl"), "public.m3u-playlist")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "amr"), "org.3gpp.adaptive-multi-rate-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "ac3"), "public.ac3-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "eac3"), "public.enhanced-ac3-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "mp2"), "public.mp2")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "m4b"), "com.apple.protected-mpeg-4-audio-b")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "m4r"), "com.apple.mpeg-4-ringtone")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "aifc"), "public.aifc-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "au"), "public.au-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "snd"), "public.au-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "adts"), "public.aac-audio")
        XCTAssertEqual(MediaAssetRoute.contentType(pathExtension: "audio/mp3"), "public.mpeg-4")
    }
}
