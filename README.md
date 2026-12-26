# noglobe for Swift

[![Version](https://img.shields.io/github/v/tag/noglobeio/noglobe-swift?label=version)](https://github.com/noglobeio/noglobe-swift/tags)
[![Licence](https://img.shields.io/badge/licence-Apache--2.0-blue)](https://github.com/noglobeio/noglobe-swift/blob/main/LICENSE)

[noglobe](https://noglobe.io) is open-source storage for files on your own servers. With this library a Swift program
stores files, gives people links to them that end by themselves, and administers the storage.

## Install

In `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/noglobeio/noglobe-swift", from: "0.5.0"),
],
targets: [
    .executableTarget(name: "App", dependencies: [.product(name: "Noglobe", package: "noglobe-swift")]),
]
```

In Xcode: **File > Add Package Dependencies**, with the same address. There are no other packages to install.

## Send a file to a customer

This program stores a statement for 90 days and prints a link that works for 30. Put the link into a mail; it opens without
an account or a password.

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let key = "2026/12/customer-1842.pdf"

try await storage.uploadFile(
    bucket: "statements", key: key, file: URL(fileURLWithPath: "statement.pdf"), expiresIn: .days(90))

let link = try storage.createLink(
    bucket: "statements", key: key, expiresIn: .days(30), downloadAs: "Statement December 2026.pdf")
print(link)
```

```text
https://files.example.com/statements/2026/12/customer-1842.pdf?…
```

Files are private: only this link opens this one file. Whoever has the link can open it, as often as they like, so send it only
to the customer. The key of the file can be read in the link, so use a number in it and not a name. To end a link early, delete
the file or disable the access key.

The whole case, with many customers and a job that can run twice, is in
[Send a file to a customer](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Send-a-file-to-a-customer.md).

## The access key

In the console, open **Buckets**, make the bucket `statements`, and choose **Connect an application**. The key you get works for
this bucket only. For the program above it needs this policy, which the console writes for you:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    { "Effect": "Allow", "Action": ["s3:PutObject", "s3:GetObject"], "Resource": "arn:aws:s3:::statements/*" }
  ]
}
```

**Never put a secret key into an app that people install.** Anybody can take it out of the app. Let the app ask your own server
for a link, and let the server make it with `createLink` or `createUploadLink`. The app then needs only `URLSession`:
[both sides, with code](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Send-a-file-to-a-customer.md#the-same-in-an-app).

## Files

For this program the key also needs the rights **List all files** and **Delete files**.

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

// From memory, with notes about the file
try await storage.upload(
    bucket: "statements", key: "notes/todo.txt", data: Data("call back".utf8), metadata: ["author": "office"])

// Back into memory, or into a file
let text = String(decoding: try await storage.download(bucket: "statements", key: "notes/todo.txt"), as: UTF8.self)
print(text)
try await storage.downloadFile(bucket: "statements", key: "notes/todo.txt", file: URL(fileURLWithPath: "todo.txt"))

// What is known about it
let info = try await storage.getInfo(bucket: "statements", key: "notes/todo.txt")
print(info.size, info.contentType ?? "", info.metadata)

// All files under a prefix, also if there are millions
for try await file in storage.list(bucket: "statements", prefix: "notes/") {
    print(file.key, file.size)
}

try await storage.delete(bucket: "statements", key: "notes/todo.txt")
print(try await storage.exists(bucket: "statements", key: "notes/todo.txt"))
```

```text
call back
9 text/plain; charset=utf-8 ["author": "office"]
notes/todo.txt 9
false
```

| Method of `NoglobeClient` | Does |
|---|---|
| `upload(bucket:key:data:…)` | Stores `Data` |
| `uploadFile(bucket:key:file:…)` | Stores a file from the disk without holding it in memory |
| `download(bucket:key:)` | Returns the content as `Data` |
| `downloadFile(bucket:key:file:)` | Writes the content to a file, which appears only when it is complete |
| `getInfo(bucket:key:)` | Size, type, dates and metadata |
| `exists(bucket:key:)` | Whether there is a file |
| `delete(bucket:key:)` | Deletes it; no error if there is nothing |
| `list(bucket:prefix:)` | All files under a prefix, for `for try await` |
| `createLink(bucket:key:expiresIn:downloadAs:)` | A link to download, up to 366 days |
| `createUploadLink(bucket:key:expiresIn:)` | A link to upload, up to 7 days |

Options of both uploads: `contentType`, `metadata`, `expiresIn` (60 seconds to 3650 days), and `overwrite: false` to keep a file that
is there. One upload is at most 5 GiB.

## Links to upload

Somebody without a key can send one file, for example an app or a web page:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let address = try storage.createUploadLink(
    bucket: "statements", key: "incoming/photo-1842.jpg", expiresIn: .minutes(10))

// The other side:
var request = URLRequest(url: address)
request.httpMethod = "PUT"
let (_, response) = try await URLSession.shared.upload(for: request, fromFile: URL(fileURLWithPath: "photo.jpg"))
print((response as! HTTPURLResponse).statusCode)
```

```text
200
```

## Administration

`NoglobeAdmin` makes buckets, users, keys and policies, and changes settings. For users, keys, policies and the cluster its key needs
a policy of its own with the `iam:` or `admin:` actions.

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let admin = try NoglobeAdmin(
    endpoint: "https://console.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

try await admin.createBucket(name: "invoices")
try await admin.createUser(name: "billing", policies: ["ReadWrite"])
let key = try await admin.createAccessKey("billing", description: "billing job", expiresInDays: 365)
print(key.accessKeyId)  // key.secretKey is shown only now: store it, do not print it
```

```text
…
```

[Common tasks and all calls](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Administration.md)

## Errors

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

do {
    try await storage.upload(
        bucket: "statements", key: "2026/12/customer-1842.pdf", data: Data("%PDF".utf8), overwrite: false)
} catch let error as NoglobeError where error.code == "PreconditionFailed" {
    print("the statement is there already")
} catch let error as NoglobeError {
    print("refused:", error.status, error.code, error.message, error.requestId)
} catch let error as URLError {
    print("not reachable:", error.localizedDescription)
}
```

```text
the statement is there already
```

Broken connections and overloaded servers are tried again by themselves, up to three times. Calls that could do harm the second
time are not: uploads with `overwrite: false`, and calls of `NoglobeAdmin` that change something.
[Codes, causes and remedies](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Errors-and-retries.md)

## Configuration

- `region` is `us-east-1` unless your server uses another one.
- `publicEndpoint` is the address in links, if people reach the storage under another one than your program.
- Make one client for the whole program. Many tasks can use it at once, and there is nothing to close.
- Certificates that the system trusts are trusted. If yours comes from your own authority, add the certificate of the authority to
  the system.

[All options](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Configuration.md)

## Versions

| Needs | Tested with |
|---|---|
| Swift 5.9, macOS 12 or iOS 15, noglobe 0.5 | Swift 6.4 on macOS 27 |

**iOS was not tested.** The code is written for Linux with Swift 6 too, but **it was not tested there**. The API may still change until
noglobe 1.0. If you come from 0.4, read
[Upgrading from 0.4](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Upgrading-from-0.4.md).

## Documentation

- [Home](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Home.md)
- [Getting started](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Getting-started.md)
- [Send a file to a customer](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Send-a-file-to-a-customer.md)
- [Files](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Files.md)
- [Links](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Links.md)
- [Administration](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Administration.md)
- [Errors and retries](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Errors-and-retries.md)
- [Configuration](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Configuration.md)
- [Upgrading from 0.4](https://github.com/noglobeio/noglobe-swift/blob/main/docs/wiki/Upgrading-from-0.4.md)
- About the server: [using noglobe from applications](https://noglobe.io/docs/clients.html),
  [the management API](https://noglobe.io/docs/api-reference.html), [start a server](https://noglobe.io/docs/quick-start.html)

## Contribute

The code is written in the [noglobe repository](https://github.com/noglobeio/noglobe), folder `clients/swift`. Please open issues and
pull requests there. The methods of `NoglobeAdmin` are generated: `node clients/generate.mjs`. Tests, with a server that is started and
removed again:

```sh
node clients/test-server.mjs -- swift test --package-path clients/swift
```

## Licence

[Apache-2.0](https://github.com/noglobeio/noglobe-swift/blob/main/LICENSE)
