// swift test, or with a server: node ../test-server.mjs -- swift test
import Foundation
import XCTest
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import Noglobe

/// Needs no server.
final class OfflineTests: XCTestCase {
    private let example = try! NoglobeClient(
        endpoint: "https://files.example.com", accessKey: "AKIAIOSFODNN7EXAMPLE", secretKey: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY")

    func testVector() throws {
        let link = try example.createLink(
            bucket: "statements", key: "2026/müştəri 1.pdf", expiresIn: .days(30), downloadAs: "Çıxarış.pdf",
            now: Date(timeIntervalSince1970: 1_767_323_045.9))
        XCTAssertEqual(link.absoluteString, "https://files.example.com/statements/2026/m%C3%BC%C5%9Ft%C9%99ri%201.pdf?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIAIOSFODNN7EXAMPLE%2F20260102%2Fus-east-1%2Fs3%2Faws4_request&X-Amz-Date=20260102T030405Z&X-Amz-Expires=2592000&X-Amz-SignedHeaders=host&response-content-disposition=attachment%3B%20filename%3D%22__xar__.pdf%22%3B%20filename%2A%3DUTF-8%27%27%25C3%2587%25C4%25B1xar%25C4%25B1%25C5%259F.pdf&X-Amz-Signature=2a96a70f4aaf81b8a3c3b0c5d7ccce5a92e4a89adb530f809b3f569c6b3af828")
    }

    func testUploadForm() throws {
        let form = try example.createUploadForm(
            bucket: "uploads",
            options: UploadFormOptions(keyPrefix: "customer-42/", maxBytes: 1_048_576, expiresIn: .days(1), contentType: "image/png"),
            now: Date(timeIntervalSince1970: 1_767_323_045))
        XCTAssertEqual(form.url.absoluteString, "https://files.example.com/uploads")
        XCTAssertEqual(form.fields["key"], "customer-42/${filename}")
        XCTAssertEqual(form.fields["x-amz-signature"], "ea030c09f68528e65da521417c7b703e6a972bb0e9c274eccc199316632cb806")
        XCTAssertFalse(form.fields.values.contains { $0.contains("EXAMPLEKEY") })
    }

    func testSecretIsNotPrinted() throws {
        let admin = try NoglobeAdmin(endpoint: "https://files.example.com", accessKey: "a", secretKey: "EXAMPLEKEY")
        let printed: [Any] = [example, admin, example.list(bucket: "photos")]
        for value in printed {
            var dumped = ""
            dump(value, to: &dumped)
            XCTAssertFalse("\(value) \(String(reflecting: value)) \(dumped)".contains("EXAMPLE"))
        }
    }

    func testArguments() async throws {
        for endpoint in ["", "files.example.com", "ftp://x", "https://", "https://x/path", "https://x?a", "https://u:p@x", "https://a b", "https://x:0"] {
            XCTAssertThrowsError(try NoglobeClient(endpoint: endpoint, accessKey: "a", secretKey: "b"), endpoint)
            XCTAssertThrowsError(try NoglobeClient(endpoint: "https://x", accessKey: "a", secretKey: "b", publicEndpoint: endpoint), endpoint)
        }
        XCTAssertThrowsError(try NoglobeClient(endpoint: "https://x", accessKey: "a", secretKey: ""))
        XCTAssertThrowsError(try example.createLink(bucket: "b1b", key: "k", expiresIn: .days(367)))
        XCTAssertThrowsError(try example.createLink(bucket: "b1b", key: "k", expiresIn: .days(.max)))
        XCTAssertThrowsError(try example.createLink(bucket: "b1b", key: "k", expiresIn: .seconds(0)))
        XCTAssertThrowsError(try example.createUploadLink(bucket: "b1b", key: "k", expiresIn: .days(8)))
        for key in ["", ".", "a/../b", "a/."] {
            await fails("InvalidArgument") { _ = try await self.example.getInfo(bucket: "b1b", key: key) }
        }
        await fails("InvalidArgument") { _ = try await self.example.exists(bucket: "A/b", key: "k") }
        for metadata in [["a b": "x"], ["a": "ü"], ["a": " x"], ["a": "x\r\ny: z"], ["a": "1", "A": "2"]] {
            await fails("InvalidArgument") { try await self.example.upload(bucket: "b1b", key: "k", data: Data(), metadata: metadata) }
        }
        await fails("InvalidArgument") { try await self.example.upload(bucket: "b1b", key: "k", data: Data(), contentType: "a\nb") }
        await fails("InvalidArgument") { try await self.example.upload(bucket: "b1b", key: "k", data: Data(), expiresIn: .seconds(5)) }
        XCTAssertThrowsError(try NoglobeAdmin.path("/iam/users/{name}", ".."))
        XCTAssertThrowsError(try NoglobeAdmin.path("/iam/users/{name}", ""))
        XCTAssertEqual(try NoglobeAdmin.path("/iam/groups/{name}/members/{user}", "{user}", "a/b"), "/iam/groups/%7Buser%7D/members/a%2Fb")
    }

    func testAddresses() throws {
        XCTAssertEqual(try Origin("HTTPS://Files.Example.com:443/").address, "https://files.example.com")
        XCTAssertEqual(try Origin("http://[::1]:9000").host, "[::1]:9000")
        XCTAssertEqual(try Origin("http://x:443").host, "x:443")
        // "/" with an accent is one character for Swift.
        XCTAssertEqual(try objectPath("b1b", "a/\u{301}+//%2F"), "/b1b/a/%CC%81%2B//%252F")
        XCTAssertThrowsError(try objectPath("b1b", "\u{301}/../\u{301}"))
    }

    func testContentTypes() {
        XCTAssertEqual(contentType(of: "2026/a.b.PDF"), "application/pdf")
        for key in ["pdf", "2026/pdf", "a.pdf/b", "a.pdf/", "a.", "a.unknown"] {
            XCTAssertEqual(contentType(of: key), "application/octet-stream", key)
        }
    }

    func testSpacesInHeaders() {
        let signer = Signer(accessKey: "a", secretKey: "b", region: "us-east-1")
        let sent = ["a b", "a   b"].map { value in
            signer.signedHeaders(method: "PUT", path: "/b1b/k", query: "", host: "x", headers: ["x-amz-meta-a": value], payload: "", at: Date(timeIntervalSince1970: 0))
        }
        XCTAssertEqual(sent[0]["authorization"], sent[1]["authorization"])
        XCTAssertEqual(sent[1]["x-amz-meta-a"], "a   b")
    }

    func testAnswers() throws {
        XCTAssertEqual(element("Message", in: "<Code>A</Code><Message>&lt;a&gt; &amp;amp; &#39;&#x259; & &b</Message>"), "<a> &amp; 'ə & &b")
        XCTAssertNil(element("Key", in: "<KeyCount>1</KeyCount>"))
        XCTAssertEqual(isoDate("2026-01-02T03:04:05.000Z"), isoDate("2026-01-02T03:04:05Z"))
        XCTAssertEqual(httpDate("Fri, 02 Jan 2026 03:04:05 GMT"), isoDate("2026-01-02T03:04:05Z"))
        let missing: Bool? = nil
        XCTAssertEqual(try NoglobeAdmin.encode(["a": missing]), Data("{}".utf8))
        let json = #"{"a":[1,true,null,"x"]}"#
        XCTAssertEqual(try JSONEncoder().encode(JSONDecoder().decode(JSONValue.self, from: Data(json.utf8))), Data(json.utf8))
    }

    func testHash() async throws {
        XCTAssertEqual(hex(sha256(Data())), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        XCTAssertEqual(hex(sha256(Data("abc".utf8))), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        XCTAssertEqual(hex(sha256(Data(repeating: 0x61, count: 1_000_000))), "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0")
        // RFC 4231, test cases 2 and 6.
        XCTAssertEqual(hex(hmac(Array("Jefe".utf8), "what do ya want for nothing?")), "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843")
        XCTAssertEqual(
            hex(hmac([UInt8](repeating: 0xaa, count: 131), "Test Using Larger Than Block-Size Key - Hash Key First")),
            "60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54")
        // The end of the message at every place in a block, in one piece and in several.
        for count in 0...130 {
            let data = Data((0..<count).map { UInt8($0) })
            var pieces = SHA256()
            for start in stride(from: 0, to: count, by: 7) {
                pieces.update(data: data[start..<min(start + 7, count)])
            }
            XCTAssertEqual(Array(pieces.finalize()), sha256(data))
        }
    }
}

/// Needs `NOGLOBE_ENDPOINT`, `NOGLOBE_ACCESS_KEY` and `NOGLOBE_SECRET_KEY` of an empty server.
final class ServerTests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment
    private var endpoint = ""

    override func setUpWithError() throws {
        endpoint = env["NOGLOBE_ENDPOINT"] ?? ""
        try XCTSkipIf(endpoint.isEmpty, "NOGLOBE_ENDPOINT is not set")
    }

    private func makeClient(accessKey: String? = nil, secretKey: String? = nil) throws -> NoglobeClient {
        try NoglobeClient(
            endpoint: endpoint, accessKey: accessKey ?? env["NOGLOBE_ACCESS_KEY"]!, secretKey: secretKey ?? env["NOGLOBE_SECRET_KEY"]!)
    }

    private func makeAdmin(accessKey: String? = nil, secretKey: String? = nil) throws -> NoglobeAdmin {
        try NoglobeAdmin(
            endpoint: endpoint, accessKey: accessKey ?? env["NOGLOBE_ACCESS_KEY"]!, secretKey: secretKey ?? env["NOGLOBE_SECRET_KEY"]!)
    }

    func testFiles() async throws {
        let bucket = "swift-files"
        let client = try makeClient(), admin = try makeAdmin()
        try await admin.createBucket(name: bucket)

        for odd in ["a b/ü+?&%'()*!~.txt", "//a//b/", "a/\u{301}#;=@:,$[]\\\"<>|^`{}", "%2F%2e%2e", "...", "e\u{301}", "\u{e9}", "line\nbreak\t"] {
            let up = try await client.upload(bucket: bucket, key: odd, data: Data(odd.utf8))
            let content = try await client.download(bucket: bucket, key: odd)
            XCTAssertEqual(content, Data(odd.utf8), odd)
            let info = try await client.getInfo(bucket: bucket, key: odd)
            XCTAssertEqual(info.etag, up.etag)
            let (linked, _) = try await URLSession.shared.data(from: client.createLink(bucket: bucket, key: odd, expiresIn: .minutes(1)))
            XCTAssertEqual(linked, Data(odd.utf8), odd)
            var found: [String] = []
            for try await file in client.list(bucket: bucket, prefix: odd) { found.append(file.key) }
            XCTAssertEqual(found.map { Array($0.utf8) }, [Array(odd.utf8)])
            try await client.delete(bucket: bucket, key: odd)
        }

        let key = "a b/ü+?&%'()*!~.txt"
        let up = try await client.upload(bucket: bucket, key: key, data: Data("hello".utf8), metadata: ["Owner": "a  b", "none": ""])
        XCTAssertFalse(up.etag.isEmpty)
        XCTAssertNil(up.expiresAt)
        let info = try await client.getInfo(bucket: bucket, key: key)
        XCTAssertEqual(info.size, 5)
        XCTAssertEqual(info.contentType, "text/plain; charset=utf-8")
        XCTAssertEqual(info.metadata["owner"], "a  b")
        XCTAssertEqual(info.etag, up.etag)
        XCTAssertNil(info.expiresAt)
        XCTAssertLessThan(abs(try XCTUnwrap(info.lastModified).timeIntervalSinceNow), 60)
        await fails("PreconditionFailed", 412) {
            try await client.upload(bucket: bucket, key: key, data: Data("again".utf8), overwrite: false)
        }

        try await client.upload(bucket: bucket, key: "empty", data: Data())
        let empty = try await client.getInfo(bucket: bucket, key: "empty")
        XCTAssertEqual(empty.size, 0)
        XCTAssertEqual(empty.contentType, "application/octet-stream")
        let nothing = try await client.download(bucket: bucket, key: "empty")
        XCTAssertEqual(nothing, Data())

        let isThere = try await client.exists(bucket: bucket, key: key)
        XCTAssertTrue(isThere)
        let isElsewhere = try await client.exists(bucket: "no-such-bucket-1", key: "x")
        XCTAssertFalse(isElsewhere)
        do {
            _ = try await client.download(bucket: bucket, key: "none")
            XCTFail("no error")
        } catch let error as NoglobeError {
            XCTAssertEqual(error.status, 404)
            XCTAssertEqual(error.code, "NoSuchKey")
            XCTAssertFalse(error.requestId.isEmpty)
        }

        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let large = Data(repeating: 7, count: 3 << 20)
        let source = folder.appendingPathComponent("in.pdf"), copy = folder.appendingPathComponent("out.pdf")
        try large.write(to: source)
        try await client.uploadFile(bucket: bucket, key: "in.pdf", file: source)
        for _ in 1...2 {  // The second time over the first one.
            try await client.downloadFile(bucket: bucket, key: "in.pdf", file: copy)
            XCTAssertEqual(try Data(contentsOf: copy), large)
        }
        let modes = try [source, copy].map { try FileManager.default.attributesOfItem(atPath: $0.path)[.posixPermissions] as? Int }
        XCTAssertEqual(modes[0], modes[1])
        try await client.downloadFile(bucket: bucket, key: "empty", file: folder.appendingPathComponent("empty"))
        try await client.uploadFile(bucket: bucket, key: "empty.csv", file: folder.appendingPathComponent("empty"))
        let csv = try await client.getInfo(bucket: bucket, key: "empty.csv")
        XCTAssertEqual(csv.contentType, "text/csv; charset=utf-8")
        await fails("NoSuchKey", 404) {
            try await client.downloadFile(bucket: bucket, key: "none", file: folder.appendingPathComponent("none"))
        }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted(), ["empty", "in.pdf", "out.pdf"])
        do {
            try await client.uploadFile(bucket: bucket, key: "x", file: folder.appendingPathComponent("none"))
            XCTFail("no error")
        } catch {
            XCTAssertFalse(error is NoglobeError)
        }

        try await client.delete(bucket: bucket, key: key)
        try await client.delete(bucket: bucket, key: key)
        let isStillThere = try await client.exists(bucket: bucket, key: key)
        XCTAssertFalse(isStillThere)
        for name in ["empty", "empty.csv", "in.pdf"] { try await client.delete(bucket: bucket, key: name) }
        try await admin.deleteBucket(bucket)
    }

    func testLinks() async throws {
        let bucket = "swift-links"
        let client = try makeClient(), admin = try makeAdmin()
        try await admin.createBucket(name: bucket)

        let statement = try await client.upload(bucket: bucket, key: "statement.pdf", data: Data("%PDF-1.7".utf8), expiresIn: .days(90))
        let end = try XCTUnwrap(statement.expiresAt)
        XCTAssertLessThan(abs(end.timeIntervalSinceNow - 90 * 86400), 60)
        let info = try await client.getInfo(bucket: bucket, key: "statement.pdf")
        XCTAssertEqual(info.expiresAt, end)

        let link = try client.createLink(bucket: bucket, key: "statement.pdf", expiresIn: .days(60), downloadAs: "Çıxarış.pdf")
        let (content, answer) = try await URLSession.shared.data(from: link)
        let mail = try XCTUnwrap(answer as? HTTPURLResponse)
        XCTAssertEqual(mail.statusCode, 200)
        XCTAssertEqual(mail.value(forHTTPHeaderField: "content-type"), "application/pdf")
        XCTAssertEqual(mail.value(forHTTPHeaderField: "content-disposition"), "attachment; filename=\"__xar__.pdf\"; filename*=UTF-8''%C3%87%C4%B1xar%C4%B1%C5%9F.pdf")
        XCTAssertEqual(content, Data("%PDF-1.7".utf8))

        var put = URLRequest(url: try client.createUploadLink(bucket: bucket, key: "from-browser.txt", expiresIn: .minutes(1)))
        put.httpMethod = "PUT"
        let (_, stored) = try await URLSession.shared.upload(for: put, from: Data("sent".utf8))
        XCTAssertEqual((stored as? HTTPURLResponse)?.statusCode, 200)
        let sent = try await client.download(bucket: bucket, key: "from-browser.txt")
        XCTAssertEqual(sent, Data("sent".utf8))

        let form = try client.createUploadForm(bucket: bucket, options: UploadFormOptions(keyPrefix: "forms/", maxBytes: 1 << 20, contentType: "text/plain"))
        let boundary = "----noglobe-swift-test"
        var postBody = Data()
        for (name, value) in form.fields {
            postBody.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        postBody.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"note.txt\"\r\nContent-Type: text/plain\r\n\r\nswift browser upload\r\n--\(boundary)--\r\n".utf8))
        var post = URLRequest(url: form.url)
        post.httpMethod = "POST"
        post.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        let (_, posted) = try await URLSession.shared.upload(for: post, from: postBody)
        XCTAssertEqual((posted as? HTTPURLResponse)?.statusCode, 204)
        let uploaded = try await client.download(bucket: bucket, key: "forms/note.txt")
        XCTAssertEqual(uploaded, Data("swift browser upload".utf8))

        let wrong = try makeClient(secretKey: "wrong")
        await fails("AccessDenied", 403) { _ = try await wrong.getInfo(bucket: bucket, key: "statement.pdf") }
        await fails("AccessDenied", 403) { _ = try await wrong.exists(bucket: bucket, key: "statement.pdf") }
        await fails("SignatureDoesNotMatch", 403) { _ = try await wrong.download(bucket: bucket, key: "statement.pdf") }
        let (_, refused) = try await URLSession.shared.data(from: wrong.createLink(bucket: bucket, key: "statement.pdf", expiresIn: .minutes(1)))
        XCTAssertEqual((refused as? HTTPURLResponse)?.statusCode, 403)

        for try await file in client.list(bucket: bucket) { try await client.delete(bucket: bucket, key: file.key) }
        try await admin.deleteBucket(bucket)
    }

