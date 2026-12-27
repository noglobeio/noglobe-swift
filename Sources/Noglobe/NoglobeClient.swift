import Foundation

/// Files and links, for applications.
///
/// ```swift
/// let storage = try NoglobeClient(endpoint: "https://files.example.com", accessKey: accessKey, secretKey: secretKey)
/// try await storage.upload(bucket: "statements", key: "a.pdf", data: pdf, expiresIn: .days(90))
/// let link = try storage.createLink(bucket: "statements", key: "a.pdf", expiresIn: .days(30))
/// ```
///
/// Many tasks can share one client. The secret key belongs on a server, never into an app
/// that people install.
public struct NoglobeClient: Sendable {
    private let connection: Connection
    private let publicOrigin: Origin

    /// - Parameters:
    ///   - endpoint: The S3 address, like `https://files.example.com`.
    ///   - publicEndpoint: The address in links, if people reach the server under another one.
    public init(endpoint: String, accessKey: String, secretKey: String, region: String = "us-east-1", publicEndpoint: String? = nil) throws {
        connection = try Connection(endpoint: endpoint, accessKey: accessKey, secretKey: secretKey, region: region)
        publicOrigin = try publicEndpoint.map { try Origin($0, name: "publicEndpoint") } ?? connection.endpoint
    }

    /// Stores data, at most 5 GiB.
    ///
    /// - Parameters:
    ///   - contentType: Comes from the ending of the key if it is not given.
    ///   - metadata: Names of letters, digits and `-`, and values of plain ASCII text.
    ///   - expiresIn: The server deletes the file then: 60 seconds to 3650 days.
    ///   - overwrite: With `false`, the error `PreconditionFailed` if the key exists.
    @discardableResult
    public func upload(
        bucket: String, key: String, data: Data,
        contentType: String? = nil, metadata: [String: String] = [:], expiresIn: Lifetime? = nil, overwrite: Bool = true
    ) async throws -> UploadResult {
        try await upload(.data(data), bucket, key, contentType, metadata, expiresIn, overwrite)
    }

    /// Stores a file, at most 5 GiB. It is never in memory as a whole. The options are
    /// those of ``upload(bucket:key:data:contentType:metadata:expiresIn:overwrite:)``.
    @discardableResult
    public func uploadFile(
        bucket: String, key: String, file: URL,
        contentType: String? = nil, metadata: [String: String] = [:], expiresIn: Lifetime? = nil, overwrite: Bool = true
    ) async throws -> UploadResult {
        guard file.isFileURL else { throw NoglobeError.argument("file must be the URL of a file") }
        return try await upload(.file(file), bucket, key, contentType, metadata, expiresIn, overwrite)
    }

    /// The content, in memory. For large files use ``downloadFile(bucket:key:file:)``.
    public func download(bucket: String, key: String) async throws -> Data {
        try await connection.send(Request(method: "GET", path: objectPath(bucket, key))).body
    }

    /// Downloads into a file, which appears only when it is complete. It replaces another one.
    public func downloadFile(bucket: String, key: String, file: URL) async throws {
        guard file.isFileURL else { throw NoglobeError.argument("file must be the URL of a file") }
        try await connection.download(Request(method: "GET", path: objectPath(bucket, key)), to: file)
    }

    public func getInfo(bucket: String, key: String) async throws -> ObjectInfo {
        let response = try await connection.send(Request(method: "HEAD", path: objectPath(bucket, key))).response
        let prefix = "x-amz-meta-"
        var metadata: [String: String] = [:]
        for case (let name as String, let value as String) in response.allHeaderFields where name.lowercased().hasPrefix(prefix) {
            metadata[String(name.lowercased().dropFirst(prefix.count))] = value
        }
        return ObjectInfo(
            size: response.value(forHTTPHeaderField: "content-length").flatMap { Int($0) } ?? 0,
            contentType: response.value(forHTTPHeaderField: "content-type"),
            etag: response.value(forHTTPHeaderField: "etag") ?? "",
            lastModified: httpDate(response.value(forHTTPHeaderField: "last-modified")),
            versionId: response.value(forHTTPHeaderField: "x-amz-version-id"),
            expiresAt: unixDate(response.value(forHTTPHeaderField: "x-noglobe-expires-at")),
            metadata: metadata)
    }

