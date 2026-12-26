import Foundation

// Text as the S3 API wants it. All of this works on bytes: for Swift, "/" and an
// accent after it are one character.

/// Everything except letters, digits and `-._~` becomes `%XX`.
func percentEncoded(_ text: String, keepingSlashes: Bool = false) -> String {
    let digits = Array("0123456789ABCDEF".utf8)
    var out: [UInt8] = []
    for byte in text.utf8 {
        if isLetterOrDigit(byte) || "-._~".utf8.contains(byte) || (keepingSlashes && byte == UInt8(ascii: "/")) {
            out.append(byte)
        } else {
            out += [UInt8(ascii: "%"), digits[Int(byte >> 4)], digits[Int(byte & 15)]]
        }
    }
    return String(decoding: out, as: UTF8.self)
}

func isLetterOrDigit(_ byte: UInt8) -> Bool {
    switch byte {
    case UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "A")...UInt8(ascii: "Z"), UInt8(ascii: "a")...UInt8(ascii: "z"): return true
    default: return false
    }
}

/// Visible ASCII, and spaces that are not at an end: what a header can carry unchanged.
func isPlainText(_ text: String) -> Bool {
    text.utf8.allSatisfy { 0x20...0x7e ~= $0 } && text.utf8.first != 0x20 && text.utf8.last != 0x20
}

/// `.` and `..` mean another place in an address.
func isDots(_ segment: some Collection<UInt8>) -> Bool {
    segment.elementsEqual(".".utf8) || segment.elementsEqual("..".utf8)
}

/// Encoded and sorted, as it is signed and sent.
func queryText(_ query: [String: String]) -> String {
    query.map { (percentEncoded($0), percentEncoded($1)) }
        .sorted { $0.0 < $1.0 }
        .map { "\($0)=\($1)" }
        .joined(separator: "&")
}

func bucketPath(_ bucket: String) throws -> String {
    let isInside: (UInt8) -> Bool = { (isLetterOrDigit($0) && !(0x41...0x5a ~= $0)) || $0 == UInt8(ascii: "-") || $0 == UInt8(ascii: ".") }
    guard bucket.utf8.count > 1, bucket.utf8.allSatisfy(isInside), isLetterOrDigit(bucket.utf8.first!) else {
        throw NoglobeError.argument("this is not a bucket name")
    }
    return "/\(bucket)"
}

func objectPath(_ bucket: String, _ key: String) throws -> String {
    guard !key.isEmpty else { throw NoglobeError.argument("the key is empty") }
    guard !key.utf8.split(separator: UInt8(ascii: "/")).contains(where: { isDots($0) }) else {
        throw NoglobeError.argument("a key cannot have \".\" or \"..\" between slashes")
    }
    return try bucketPath(bucket) + "/" + percentEncoded(key, keepingSlashes: true)
}

/// The type of a file from the ending of its key.
func contentType(of key: String) -> String {
    let parts = key.utf8.split(separator: UInt8(ascii: "."), omittingEmptySubsequences: false)
    let ending = parts.count > 1 ? String(decoding: parts.last!, as: UTF8.self).lowercased() : ""
    return contentTypes[ending] ?? "application/octet-stream"
}

private let contentTypes = [
    "pdf": "application/pdf", "txt": "text/plain; charset=utf-8", "csv": "text/csv; charset=utf-8",
    "html": "text/html; charset=utf-8", "json": "application/json", "xml": "application/xml", "zip": "application/zip",
    "png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg", "gif": "image/gif", "webp": "image/webp",
    "svg": "image/svg+xml", "mp4": "video/mp4", "mp3": "audio/mpeg",
    "docx": "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    "xlsx": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
]

/// The browser saves the file under this name.
func attachment(named name: String) -> String {
    let ascii = name.unicodeScalars.map { scalar -> String in
        let isKept = scalar.isASCII && (isLetterOrDigit(UInt8(scalar.value)) || " ._-".unicodeScalars.contains(scalar))
        return isKept ? String(scalar) : "_"
    }
    return "attachment; filename=\"\(ascii.joined())\"; filename*=UTF-8''\(percentEncoded(name))"
}

/// The text of the first XML element with this name. The answers of the S3 API are so
/// simple that they need no parser.
func element(_ name: String, in xml: String) -> String? {
    guard let start = xml.range(of: "<\(name)>", options: .literal),
          let end = xml.range(of: "</\(name)>", options: .literal, range: start.upperBound..<xml.endIndex)
    else { return nil }
    let parts = xml[start.upperBound..<end.lowerBound].components(separatedBy: "&")
    return parts[0] + parts.dropFirst().map { part in
        guard let semicolon = part.range(of: ";", options: .literal),
              let scalar = entity(part[..<semicolon.lowerBound])
        else { return "&" + part }
        return String(scalar) + part[semicolon.upperBound...]
    }.joined()
}

private func entity(_ name: Substring) -> Unicode.Scalar? {
    switch name {
    case "lt": return "<"
    case "gt": return ">"
    case "quot": return "\""
    case "apos": return "'"
    case "amp": return "&"
    default:
        let number = name.hasPrefix("#x") ? UInt32(name.dropFirst(2), radix: 16) : name.hasPrefix("#") ? UInt32(name.dropFirst()) : nil
        return number.flatMap(Unicode.Scalar.init)
    }
}

/// `2026-01-02T03:04:05.000Z`, with or without the fraction.
func isoDate(_ text: String?) -> Date? {
    let format = ISO8601DateFormatter()
    format.formatOptions = text?.contains(".") == true ? [.withInternetDateTime, .withFractionalSeconds] : .withInternetDateTime
    return text.flatMap(format.date)
}

/// `Fri, 02 Jan 2026 03:04:05 GMT`.
func httpDate(_ text: String?) -> Date? {
    let format = DateFormatter()
    format.locale = Locale(identifier: "en_US_POSIX")
    format.timeZone = TimeZone(identifier: "GMT")
    format.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
    return text.flatMap(format.date)
}

func unixDate(_ text: String?) -> Date? {
    text.flatMap(TimeInterval.init).map(Date.init(timeIntervalSince1970:))
}
