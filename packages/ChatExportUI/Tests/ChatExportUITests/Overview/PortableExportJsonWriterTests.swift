import Foundation
import XCTest
@testable import ChatExportUI

final class PortableExportJsonWriterTests: XCTestCase {
    func testLargeMultibyteStringKeepsItsExactBytes() throws {
        let directory = makeDirectory()
        let text = String(repeating: "Ж字🌍é", count: 200_000)
        let writer = ExportJsonWriter(baseURL: directory)
        try writer.begin(about: text)
        let url = writer.finish()
        XCTAssertNil(writer.writeError)
        XCTAssertTrue(try Data(contentsOf: url) == Data("{\n\"about\": \"\(text)\"\n}\n".utf8))
    }

    func testFirstFailureStaysReportedAndStopsTheFile() throws {
        let directory = makeDirectory()
        let writer = ExportJsonWriter(baseURL: directory)
        try writer.begin(about: "Чаты")
        let url = directory.appendingPathComponent("result.json")
        let written = try Data(contentsOf: url)
        let output = try OpenOutput(url)

        output.makeUnwritable()
        writer.writeSection("contacts", object: ["name": "Ж🌍"])
        let first = try XCTUnwrap(writer.writeError as NSError?)
        XCTAssertEqual(first.domain, NSPOSIXErrorDomain)
        XCTAssertEqual(first.code, Int(EBADF))

        output.restore()
        writer.beginChats(about: "Чаты")
        XCTAssertEqual(writer.finish().path, url.path)
        XCTAssertTrue(writer.writeError as NSError? === first)
        XCTAssertEqual(try Data(contentsOf: url), written)
    }

    private func makeDirectory() -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("ExportJsonWriterTests-\(UUID().uuidString)", isDirectory: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: directory) }
        return directory
    }
}

final class OpenOutput {
    private let descriptor: Int32
    private let original: Int32

    init(_ url: URL) throws {
        var file = stat()
        XCTAssertEqual(stat(url.path, &file), 0)
        let open = (0 ..< getdtablesize()).first { descriptor in
            var candidate = stat()
            return fstat(descriptor, &candidate) == 0 && candidate.st_dev == file.st_dev && candidate.st_ino == file.st_ino
        }
        descriptor = try XCTUnwrap(open)
        original = dup(descriptor)
        XCTAssertGreaterThanOrEqual(original, 0)
    }

    func makeUnwritable() {
        let readOnly = open("/dev/null", O_RDONLY)
        XCTAssertGreaterThanOrEqual(readOnly, 0)
        defer { close(readOnly) }
        XCTAssertEqual(dup2(readOnly, descriptor), descriptor)
    }

    func restore() {
        XCTAssertEqual(dup2(original, descriptor), descriptor)
    }

    deinit {
        close(original)
    }
}
