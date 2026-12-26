import CryptoKit
import Foundation

/// An answer that is not a success.
public struct NoglobeError: Error, Sendable, CustomStringConvertible, LocalizedError {
    /// The HTTP status.
    public let status: Int
    /// Stable, for example `AccessDenied`.
    public let code: String
    public let message: String

    public var description: String { "\(message) (\(code), HTTP \(status))" }
    public var errorDescription: String? { description }
}

/// The content of an upload. A file is read while it is sent, not kept in memory.
public enum Payload: Sendable {
    case data(Data)
    case file(URL)
}

/// JSON that the description of the API leaves open.
public enum JSONValue: Codable, Sendable, Equatable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    public init(from decoder: any Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() {
            self = .null
        } else if let v = try? c.decode(Bool.self) {
            self = .bool(v)
        } else if let v = try? c.decode(Double.self) {
            self = .number(v)
        } else if let v = try? c.decode(String.self) {
            self = .string(v)
        } else if let v = try? c.decode([JSONValue].self) {
            self = .array(v)
        } else {
            self = .object(try c.decode([String: JSONValue].self))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let v): try c.encode(v)
        case .number(let v): try c.encode(v)
        case .string(let v): try c.encode(v)
        case .array(let v): try c.encode(v)
        case .object(let v): try c.encode(v)
        }
    }
}

/// Settings for an S3 SDK.
public struct S3Settings: Sendable, Equatable {
    public let endpoint: String
    public let region: String
    public let accessKeyId: String
    public let secretAccessKey: String
}

