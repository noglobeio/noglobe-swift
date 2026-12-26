import Foundation

/// The server refused a request, or an argument cannot be right.
///
/// Without a connection the error is a `URLError`.
public struct NoglobeError: Error, Sendable, Equatable {
    /// The HTTP status; 0 if an argument was wrong and nothing was sent.
    public let status: Int
    /// Stable, for example `NoSuchKey` or `AccessDenied`; `InvalidArgument` if nothing was sent.
    public let code: String
    public let message: String
    /// Finds the request in the server's log. Empty for the management API.
    public let requestId: String

    public init(status: Int, code: String, message: String, requestId: String = "") {
        self.status = status
        self.code = code
        self.message = message
        self.requestId = requestId
    }

    static func argument(_ message: String) -> NoglobeError {
        NoglobeError(status: 0, code: "InvalidArgument", message: message)
    }
}

extension NoglobeError: LocalizedError, CustomStringConvertible {
    public var description: String {
        status == 0 ? message : "\(message) (\(code), HTTP \(status))"
    }

    public var errorDescription: String? { description }
}
