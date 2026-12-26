import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Scheme, host and port of a server.
struct Origin: Sendable {
    /// `https://files.example.com`
    let address: String
    /// As in the header `Host`: with the port unless it is the usual one.
    let host: String

    init(_ address: String, name: String = "endpoint") throws {
        guard let parts = URLComponents(string: address),
              let scheme = parts.scheme?.lowercased(), ["http", "https"].contains(scheme),
              let host = parts.percentEncodedHost?.lowercased(), !host.isEmpty, !host.contains("%"),
              parts.user == nil, parts.password == nil, ["", "/"].contains(parts.percentEncodedPath),
              parts.percentEncodedQuery == nil, parts.percentEncodedFragment == nil,
              1...65535 ~= parts.port ?? 443
        else { throw NoglobeError.argument("\(name) must be like https://files.example.com") }
        let port = parts.port == (scheme == "https" ? 443 : 80) ? nil : parts.port
        self.host = host + (port.map { ":\($0)" } ?? "")
        self.address = "\(scheme)://\(self.host)"
    }
}

struct Request: Sendable {
    enum Body: Sendable {
        case empty
        case data(Data)
        case file(URL)
    }

    var method: String
    /// Encoded, as it is signed and sent.
    var path: String
    var query: [String: String] = [:]
    /// The names are in lower case.
    var headers: [String: String] = [:]
    var body = Body.empty
    /// If it does no harm to send it twice.
    var canRepeat = true
}

/// Signs and sends; what both clients have in common.
final class Connection: Sendable {
    let endpoint: Origin
    let signer: Signer
    private let session: URLSession
    private let queue = RequestQueue(limit: 32)

    init(endpoint: String, accessKey: String, secretKey: String, region: String) throws {
        guard !accessKey.isEmpty, !secretKey.isEmpty else { throw NoglobeError.argument("accessKey and secretKey are needed") }
        self.endpoint = try Origin(endpoint)
        signer = Signer(accessKey: accessKey, secretKey: secretKey, region: region)
        let settings = URLSessionConfiguration.ephemeral
        settings.httpCookieStorage = nil
        settings.urlCache = nil
        settings.urlCredentialStorage = nil
        settings.requestCachePolicy = .reloadIgnoringLocalCacheData
        settings.timeoutIntervalForRequest = 60  // Without any data, not for a whole transfer.
        settings.httpMaximumConnectionsPerHost = queue.limit
        session = URLSession(configuration: settings)
    }

    deinit {
        session.finishTasksAndInvalidate()
    }

    func link(_ method: String, _ path: String, on origin: Origin, expiresIn: String, query: [String: String], at time: Date) throws -> URL {
        let query = signer.signedQuery(method: method, path: path, host: origin.host, expiresIn: expiresIn, query: query, at: time)
        return try Self.url("\(origin.address)\(path)?\(query)")
    }

    @discardableResult
    func send(_ request: Request) async throws -> (body: Data, response: HTTPURLResponse) {
        try await attempt(request) { [session] signed in
            let (body, response): (Data, URLResponse)
            switch request.body {
            case .empty: (body, response) = try await session.data(for: signed, delegate: NoRedirects())
            case .data(let data): (body, response) = try await session.upload(for: signed, from: data, delegate: NoRedirects())
            case .file(let file): (body, response) = try await session.upload(for: signed, fromFile: file, delegate: NoRedirects())
            }
            if request.method != "HEAD" {
                try Self.checkSize(body.count, response)
            }
            return (body, response)
        }
    }

