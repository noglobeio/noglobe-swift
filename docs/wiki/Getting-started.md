# Getting started

At the end of this page a small program stores a PDF and prints a link to it. You need a Mac with
Swift, and the address of a noglobe server. To try it without one,
[start a server](https://noglobe.io/docs/quick-start.html) on your own computer.

## 1. Make a bucket and a key

In the console of noglobe:

1. Open **Buckets** and create the bucket `statements`. It is private: nobody can read it without a
   key or a link.
2. Open the bucket and choose **Connect an application**. Give the application a name, for example
   *statement mailer*. Leave **Store files** and **Read files and create links to them** checked.
3. Choose **Create key**. The console shows the access key and the secret key. The secret key is
   shown only once, so store it now.

This key works for this bucket only. The rights are explained in
[Files](Files.md#the-rights-of-the-key).

## 2. Make a package

Make a folder `Statements` with two files. The first is `Package.swift`:

```swift
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Statements",
    platforms: [.macOS(.v12)],
    dependencies: [
        .package(url: "https://github.com/noglobeio/noglobe-swift", from: "0.5.0"),
    ],
    targets: [
        .executableTarget(name: "Statements", dependencies: [.product(name: "Noglobe", package: "noglobe-swift")]),
    ]
)
```

In an Xcode project, use **File > Add Package Dependencies** with the address
`https://github.com/noglobeio/noglobe-swift` instead.

## 3. Write the program

The second file is `Sources/Statements/main.swift`. Replace `https://files.example.com` with the
address of your server.

```swift
import Foundation
import Noglobe

// The key comes from outside. It does not belong into the source code.
let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let key = "2026/12/customer-1842.pdf"

// Store the file. The server deletes it after 90 days.
let stored = try await storage.uploadFile(
    bucket: "statements", key: key, file: URL(fileURLWithPath: "statement.pdf"), expiresIn: .days(90))
print("stored, etag", stored.etag)

// Ask what the server knows about it.
let info = try await storage.getInfo(bucket: "statements", key: key)
print(info.size, "bytes,", info.contentType ?? "no type")

// Make a link that works for 30 days.
let link = try storage.createLink(
    bucket: "statements", key: key, expiresIn: .days(30), downloadAs: "Statement December 2026.pdf")
print(link)
```

What the parts do:

- `NoglobeClient` checks the address and the key texts, but does not connect yet. There is nothing to
  open or close.
- `uploadFile` reads the file piece by piece, so a large one needs little memory.
- `createLink` computes the link on your computer and asks nobody.

## 4. Run it

Put any PDF into the folder as `statement.pdf`, then:

```sh
export NOGLOBE_ACCESS_KEY="the access key"
export NOGLOBE_SECRET_KEY="the secret key"
swift run
```

It prints something like this:

```text
stored, etag "…"
… bytes, application/pdf
https://files.example.com/statements/2026/12/customer-1842.pdf?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=…&X-Amz-Date=…&X-Amz-Expires=2592000&X-Amz-SignedHeaders=host&response-content-disposition=…&X-Amz-Signature=…
```

Open the link in a browser: the file is saved as *Statement December 2026.pdf*.

## When it does not work

| What you see | What to check |
|---|---|
| `accessKey and secretKey are needed` | The two variables are not set in this terminal |
| `endpoint must be like https://files.example.com` | The address has a path, or `https://` is missing |
| `AccessDenied` | The key is for another bucket, or it is disabled |
| `InvalidAccessKeyId` | The access key has a typing error, or it was deleted |
| `SignatureDoesNotMatch` | The secret key has a typing error, or a space or a line end was copied with it |
| `RequestTimeTooSkewed` | The clock of your computer is wrong by more than 15 minutes |
| `NoSuchBucket` | The bucket has another name |
| A `URLError` | The server cannot be reached: address, port, firewall, certificate |

More of them are in [Errors and retries](Errors-and-retries.md).

Next: [Send a file to a customer](Send-a-file-to-a-customer.md).
