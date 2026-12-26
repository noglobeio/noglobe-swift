import Foundation

/// Buckets, users, access keys, policies and the cluster.
///
/// ```swift
/// let admin = try NoglobeAdmin(endpoint: "https://console.example.com", accessKey: accessKey, secretKey: secretKey)
/// try await admin.createBucket(name: "statements")
/// ```
///
/// Many tasks can share one. For users, keys, policies and the cluster the access key needs
/// a policy of its own that allows the `iam:` or `admin:` actions.
public struct NoglobeAdmin: Sendable {
    private let connection: Connection

    /// - Parameter endpoint: The address of the console, like `https://console.example.com`.
    public init(endpoint: String, accessKey: String, secretKey: String, region: String = "us-east-1") throws {
        connection = try Connection(endpoint: endpoint, accessKey: accessKey, secretKey: secretKey, region: region)
    }

    /// Any call of the management API, for what has no method here.
    ///
    /// - Parameters:
    ///   - path: Like `/buckets/photos`. Names in it have to be percent-encoded.
    ///   - body: Sent as JSON.
    ///   - type: What the answer is read as.
    @discardableResult
    public func request<Answer: Decodable>(
        _ method: String, _ path: String, query: [String: String] = [:],
        body: (any Encodable & Sendable)? = nil, as type: Answer.Type = JSONValue.self
    ) async throws -> Answer {
        let isPath = path.utf8.allSatisfy { isLetterOrDigit($0) || "-._~%/".utf8.contains($0) }
        guard path.hasPrefix("/"), isPath, !path.utf8.split(separator: UInt8(ascii: "/")).contains(where: { isDots($0) }) else {
            throw NoglobeError.argument("the path must be like /buckets/photos")
        }
        let json = try body.map { try JSONEncoder().encode($0) }
        return try Self.decode(await send(method, path, query, json))
    }

    // MARK: Used by the generated calls

    typealias Query = [(String, String?)]
    typealias Body = [String: (any Encodable)?]

    static func path(_ template: String, _ values: String...) throws -> String {
        var values = values[...]
        return try template.components(separatedBy: "/").map { segment in
            guard segment.hasPrefix("{"), let value = values.popFirst() else { return segment }
            guard !value.isEmpty, !isDots(value.utf8) else {
                throw NoglobeError.argument("\(segment.dropFirst().dropLast()) is missing or not a name")
            }
            return percentEncoded(value)
        }.joined(separator: "/")
    }

    func call<Answer: Decodable>(_ method: String, _ path: String, _ query: Query, _ body: Body?) async throws -> Answer {
        try Self.decode(await send(method, path, Self.given(query), Self.encode(body)))
    }

    func callEmpty(_ method: String, _ path: String, _ query: Query, _ body: Body?) async throws {
        _ = try await send(method, path, Self.given(query), Self.encode(body))
    }

    private func send(_ method: String, _ path: String, _ query: [String: String], _ json: Data?) async throws -> Data {
        try await connection.send(Request(
            method: method, path: "/_noglobe/v1\(path)", query: query,
            headers: json == nil ? [:] : ["content-type": "application/json"],
            body: json.map(Request.Body.data) ?? .empty, canRepeat: method == "GET")
        ).body
    }

    private static func given(_ query: Query) -> [String: String] {
        Dictionary(uniqueKeysWithValues: query.compactMap { name, value in value.map { (name, $0) } })
    }

    static func encode(_ body: Body?) throws -> Data? {
        try body.map { try JSONEncoder().encode($0.compactMapValues { $0 }.mapValues(AnyEncodable.init)) }
    }

    private static func decode<Answer: Decodable>(_ json: Data) throws -> Answer {
        try JSONDecoder().decode(Answer.self, from: json.isEmpty ? Data("null".utf8) : json)
    }
}

private struct AnyEncodable: Encodable {
    let value: any Encodable
    func encode(to encoder: any Encoder) throws { try value.encode(to: encoder) }
}

/// Printing shows the address, never a key.
extension NoglobeAdmin: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "NoglobeAdmin(\(connection.endpoint.address))" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["endpoint": connection.endpoint.address]) }
}

/// JSON that the description of the API leaves open.
public enum JSONValue: Codable, Sendable, Equatable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    /// The value with this name in an object: `answer["tags"]?["team"]`.
    public subscript(name: String) -> JSONValue? {
        guard case .object(let values) = self else { return nil }
        return values[name]
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }
}
