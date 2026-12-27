import Foundation

/// AWS Signature Version 4 for the service `s3`.
struct Signer: Sendable {
    let accessKey: String
    let secretKey: String
    let region: String

    /// The headers to send: the given ones and those that make the signature.
    func signedHeaders(
        method: String, path: String, query: String, host: String,
        headers: [String: String], payload: String, at time: Date = Date()
    ) -> [String: String] {
        let date = Self.text(time)
        var all = headers
        all["x-amz-content-sha256"] = payload
        all["x-amz-date"] = date
        var signed = all.filter { $0.key == "content-type" || $0.key.hasPrefix("x-amz-") || $0.key.hasPrefix("x-noglobe-") }
        signed["host"] = host
        let names = signed.keys.sorted()
        // Several spaces in a row count as one in the signature.
        let lines = names.map { "\($0):\(signed[$0]!.split(separator: " ").joined(separator: " "))\n" }.joined()
        let list = names.joined(separator: ";")
        let signature = sign("\(method)\n\(path)\n\(query)\n\(lines)\n\(list)\n\(payload)", date)
        all["authorization"] = "AWS4-HMAC-SHA256 Credential=\(accessKey)/\(scope(date)), SignedHeaders=\(list), Signature=\(signature)"
        return all
    }

    /// The query of a link that anybody can open.
    func signedQuery(method: String, path: String, host: String, expiresIn: String, query: [String: String], at time: Date) -> String {
        let date = Self.text(time)
        var all = query
        all["X-Amz-Algorithm"] = "AWS4-HMAC-SHA256"
        all["X-Amz-Credential"] = "\(accessKey)/\(scope(date))"
        all["X-Amz-Date"] = date
        all["X-Amz-Expires"] = expiresIn
        all["X-Amz-SignedHeaders"] = "host"
        let text = queryText(all)
        let signature = sign("\(method)\n\(path)\n\(text)\nhost:\(host)\n\nhost\nUNSIGNED-PAYLOAD", date)
        return "\(text)&X-Amz-Signature=\(signature)"
    }

    private func sign(_ canonicalRequest: String, _ date: String) -> String {
        let key = scope(date).components(separatedBy: "/").reduce(Array("AWS4\(secretKey)".utf8), hmac)
        let digest = hex(sha256(Data(canonicalRequest.utf8)))
        return hex(hmac(key, "AWS4-HMAC-SHA256\n\(date)\n\(scope(date))\n\(digest)"))
    }

    private func scope(_ date: String) -> String {
        "\(date.prefix(8))/\(region)/s3/aws4_request"
    }

    /// `20260102T030405Z`.
    private static func text(_ time: Date) -> String {
        let format = ISO8601DateFormatter()
        format.formatOptions = [.withYear, .withMonth, .withDay, .withTime, .withTimeZone]
        return format.string(from: Date(timeIntervalSince1970: time.timeIntervalSince1970.rounded(.down)))
    }

    /// The signed fields of a browser POST upload form.
    func uploadFields(bucket: String, keyPrefix: String, maxBytes: Int?, seconds: Int, contentType: String?, at time: Date) -> [String: String] {
        let date = Self.text(time)
        let expiration = Self.iso(time.addingTimeInterval(TimeInterval(seconds)))
        var conditions = "{\"bucket\":\(Self.jsonString(bucket))},[\"starts-with\",\"$key\",\(Self.jsonString(keyPrefix))]"
        if let maxBytes {
            conditions += ",[\"content-length-range\",0,\(maxBytes)]"
        }
        if let contentType {
            conditions += ",{\"Content-Type\":\(Self.jsonString(contentType))}"
        }
        let json = "{\"expiration\":\(Self.jsonString(expiration)),\"conditions\":[\(conditions)]}"
        let policy = Data(json.utf8).base64EncodedString()
        let key = scope(date).components(separatedBy: "/").reduce(Array("AWS4\(secretKey)".utf8), hmac)
        let signature = hex(hmac(key, policy))
        var fields = [
            "key": "\(keyPrefix)${filename}",
            "x-amz-algorithm": "AWS4-HMAC-SHA256",
            "x-amz-credential": "\(accessKey)/\(scope(date))",
            "x-amz-date": date,
            "policy": policy,
            "x-amz-signature": signature,
        ]
        if let contentType {
            fields["Content-Type"] = contentType
        }
        return fields
    }

    /// `2026-01-03T03:04:05Z`.
    private static func iso(_ time: Date) -> String {
        let format = ISO8601DateFormatter()
        format.formatOptions = [.withInternetDateTime]
        return format.string(from: Date(timeIntervalSince1970: time.timeIntervalSince1970.rounded(.down)))
    }

    private static func jsonString(_ s: String) -> String {
        var out = "\""
        for scalar in s.unicodeScalars {
            switch scalar {
            case "\"": out += "\\\""
            case "\\": out += "\\\\"
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\t": out += "\\t"
            default:
                if scalar.value < 0x20 {
                    out += String(format: "\\u%04x", scalar.value)
                } else {
                    out.unicodeScalars.append(scalar)
                }
            }
        }
        out += "\""
        return out
    }
}
