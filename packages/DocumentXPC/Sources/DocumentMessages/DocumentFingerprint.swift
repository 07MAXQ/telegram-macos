import ContentDigest
import Foundation

public struct DocumentFingerprint {
    public static let chunkBytes = 64 * 1024
    private var hash = SHA256Digest()

    public init(prefix: String) {
        hash.update(Array(prefix.utf8) + [0])
    }

    public mutating func update(_ data: Data) {
        precondition(UInt64(data.count) <= UInt64(UInt32.max))
        hash.update(data)
    }

    public mutating func update(count: Int, read: (Int, Int) -> Data?) -> Bool {
        guard count >= 0, UInt64(count) <= UInt64(UInt32.max) else { return false }
        var next = hash
        var offset = 0
        while offset < count {
            let length = min(Self.chunkBytes, count - offset)
            guard let data = read(offset, length), data.count == length else { return false }
            next.update(data)
            offset += length
        }
        hash = next
        return true
    }

    public func finalize() -> Data { Data(hash.finalize()) }
}