    func testListOfSeveralPages() async throws {
        let bucket = "swift-list"
        let client = try makeClient(), admin = try makeAdmin()
        try await admin.createBucket(name: bucket)

        try await withThrowingTaskGroup(of: Void.self) { group in
            for i in 0..<1001 {
                group.addTask { try await client.upload(bucket: bucket, key: "many/ü \(i)", data: Data("x".utf8)) }
            }
            try await group.waitForAll()
        }
        var files: [ListedObject] = []
        for try await file in client.list(bucket: bucket, prefix: "many/") { files.append(file) }
        XCTAssertEqual(files.count, 1001)
        XCTAssertEqual(Set(files.map(\.key)), Set((0..<1001).map { "many/ü \($0)" }))
        let info = try await client.getInfo(bucket: bucket, key: files[0].key)
        XCTAssertEqual(files[0].etag, info.etag)
        XCTAssertEqual(files[0].size, 1)
        XCTAssertLessThan(abs(try XCTUnwrap(files[0].lastModified).timeIntervalSinceNow), 60)
        for try await file in client.list(bucket: bucket, prefix: "none/") { XCTFail(file.key) }
        await fails("NoSuchBucket", 404) { for try await _ in client.list(bucket: "no-such-bucket-1") {} }

        while try await admin.deleteObjects(bucket, prefix: "many/").more {}
        try await admin.deleteBucket(bucket)
    }