/// Client for the management API of noglobe. For objects, use the AWS SDK with the
/// settings from ``s3Settings(_:region:)``.
public actor Noglobe {
    private let origin: String
    private let session: URLSession
    private var cookie: String?
    private var csrf: String?

    /// - Parameter address: for example `https://storage.example.com`
    public init(_ address: String) throws {
        guard let u = URLComponents(string: address), let host = u.percentEncodedHost, !host.isEmpty,
              let scheme = u.scheme?.lowercased(), ["http", "https"].contains(scheme), u.user == nil
        else { throw NoglobeError(status: 0, code: "InvalidAddress", message: "the address must look like https://storage.example.com") }
        origin = "\(scheme)://\(host)" + (u.port.map { ":\($0)" } ?? "")
        let settings = URLSessionConfiguration.ephemeral
        settings.httpCookieStorage = nil
        settings.httpShouldSetCookies = false
        settings.httpCookieAcceptPolicy = .never
        settings.urlCache = nil
        settings.urlCredentialStorage = nil
        settings.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: settings, delegate: NoRedirects(), delegateQueue: nil)
    }

    deinit {
        session.finishTasksAndInvalidate()
    }

    /// Sign in. An account with a second factor needs one of the last three.
    @discardableResult
    public func login(user: String, password: String, totpSecret: String? = nil, code: String? = nil, recoveryCode: String? = nil) async throws -> Session {
        let s: Session = try await call("POST", "/auth/login", [], ["user": user, "password": password])
        guard s.status == "mfa_required" else { return s }
        let current = try totpSecret.map { try Self.totp($0) } ?? code
        guard current != nil || recoveryCode != nil else {
            throw NoglobeError(status: 401, code: "MfaRequired", message: "this account needs a second factor")
        }
        return try await call("POST", "/auth/mfa", [], ["code": current, "recovery_code": current == nil ? recoveryCode : nil])
    }

    /// End the session.
    public func logout() async throws {
        try await callEmpty("POST", "/auth/logout", [], [:])
        cookie = nil
        csrf = nil
    }

    /// Settings for an S3 SDK with this access key.
    public nonisolated func s3Settings(_ key: NewAccessKey, region: String = "us-east-1") -> S3Settings {
        S3Settings(endpoint: origin, region: region, accessKeyId: key.accessKeyId, secretAccessKey: key.secretKey)
    }

    /// The code of a TOTP secret in base32 at a time.
    public static func totp(_ secret: String, at time: Date = Date()) throws -> String {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var key = Data()
        var bits = 0
        var have = 0
        for c in secret.uppercased() where !" -=".contains(c) {
            guard let v = alphabet.firstIndex(of: c) else {
                throw NoglobeError(status: 0, code: "InvalidSecret", message: "the TOTP secret is not base32")
            }
            bits = (bits << 5 | v) & 0xfff
            have += 5
            if have >= 8 {
                have -= 8
                key.append(UInt8(truncatingIfNeeded: bits >> have))
            }
        }
        let counter = withUnsafeBytes(of: UInt64(time.timeIntervalSince1970 / 30).bigEndian) { Data($0) }
        let h = Array(HMAC<Insecure.SHA1>.authenticationCode(for: counter, using: SymmetricKey(data: key)))
        let from = Int(h[19] & 15)
        let n = h[from..<from + 4].reduce(UInt32(0)) { $0 << 8 | UInt32($1) } & 0x7fff_ffff
        return String(format: "%06d", n % 1_000_000)
    }

    // MARK: used by the generated calls

    typealias Query = [(String, String?)]
    typealias Body = [String: (any Encodable)?]

    static func path(_ template: String, _ values: String...) throws -> String {
        var rest = template[...]
        var out = ""
        for v in values {
            guard !v.isEmpty, let from = rest.firstIndex(of: "{"), let to = rest.firstIndex(of: "}") else {
                throw NoglobeError(status: 0, code: "EmptyName", message: "empty name in \(template)")
            }
            out += rest[..<from] + escape(v)
            rest = rest[rest.index(after: to)...]
        }
        return out + rest
    }

    func call<T: Decodable>(_ method: String, _ path: String, _ query: Query, _ body: Body?) async throws -> T {
        try JSONDecoder().decode(T.self, from: try await send(method, path, query, body))
    }

    func callEmpty(_ method: String, _ path: String, _ query: Query, _ body: Body?) async throws {
        _ = try await send(method, path, query, body)
    }

    func upload<T: Decodable>(_ method: String, _ path: String, _ query: Query, _ payload: Payload) async throws -> T {
        var r = try request(method, path, query)
        r.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        let answer: (Data, URLResponse)
        switch payload {
        case .data(let d): answer = try await session.upload(for: r, from: d)
        case .file(let f): answer = try await session.upload(for: r, fromFile: f)
        }
        return try JSONDecoder().decode(T.self, from: try read(answer.0, answer.1))
    }

    func download(_ method: String, _ path: String, _ query: Query) async throws -> URL {
        let (file, r) = try await session.download(for: try request(method, path, query))
        let status = accept(r)
        guard 200..<300 ~= status else {
            defer { try? FileManager.default.removeItem(at: file) }
            throw Self.failure(status, try Data(contentsOf: file))
        }
        return file
    }

    private func send(_ method: String, _ path: String, _ query: Query, _ body: Body?) async throws -> Data {
        var r = try request(method, path, query)
        if let body {
            let given = body.compactMapValues { v in (v as? any MaybeNil)?.isNil == true ? nil : v }
            r.httpBody = try JSONEncoder().encode(given.mapValues(AnyEncodable.init))
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, answer) = try await session.data(for: r)
        return try read(data, answer)
    }

    private func request(_ method: String, _ path: String, _ query: Query) throws -> URLRequest {
        let given = query.compactMap { k, v in v.map { "\(k)=\(Self.escape($0))" } }.joined(separator: "&")
        guard let url = URL(string: "\(origin)/_noglobe/v1\(path)" + (given.isEmpty ? "" : "?\(given)")) else {
            throw NoglobeError(status: 0, code: "InvalidAddress", message: "not an address: \(path)")
        }
        var r = URLRequest(url: url)
        r.httpMethod = method
        r.setValue(origin, forHTTPHeaderField: "Origin")
        if let cookie {
            r.setValue(cookie, forHTTPHeaderField: "Cookie")
        }
        if let csrf, method != "GET" {
            r.setValue(csrf, forHTTPHeaderField: "X-CSRF-Token")
        }
        return r
    }

    /// Takes over the session; returns the status.
    private func accept(_ r: URLResponse) -> Int {
        guard let r = r as? HTTPURLResponse else { return 0 }
        if let set = r.value(forHTTPHeaderField: "Set-Cookie") {
            cookie = set.split(separator: ";", maxSplits: 1).first.map(String.init)
        }
        return r.statusCode
    }

    private func read(_ data: Data, _ r: URLResponse) throws -> Data {
        let status = accept(r)
        guard 200..<300 ~= status else { throw Self.failure(status, data) }
        if let t = try? JSONDecoder().decode(Token.self, from: data) {
            csrf = t.csrf_token
        }
        return data.isEmpty ? Data("null".utf8) : data
    }

    private static func failure(_ status: Int, _ data: Data) -> NoglobeError {
        if let f = try? JSONDecoder().decode(Failure.self, from: data) {
            return NoglobeError(status: status, code: f.error, message: f.message)
        }
        // Not an answer of noglobe, perhaps that of a proxy.
        return NoglobeError(status: status, code: "Unknown", message: String(decoding: data.prefix(200), as: UTF8.self))
    }

    /// Everything but letters, digits and -._~, so + and / as well.
    private static func escape(_ s: String) -> String {
        s.utf8.map { b in
            switch b {
            case 0x30...0x39, 0x41...0x5a, 0x61...0x7a, 0x2d, 0x2e, 0x5f, 0x7e: return String(UnicodeScalar(b))
            default: return String(format: "%%%02X", Int(b))
            }
        }.joined()
    }
}

private struct Token: Decodable { let csrf_token: String }
private struct Failure: Decodable { let error: String; let message: String }

private struct AnyEncodable: Encodable {
    let value: (any Encodable)?
    func encode(to encoder: any Encoder) throws { try value?.encode(to: encoder) }
}

/// Finds a nil that is hidden in `any Encodable`.
private protocol MaybeNil { var isNil: Bool { get } }
extension Optional: MaybeNil { fileprivate var isNil: Bool { self == nil } }

/// The API never redirects; following one could give away the session.
private final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_: URLSession, task _: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse, newRequest _: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
