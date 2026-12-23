import Foundation
import XCTest
@testable import DocumentMessages

final class DocumentFingerprintTests: XCTestCase {
    private func hexadecimal(_ data: Data) -> String {
        data.map { String(format: "%02x", $0) }.joined()
    }

    func testLegacyPrefixAndPayloadVectors() {
        let vectors: [(String, Data, String)] = [
            ("", Data(), "6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d"),
            ("pdf", Data(), "00ae295a6a86b51d9db44f2b6893dc087077f0fea6c6f4a39056c4b352f57a18"),
            ("received-pdf", Data([0, 1, 255]), "35228dd9ca9d13edf28d5cc84d775c3b087448dc2fffbdfa48a3b06d06e32147"),
            ("text:1", Data([0, 1, 255]), "8a4f1f0ef6f1d15ce27f745d0ef196d3ef7dffe57ed0f40e88ee688aaede21d9"),
            ("native:7", Data([0, 1, 255]), "38f40a8e785af733277bf2a739df8801eaf2288096a3566933ef0d653c9d60dd"),
            ("日本語", Data([0, 1, 255]), "e4ef6368904bc1c2ef67f85284baec664ddb89de9e87e9a76a6cb5932d9520b4"),
            ("a\0b", Data([0, 1, 255]), "2d2bb22cf7f746a1bd07f140b2f575451f88f526f9c88c4ca2c621e4fa13e566"),
        ]
        for (prefix, payload, expected) in vectors {
            var hash = DocumentFingerprint(prefix: prefix)
            hash.update(payload)
            XCTAssertEqual(hexadecimal(hash.finalize()), expected)
        }
    }

    func testChunkedInputUsesBoundedCompleteReadsAndPreservesLegacyDigest() {
        let data = Data((0..<150000).map { UInt8($0 % 251) })
        var hash = DocumentFingerprint(prefix: "vision:71:197")
        var offsets: [Int] = [], lengths: [Int] = []
        XCTAssertTrue(hash.update(count: data.count) { offset, count in
            offsets.append(offset)
            lengths.append(count)
            return data[offset..<offset + count]
        })
        XCTAssertEqual(offsets, [0, 65536, 131072])
        XCTAssertEqual(lengths, [65536, 65536, 18928])
        XCTAssertEqual(hexadecimal(hash.finalize()), "faf8ba80df43b4373f9a5dd1dddafe61060e03206a27dadaeea8b910db81018b")
        var direct = DocumentFingerprint(prefix: "vision:71:197")
        direct.update(data)
        XCTAssertEqual(hash.finalize(), direct.finalize())
    }

    func testFailuresAndEmptyInput() {
        var hash = DocumentFingerprint(prefix: "pdf")
        var calls = 0
        for size in [-1, Int.max] {
            XCTAssertFalse(hash.update(count: size) { _, _ in calls += 1; return Data() })
        }
        XCTAssertTrue(hash.update(count: 0) { _, _ in calls += 1; return nil })
        XCTAssertEqual(calls, 0)
        XCTAssertEqual(hexadecimal(hash.finalize()), "00ae295a6a86b51d9db44f2b6893dc087077f0fea6c6f4a39056c4b352f57a18")
        XCTAssertFalse(hash.update(count: 2) { _, _ in nil })
        XCTAssertFalse(hash.update(count: 2) { _, _ in Data([1]) })
        XCTAssertFalse(hash.update(count: 2) { _, _ in Data([1, 2, 3]) })
        XCTAssertFalse(hash.update(count: DocumentFingerprint.chunkBytes + 1) { offset, count in
            offset == 0 ? Data(count: count) : nil
        })
        XCTAssertEqual(hexadecimal(hash.finalize()), "00ae295a6a86b51d9db44f2b6893dc087077f0fea6c6f4a39056c4b352f57a18")
    }

    func testMultipleTilesAndPartialLastTile() {
        var hash = DocumentFingerprint(prefix: "subject:71:197")
        let data = Data((0..<150000).map { UInt8($0 % 251) })
        for tile in [0..<65536, 65536..<131072, 131072..<150000] {
            let bytes = data[tile]
            XCTAssertTrue(hash.update(count: bytes.count) { offset, count in
                let start = bytes.startIndex + offset
                return bytes[start..<start + count]
            })
        }
        XCTAssertEqual(hexadecimal(hash.finalize()), "583bcae5859b09be63709920c51fb67aeac4de25941de40a7bded76f650106b2")
    }
}
