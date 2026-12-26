import Foundation
import XCTest
@testable import Noglobe

final class NoglobeTests: XCTestCase {
    func testTotpFollowsRfc6238() throws {
        XCTAssertEqual(try Noglobe.totp("GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ", at: Date(timeIntervalSince1970: 59)), "287082")
    }

    /// Needs a fresh test instance whose root user has no second factor yet.
    func testServer() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let address = env["NOGLOBE_TEST_ADDRESS"], let password = env["NOGLOBE_TEST_PASSWORD"] else {
            throw XCTSkip("NOGLOBE_TEST_ADDRESS is not set")
        }
        let c = try Noglobe(address)
        await fails(401) { try await c.login(user: "root", password: "wrong password") }
        let first = try await c.login(user: "root", password: password)
        XCTAssertEqual(first.status, "mfa_enrollment_required")
        let e = try await c.startMfaEnrollment()
        let done = try await c.finishMfaEnrollment(enrollmentToken: e.enrollmentToken, code: Noglobe.totp(e.secret))

        let bucket = "swift-test", key = "a b+/ü?.txt"
        try await c.createBucket(name: bucket, versioning: true)
        try await c.putObject(bucket, data: .data(Data("one".utf8)), key: key)
        await fails(409, "ObjectExists") { try await c.putObject(bucket, data: .data(Data("two".utf8)), key: key) }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data("two".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        try await c.putObject(bucket, data: .file(file), key: key, overwrite: true)
        try await expect(Data("two".utf8), c.getObject(bucket, key: key))
        try await c.putObject(bucket, data: .data(Data()), key: "empty")
        try await expect(Data(), c.getObject(bucket, key: "empty"))
        await fails(404) { _ = try await c.getObject(bucket, key: "none") }

        let id = try await c.beginUpload(bucket, key: "large").id
        let pieces = [Data(repeating: 1, count: 5 << 20), Data(repeating: 2, count: 100)]
        var parts: [CompleteUploadPart] = []
        for (i, p) in pieces.enumerated() {
            let etag = try await c.uploadPart(bucket, data: .data(p), key: "large", id: id, part: i + 1).etag
            parts.append(CompleteUploadPart(part: i + 1, etag: etag))
        }
        try await c.completeUpload(bucket, key: "large", id: id, parts: parts)
        try await expect(pieces[0] + pieces[1], c.getObject(bucket, key: "large"))
        let versions = try await c.listObjectVersions(bucket, key: key).versions
        XCTAssertEqual(versions.count, 2)

        let link = try await c.createLink(bucket, key: key, seconds: 600, download: false)
        let url = try XCTUnwrap(URL(string: address + XCTUnwrap(link.address)))
        let (shared, _) = try await URLSession.shared.data(from: url)
        XCTAssertEqual(shared, Data("two".utf8))
        try await c.setPublic(bucket, path: key, public: true)
        let sharing = try await c.getSharing(bucket)
        XCTAssertEqual(sharing.public.count, 1)
        try await c.putObjectTags(bucket, key: key, tags: ["a": "b"])
        try await c.putBucketLifecycle(bucket, rules: [LifecycleRule(id: "r", enabled: true, prefix: "", expireDays: 3)])
        let rules = try await c.getBucketLifecycle(bucket).rules
        XCTAssertEqual(rules.first?.expireDays, 3)

        try await c.createUser(name: "robot")
        let k = try await c.createKey("root", description: "swift")
        XCTAssertEqual(c.s3Settings(k).secretAccessKey, k.secretKey)
        try await c.deleteKey(k.accessKeyId)
        try await c.deleteUser("robot")
        try await c.logout()
        await fails(401) { _ = try await c.listBuckets() }
        try await c.login(user: "root", password: password, recoveryCode: done.recoveryCodes[0])
    }

    private func expect(_ content: Data, _ file: URL, line: UInt = #line) throws {
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(try Data(contentsOf: file) == content, "content differs", line: line)
    }

    private func fails(_ status: Int, _ code: String? = nil, line: UInt = #line, _ f: () async throws -> Void) async {
        do {
            try await f()
            XCTFail("no error", line: line)
        } catch let e as NoglobeError {
            XCTAssertEqual(e.status, status, line: line)
            if let code { XCTAssertEqual(e.code, code, line: line) }
        } catch {
            XCTFail("\(error)", line: line)
        }
    }
}