    /// The file appears only when it is complete.
    func download(_ request: Request, to file: URL) async throws {
        let part = file.deletingLastPathComponent().appendingPathComponent("noglobe-\(UUID().uuidString).part")
        // Fails before the transfer if nothing can be written here, and has the usual permissions.
        try Data().write(to: part, options: .withoutOverwriting)
        defer { try? FileManager.default.removeItem(at: part) }
        let permissions = try FileManager.default.attributesOfItem(atPath: part.path)[.posixPermissions]

        _ = try await attempt(request) { [session] signed in
            let (received, response) = try await session.download(for: signed, delegate: NoRedirects())
            defer { try? FileManager.default.removeItem(at: received) }
            guard Self.isSuccess(response) else { return (try Data(contentsOf: received), response) }
            let size = try FileManager.default.attributesOfItem(atPath: received.path)[.size] as? Int
            try Self.checkSize(size ?? 0, response)
            try FileManager.default.removeItem(at: part)
            try FileManager.default.moveItem(at: received, to: part)
            return (Data(), response)
        }

        if let permissions {
            try FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: part.path)
        }
        let written = try FileHandle(forUpdating: part)
        try written.synchronize()
        try written.close()
        guard rename(part.path, file.path) == 0 else {
            throw CocoaError(.fileWriteUnknown, userInfo: [
                NSFilePathErrorKey: file.path, NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(errno)),
            ])
        }
    }

    private func attempt(
        _ request: Request, _ transfer: @Sendable (URLRequest) async throws -> (Data, URLResponse)
    ) async throws -> (body: Data, response: HTTPURLResponse) {
        let payload: [UInt8]
        switch request.body {
        case .empty: payload = sha256(Data())
        case .data(let data): payload = sha256(data)
        case .file(let file): payload = try await sha256(contentsOf: file)
        }
        var pause = 0.2
        var left = request.canRepeat ? 2 : 0
        while true {
            do {
                let (body, response) = try await queue.run { try await transfer(self.sign(request, payload: hex(payload))) }
                guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
                if Self.isSuccess(response) { return (body, response) }
                guard left > 0, [500, 502, 503, 504].contains(response.statusCode) else {
                    throw Self.failure(response, request.method == "HEAD" ? Data() : body)
                }
            } catch let error as URLError where left > 0 && error.code != .cancelled {
                // No connection, or it broke.
            }
            try await Task.sleep(nanoseconds: UInt64(pause * .random(in: 0.5...1.5) * 1e9))
            pause *= 3
            left -= 1
        }
    }

    private func sign(_ request: Request, payload: String) throws -> URLRequest {
        let query = queryText(request.query)
        var signed = URLRequest(url: try Self.url(endpoint.address + request.path + (query.isEmpty ? "" : "?\(query)")))
        signed.httpMethod = request.method
        signed.allHTTPHeaderFields = signer.signedHeaders(
            method: request.method, path: request.path, query: query, host: endpoint.host, headers: request.headers, payload: payload)
        return signed
    }

    /// An address that is exactly this text, because this text is signed.
    private static func url(_ text: String) throws -> URL {
        guard let url = URL(string: text), url.absoluteString == text else { throw NoglobeError.argument("this is not an address") }
        return url
    }

    private static func isSuccess(_ response: URLResponse) -> Bool {
        (response as? HTTPURLResponse).map { 200..<300 ~= $0.statusCode } ?? false
    }

    private static func checkSize(_ size: Int, _ response: URLResponse) throws {
        guard let response = response as? HTTPURLResponse,
              response.value(forHTTPHeaderField: "content-encoding") == nil,  // Unpacked, so of another size.
              let expected = response.value(forHTTPHeaderField: "content-length")
        else { return }
        guard Int(expected) == size else { throw URLError(.networkConnectionLost) }
    }

    /// The S3 API answers in XML, the management API in JSON, a proxy perhaps in HTML.
    private static func failure(_ response: HTTPURLResponse, _ body: Data) -> NoglobeError {
        struct Answer: Decodable {
            var error: String?
            var message: String?
        }
        let status = response.statusCode
        let text = String(decoding: body, as: UTF8.self)
        let json = try? JSONDecoder().decode(Answer.self, from: body)
        let usual = [403: "AccessDenied", 404: "NotFound", 412: "PreconditionFailed"]
        return NoglobeError(
            status: status,
            code: json?.error ?? element("Code", in: text) ?? usual[status] ?? "Unknown",
            message: json?.message ?? element("Message", in: text) ?? HTTPURLResponse.localizedString(forStatusCode: status),
            requestId: response.value(forHTTPHeaderField: "x-amz-request-id") ?? "")
    }
}

/// Lets a number of requests run at the same time. More of them would wait inside of
/// `URLSession`, where the time limit runs and the signature gets old.
private actor RequestQueue {
    let limit: Int
    private var running = 0
    private var waiting: [CheckedContinuation<Void, Never>] = []

    init(limit: Int) {
        self.limit = limit
    }

    func run<Answer: Sendable>(_ work: @Sendable () async throws -> Answer) async throws -> Answer {
        if running < limit {
            running += 1
        } else {
            await withCheckedContinuation { waiting.append($0) }
        }
        defer {
            if waiting.isEmpty {
                running -= 1
            } else {
                waiting.removeFirst().resume()  // The next one takes this place.
            }
        }
        return try await work()
    }
}

/// At another address the signature would be wrong and the data somewhere else.
private final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _: URLSession, task _: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse, newRequest _: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}