    public func exists(bucket: String, key: String) async throws -> Bool {
        do {
            try await connection.send(Request(method: "HEAD", path: objectPath(bucket, key)))
            return true
        } catch let error as NoglobeError where error.status == 404 {
            return false
        }
    }

    /// Also succeeds if there is nothing.
    public func delete(bucket: String, key: String) async throws {
        try await connection.send(Request(method: "DELETE", path: objectPath(bucket, key)))
    }

    /// Every file whose key begins with the prefix: `for try await file in storage.list(bucket: "photos")`.
    public func list(bucket: String, prefix: String = "") -> ObjectList {
        ObjectList(connection: connection, bucket: bucket, prefix: prefix)
    }

    /// A link that anybody who has it can open until it ends. Computed here, without the server.
    ///
    /// - Parameters:
    ///   - expiresIn: 1 second to 366 days.
    ///   - downloadAs: The browser saves the file under this name instead of showing it.
    public func createLink(bucket: String, key: String, expiresIn: Lifetime, downloadAs: String? = nil) throws -> URL {
        try createLink(bucket: bucket, key: key, expiresIn: expiresIn, downloadAs: downloadAs, now: Date())
    }

    func createLink(bucket: String, key: String, expiresIn: Lifetime, downloadAs: String?, now: Date) throws -> URL {
        try connection.link(
            "GET", objectPath(bucket, key), on: publicOrigin, expiresIn: expiresIn.checked(1...366 * 86400),
            query: downloadAs.map { ["response-content-disposition": attachment(named: $0)] } ?? [:], at: now)
    }

    /// A link that takes the content with a `PUT`. Until it ends it can be used again, and
    /// replaces the file then.
    ///
    /// - Parameter expiresIn: 1 second to 7 days.
    public func createUploadLink(bucket: String, key: String, expiresIn: Lifetime) throws -> URL {
        try connection.link(
            "PUT", objectPath(bucket, key), on: publicOrigin, expiresIn: expiresIn.checked(1...7 * 86400), query: [:], at: Date())
    }

    /// A signed HTML form for a browser to POST a file straight to `bucket`, without the access
    /// key reaching the browser. Unlike ``createUploadLink(bucket:key:expiresIn:)`` it carries a
    /// POST policy that limits the key prefix, the size and the content type. It does not ask the
    /// server. Render ``UploadForm/url`` as the form action with `method=post` and
    /// `enctype=multipart/form-data`, ``UploadForm/fields`` as hidden inputs, and
    /// `<input type=file name=file>` last.
    public func createUploadForm(bucket: String, options: UploadFormOptions = .init()) throws -> UploadForm {
        try createUploadForm(bucket: bucket, options: options, now: Date())
    }

    func createUploadForm(bucket: String, options: UploadFormOptions, now: Date) throws -> UploadForm {
        let path = try bucketPath(bucket)
        let seconds = Int(try options.expiresIn.checked(1...7 * 86400)) ?? 3600
        let fields = connection.signer.uploadFields(
            bucket: bucket, keyPrefix: options.keyPrefix, maxBytes: options.maxBytes,
            seconds: seconds, contentType: options.contentType, at: now)
        guard let url = URL(string: "\(publicOrigin.address)\(path)") else {
            throw NoglobeError.argument("the bucket makes no valid address")
        }
        return UploadForm(url: url, fields: fields)
    }