    func testAdministration() async throws {
        let bucket = "swift-admin"
        let client = try makeClient(), admin = try makeAdmin()
        try await admin.createBucket(name: bucket)
        try await client.upload(bucket: bucket, key: "a.txt", data: Data("sent".utf8))

        let policy = """
            { "Version": "2012-10-17",
              "Statement": [{ "Effect": "Allow", "Action": "s3:GetObject", "Resource": "arn:aws:s3:::\(bucket)/*" }] }
            """
        try await admin.setPolicy(name: "read-swift", document: policy)
        try await admin.createUser(name: "swift-robot", policies: ["read-swift"])
        try await admin.createGroup(name: "swift-team")
        try await admin.addGroupMember("swift-team", user: "swift-robot")
        let team = try await admin.getGroup("swift-team")
        XCTAssertEqual(team.members, ["swift-robot"])
        let check = try await admin.simulatePolicy(user: "swift-robot", action: "s3:GetObject", resource: "arn:aws:s3:::\(bucket)/x")
        XCTAssertTrue(check.allowed)

        let key = try await admin.createAccessKey("swift-robot", description: "swift")
        let robot = try makeClient(accessKey: key.accessKeyId, secretKey: key.secretKey)
        let read = try await robot.download(bucket: bucket, key: "a.txt")
        XCTAssertEqual(read, Data("sent".utf8))
        await fails("AccessDenied", 403) { try await robot.upload(bucket: bucket, key: "x", data: Data()) }
        let robotAdmin = try makeAdmin(accessKey: key.accessKeyId, secretKey: key.secretKey)
        await fails("AccessDenied", 403) { _ = try await robotAdmin.listUsers() }
        try await admin.setAccessKeyStatus(key.accessKeyId, status: "inactive")
        await fails(nil, 403) { _ = try await robot.download(bucket: bucket, key: "a.txt") }
        try await admin.deleteAccessKey(key.accessKeyId)
        try await admin.removeGroupMember("swift-team", "swift-robot")
        try await admin.deleteGroup("swift-team")
        try await admin.deleteUser("swift-robot")
        try await admin.deletePolicy("read-swift")

        try await admin.setBucketLifecycle(bucket, rules: [LifecycleRule(id: "r", enabled: false, prefix: "", expireDays: 1)])
        let rules = try await admin.getBucketLifecycle(bucket).rules
        XCTAssertEqual(rules.first?.expireDays, 1)
        try await admin.setBucketTags(bucket, tags: ["team": "media"])
        let tagged = try await admin.getBucket(bucket)
        XCTAssertEqual(tagged["tags"], .object(["team": .string("media")]))
        try await admin.setObjectTags(bucket, key: "a.txt", tags: ["a": "b"])
        let versions = try await admin.listObjectVersions(bucket, key: "a.txt").versions
        XCTAssertEqual(versions.count, 1)
        let cluster = try await admin.getCluster()
        XCTAssertEqual(cluster.scrub.days, 30)

        // nil: object lock without a default retention, at first and after there was one.
        try await admin.createBucket(name: "swift-lock", versioning: true)
        for days in [nil, 1, nil] {
            try await admin.setBucketObjectLock("swift-lock", default: days.map { .init(mode: "GOVERNANCE", period: $0, years: false) })
            let lock = try await admin.getBucket("swift-lock")["object_lock"]
            XCTAssertEqual(lock?["default"]?["period"], days.map { .number(Double($0)) })
            XCTAssertNotNil(lock?["default"])
        }
        try await admin.deleteBucket("swift-lock")

        try await admin.request("PUT", "/buckets/\(bucket)/tags", body: ["tags": ["a": "ü"]])
        let buckets = try await admin.request("GET", "/buckets", as: ListBucketsResult.self).buckets
        XCTAssertTrue(buckets.contains { $0.name == bucket })
        await fails("InvalidArgument", 0) { try await admin.request("GET", "/buckets?x=1") }

        await fails(nil, 409) { try await admin.deleteBucket(bucket) }
        try await client.delete(bucket: bucket, key: "a.txt")
        try await admin.deleteBucket(bucket)
        await fails(nil, 404) { _ = try await admin.getBucket(bucket) }
    }
}

private func fails(_ code: String?, _ status: Int? = nil, line: UInt = #line, _ call: () async throws -> Void) async {
    do {
        try await call()
        XCTFail("no error", line: line)
    } catch let error as NoglobeError {
        if let code { XCTAssertEqual(error.code, code, line: line) }
        if let status { XCTAssertEqual(error.status, status, line: line) }
    } catch {
        XCTFail("\(error)", line: line)
    }
}
