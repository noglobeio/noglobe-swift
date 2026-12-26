# Files

All methods here belong to `NoglobeClient`. They use the same two labels: `bucket:`, the place, and
`key:`, the name of the file in it. A `/` in a key is shown as a folder in the console.

| Method | Does | Returns |
|---|---|---|
| [`upload`](#upload-from-memory) | stores `Data` | `UploadResult` |
| [`uploadFile`](#upload-a-file) | stores a file from the disk | `UploadResult` |
| [`download`](#download) | reads a file into memory | `Data` |
| [`downloadFile`](#download) | reads a file onto the disk | nothing |
| [`getInfo`](#what-is-known-about-a-file) | asks for size, type, dates and metadata | `ObjectInfo` |
| [`exists`](#what-is-known-about-a-file) | asks if there is a file | `Bool` |
| [`list`](#list) | goes through all files under a prefix | `ObjectList` |
| [`delete`](#delete) | deletes a file | nothing |
| [`createLink`](Links.md#a-link-to-download) | makes a link to download | `URL` |
| [`createUploadLink`](Links.md#a-link-to-upload) | makes a link to upload | `URL` |

All but `list`, `createLink` and `createUploadLink` are `async`. All but `list` can throw; the loop
over a list throws instead. The errors are in [Errors and retries](Errors-and-retries.md).

## Upload from memory

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let result = try await storage.upload(
    bucket: "statements",
    key: "2026/12/customer-1842.csv",
    data: Data("date,amount\n2026-12-01,120.50\n".utf8),
    metadata: ["source": "billing", "run": "2026-12"],
    expiresIn: .days(90))

print(result.etag)
print(result.expiresAt != nil)
```

```text
"…"
true
```

The options are the same for `upload` and `uploadFile`:

| Option | Meaning | If you leave it out |
|---|---|---|
| `contentType` | What kind of file it is, for browsers | It comes from the ending of the key: `pdf`, `txt`, `csv`, `html`, `json`, `xml`, `zip`, `png`, `jpg`, `jpeg`, `gif`, `webp`, `svg`, `mp4`, `mp3`, `docx`, `xlsx`. Otherwise `application/octet-stream` |
| `metadata` | Your own notes about the file, `[String: String]`. Names have letters, digits and `-`, values plain ASCII text. The server keeps at most 2 KiB. Names come back in lower case | None |
| `expiresIn` | The server deletes the file then: 60 seconds to 3650 days | The file stays |
| `overwrite` | With `false`, an existing file is not replaced | `true` |

`expiresIn` is a `Lifetime`: `.seconds(90)`, `.minutes(5)`, `.hours(12)` or `.days(90)`.

`UploadResult` has:

| Field | Meaning |
|---|---|
| `etag` | A text that changes when the content changes |
| `versionId` | The version, if the bucket keeps versions; otherwise `nil` |
| `expiresAt` | The `Date` when the server deletes the file, or `nil` |

One upload is at most 5 GiB. For larger files use an S3 SDK with the same address and key, see
[Any S3 client](https://noglobe.io/docs/clients.html).

## Upload a file

`uploadFile` reads the file twice, once for its checksum and once to send it, and never holds all of it
in memory:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let result = try await storage.uploadFile(
    bucket: "statements",
    key: "2026/12/customer-1842.pdf",
    file: URL(fileURLWithPath: "statement.pdf"),
    contentType: "application/pdf",
    expiresIn: .days(90))
print("stored", result.etag)
```

```text
stored "…"
```

If your data comes as a stream, write it to a temporary file first and send that one. If the file
changes while it is sent, its checksum is wrong and the server is expected to refuse it with
`XAmzContentSHA256Mismatch`. We did not test that case.

## Do not overwrite

Without `overwrite: false`, an upload replaces what has the same key. With it, the first one wins, also
if two programs try at the same time:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

for attempt in 1...2 {
    do {
        try await storage.upload(
            bucket: "statements", key: "2026/12/closed.txt", data: Data("closed".utf8), overwrite: false)
        print(attempt, "stored")
    } catch let error as NoglobeError where error.code == "PreconditionFailed" {
        print(attempt, "was there already")
    }
}
```

```text
1 stored
2 was there already
```

The library does not repeat such an upload when the connection breaks, because the first try may have
arrived.

## Download

`download` returns the whole content as `Data`. Use `downloadFile` for large files: it writes to the
disk and needs little memory.

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let table = try await storage.download(bucket: "statements", key: "2026/12/customer-1842.csv")
print(String(decoding: table, as: UTF8.self))

let copy = URL(fileURLWithPath: "copy.pdf")
try await storage.downloadFile(bucket: "statements", key: "2026/12/customer-1842.pdf", file: copy)
print(FileManager.default.fileExists(atPath: copy.path))
```

```text
date,amount
2026-12-01,120.50

true
```

The file of `downloadFile` appears only when it is complete. Until then the data is in a file named
`noglobe-….part` in the same folder, so the program must be allowed to write there. A file that already
exists is replaced.

If there is no such file, both throw a `NoglobeError` with the code `NoSuchKey`, or `AccessDenied` if the
key [may not list the bucket](#the-rights-of-the-key).

## What is known about a file

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let info = try await storage.getInfo(bucket: "statements", key: "2026/12/customer-1842.csv")
print(info.size, "bytes")
print(info.contentType ?? "no type")
print(info.metadata["source"] ?? "no source")

print(try await storage.exists(bucket: "statements", key: "2026/12/customer-1842.csv"))
print(try await storage.exists(bucket: "statements", key: "2026/12/customer-9999.csv"))
```

```text
30 bytes
text/csv; charset=utf-8
billing
true
false
```

`ObjectInfo` has `size` in bytes, `contentType`, `etag`, `lastModified`, `versionId`, `expiresAt` and
`metadata`.

`exists` is `false` only if the server says that there is nothing. Every other failure is an error, so a
broken connection never looks like a missing file. It needs a key that may list the bucket.

If the file is missing, `getInfo` throws the code `NotFound`, not `NoSuchKey`: this kind of request gets no
text with the answer.

## List

`list` returns an `AsyncSequence`. It asks the server for the next 1000 files when the loop needs them, so
a bucket with millions of files is no problem:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

var total = 0
for try await file in storage.list(bucket: "statements", prefix: "2026/12/") {
    print(file.key)
    total += file.size
}
print(total > 0)
```

```text
2026/12/closed.txt
2026/12/customer-1842.csv
2026/12/customer-1842.pdf
true
```

`prefix` is the beginning of the key. Without it, the list has every file of the bucket. Each
`ListedObject` has `key`, `size`, `etag` and `lastModified`. Leave the loop with `break` when you have found
what you need; the other pages are then not loaded.

## Several files at the same time

One client can be used by many tasks. It sends up to 32 requests at once, and the others wait:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

try await withThrowingTaskGroup(of: Void.self) { group in
    for customer in 1...100 {
        group.addTask {
            try await storage.upload(
                bucket: "statements", key: "2027/01/customer-\(customer).txt", data: Data("ready".utf8))
        }
    }
    try await group.waitForAll()
}
print("all stored")
```

```text
all stored
```

## Delete

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

try await storage.delete(bucket: "statements", key: "2026/12/closed.txt")
try await storage.delete(bucket: "statements", key: "2026/12/closed.txt")  // no error either

var deleted = 0
for try await file in storage.list(bucket: "statements", prefix: "2027/01/") {
    try await storage.delete(bucket: "statements", key: file.key)
    deleted += 1
}
print(deleted, "files deleted")
```

```text
100 files deleted
```

Links to a deleted file stop working. If the bucket keeps versions, the old versions stay until they are
deleted too. To delete a folder with fewer requests, see `deleteObjects` in
[Administration](Administration.md#all-calls).

## The rights of the key

An access key can do only what its policy allows. In **Connect an application** the rights have these names:

| Right in the console | In a policy | Needed for |
|---|---|---|
| Store files | `s3:PutObject` | `upload`, `uploadFile`, `createUploadLink` |
| Read files and create links to them | `s3:GetObject` | `download`, `downloadFile`, `getInfo`, `createLink` |
| List all files | `s3:ListBucket` | `list`, `exists` |
| Delete files | `s3:DeleteObject` | `delete` |

Without the right to list, the server does not tell a key which files are missing. It answers
`AccessDenied` instead of `NoSuchKey`, so `exists` throws instead of returning `false`.
