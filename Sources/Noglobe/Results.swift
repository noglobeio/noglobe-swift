import Foundation

/// A length of time, for example `.days(90)`.
public struct Lifetime: Sendable, Hashable {
    public let seconds: Int

    public static func seconds(_ count: Int) -> Lifetime { Lifetime(seconds: count) }
    public static func minutes(_ count: Int) -> Lifetime { Lifetime(count, times: 60) }
    public static func hours(_ count: Int) -> Lifetime { Lifetime(count, times: 3600) }
    public static func days(_ count: Int) -> Lifetime { Lifetime(count, times: 86400) }

    private init(seconds: Int) {
        self.seconds = seconds
    }

    private init(_ count: Int, times unit: Int) {
        let (product, overflow) = count.multipliedReportingOverflow(by: unit)
        seconds = overflow ? .max : product
    }

    /// The seconds, if they are inside of the limits.
    func checked(_ limits: ClosedRange<Int>) throws -> String {
        guard limits.contains(seconds) else {
            throw NoglobeError.argument("expiresIn must be \(limits.lowerBound) to \(limits.upperBound) seconds")
        }
        return String(seconds)
    }
}

/// What the server says about a file it has stored.
public struct UploadResult: Sendable, Hashable {
    public let etag: String
    /// Only in a bucket with versions.
    public let versionId: String?
    /// When the server deletes the file.
    public let expiresAt: Date?
}

/// What is known about a file.
public struct ObjectInfo: Sendable, Hashable {
    public let size: Int
    public let contentType: String?
    public let etag: String
    public let lastModified: Date?
    /// Only in a bucket with versions.
    public let versionId: String?
    /// When the server deletes the file.
    public let expiresAt: Date?
    /// The names are in lower case.
    public let metadata: [String: String]
}

/// One file of a list.
public struct ListedObject: Sendable, Hashable {
    public let key: String
    public let size: Int
    public let etag: String
    public let lastModified: Date?
}