    private func upload(
        _ body: Request.Body, _ bucket: String, _ key: String,
        _ type: String?, _ metadata: [String: String], _ expiresIn: Lifetime?, _ overwrite: Bool
    ) async throws -> UploadResult {
        let type = type ?? contentType(of: key)
        guard !type.isEmpty, isPlainText(type) else { throw NoglobeError.argument("contentType is not plain ASCII text") }
        var headers = ["content-type": type]
        for (name, value) in metadata {
            guard !name.isEmpty, name.utf8.allSatisfy({ isLetterOrDigit($0) || $0 == UInt8(ascii: "-") }) else {
                throw NoglobeError.argument("metadata: \"\(name)\" is not a name of letters, digits and -")
            }
            guard isPlainText(value) else {
                throw NoglobeError.argument("metadata: the value of \"\(name)\" is not plain ASCII text")
            }
            guard headers.updateValue(value, forKey: "x-amz-meta-\(name.lowercased())") == nil else {
                throw NoglobeError.argument("metadata: \"\(name)\" is there twice")
            }
        }
        headers["x-noglobe-expires-in"] = try expiresIn?.checked(60...3650 * 86400)
        headers["if-none-match"] = overwrite ? nil : "*"
        let response = try await connection.send(
            Request(method: "PUT", path: objectPath(bucket, key), headers: headers, body: body, canRepeat: overwrite)
        ).response
        return UploadResult(
            etag: response.value(forHTTPHeaderField: "etag") ?? "",
            versionId: response.value(forHTTPHeaderField: "x-amz-version-id"),
            expiresAt: unixDate(response.value(forHTTPHeaderField: "x-noglobe-expires-at")))
    }
}

/// Files of a bucket, asked for page by page while they are read.
public struct ObjectList: AsyncSequence, Sendable {
    public typealias Element = ListedObject

    let connection: Connection
    let bucket: String
    let prefix: String

    public func makeAsyncIterator() -> Iterator {
        Iterator(list: self)
    }

    public struct Iterator: AsyncIteratorProtocol {
        let list: ObjectList
        private var page: ArraySlice<ListedObject> = []
        private var token: String?
        private var isLast = false

        init(list: ObjectList) {
            self.list = list
        }

        public mutating func next() async throws -> ListedObject? {
            while page.isEmpty && !isLast {
                var query = ["encoding-type": "url", "list-type": "2", "max-keys": "1000", "prefix": list.prefix]
                query["continuation-token"] = token
                let answer = try await list.connection.send(Request(method: "GET", path: bucketPath(list.bucket), query: query)).body
                let xml = String(decoding: answer, as: UTF8.self)
                page = try xml.components(separatedBy: "<Contents>").dropFirst().map(Self.object)[...]
                token = element("NextContinuationToken", in: xml)
                isLast = element("IsTruncated", in: xml) == "false"
                guard isLast || token != nil else { throw URLError(.cannotParseResponse) }
            }
            return page.popFirst()
        }

        private static func object(_ xml: String) throws -> ListedObject {
            guard let key = element("Key", in: xml)?.replacingOccurrences(of: "+", with: " ").removingPercentEncoding,
                  let size = element("Size", in: xml).flatMap({ Int($0) })
            else { throw URLError(.cannotParseResponse) }
            return ListedObject(key: key, size: size, etag: element("ETag", in: xml) ?? "", lastModified: isoDate(element("LastModified", in: xml)))
        }
    }
}

/// Printing shows the address, never a key.
extension NoglobeClient: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "NoglobeClient(\(connection.endpoint.address))" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["endpoint": connection.endpoint.address]) }
}

extension ObjectList: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "ObjectList(\(bucket)/\(prefix))" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["bucket": bucket, "prefix": prefix]) }
}

/// Options for ``NoglobeClient/createUploadForm(bucket:options:)``.
public struct UploadFormOptions: Sendable {
    /// The allowed key prefix; the stored key is this followed by the uploaded file's name.
    public var keyPrefix: String
    /// The largest upload in bytes, if any.
    public var maxBytes: Int?
    /// How long the form is valid, 1 second to 7 days.
    public var expiresIn: Lifetime
    /// The required `Content-Type`, if any.
    public var contentType: String?

    public init(keyPrefix: String = "", maxBytes: Int? = nil, expiresIn: Lifetime = .hours(1), contentType: String? = nil) {
        self.keyPrefix = keyPrefix
        self.maxBytes = maxBytes
        self.expiresIn = expiresIn
        self.contentType = contentType
    }
}

/// A signed browser upload form; see ``NoglobeClient/createUploadForm(bucket:options:)``.
public struct UploadForm: Sendable {
    /// The form action.
    public let url: URL
    /// The hidden inputs to render before `<input type=file name=file>`.
    public let fields: [String: String]
}
