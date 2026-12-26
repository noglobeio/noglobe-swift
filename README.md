# noglobe for Swift

[noglobe](https://noglobe.io) is open-source object storage for your own servers, with an
S3-compatible API and a web console. With this library an application stores files, gives
people links to them that end by themselves, and administers the storage.

macOS 12 or iOS 15, and Swift 5.9 or newer. No dependencies. The code is written for Linux with
Swift 6 too, but it is not tested there yet. In `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/noglobeio/noglobe-swift", from: "0.5.0"),
],
targets: [
    .target(name: "App", dependencies: [.product(name: "Noglobe", package: "noglobe-swift")]),
]
```

In Xcode: **File > Add Package Dependencies**, with the same address.

## Send a file to a customer

Store a statement for 90 days and mail a link that works for 30:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

try await storage.upload(
    bucket: "statements", key: "2026/12/customer-1842.pdf", data: pdf, expiresIn: .days(90))

let link = try storage.createLink(
    bucket: "statements", key: "2026/12/customer-1842.pdf", expiresIn: .days(30),
    downloadAs: "Statement December 2026.pdf")
// Put the link into the mail. It opens without an account or a password.
```

Files are private: only this link opens this one file, as often as the customer likes. After
30 days the link ends, after 90 days the server deletes the file. Whoever has the link can open
it, so send it only to the customer; to end it earlier, delete the file or disable the key.

Create the key in the console under **Access keys**, with a policy that allows only what the
application does:

```json
{ "Version": "2012-10-17",
  "Statement": [{ "Effect": "Allow", "Action": ["s3:PutObject", "s3:GetObject"], "Resource": "arn:aws:s3:::statements/*" }] }
```

## Apps on a phone or a Mac

**Never put a secret key into an app that people install.** Anybody can take it out of the app.
Such an app needs no key and not even this library: it asks your server, and the server makes a
link for one file with `createLink` or `createUploadLink`. The app opens the link with
`URLSession`:

```swift
var request = URLRequest(url: uploadLink)  // from your server
request.httpMethod = "PUT"
let (_, response) = try await URLSession.shared.upload(for: request, fromFile: photo)
```

## Files

```swift
try await storage.uploadFile(bucket: "photos", key: "cat.jpg", file: URL(fileURLWithPath: "/tmp/cat.jpg"))
try await storage.downloadFile(bucket: "photos", key: "cat.jpg", file: URL(fileURLWithPath: "/tmp/copy.jpg"))

let text = String(decoding: try await storage.download(bucket: "notes", key: "todo.txt"), as: UTF8.self)
let info = try await storage.getInfo(bucket: "notes", key: "todo.txt")  // info.size, info.expiresAt
if try await storage.exists(bucket: "notes", key: "old.txt") {
    try await storage.delete(bucket: "notes", key: "old.txt")
}

for try await file in storage.list(bucket: "photos", prefix: "2026/") {
    print(file.key, file.size)
}

// A browser or an app can send a file directly, with PUT.
let address = try storage.createUploadLink(bucket: "photos", key: "from-browser.jpg", expiresIn: .minutes(10))
```

`upload` takes `Data`, `uploadFile` a file of any size without holding it in memory. Options of
both: `contentType`, `metadata`, `expiresIn`, `overwrite: false`. `download` returns `Data`; for
large files use `downloadFile`. One upload is at most 5 GiB; for larger files use an S3 SDK with
the same address and key.

## Administration

```swift
let admin = try NoglobeAdmin(endpoint: "https://console.example.com", accessKey: accessKey, secretKey: secretKey)

try await admin.createBucket(name: "statements")
try await admin.createUser(name: "billing", policies: ["ReadOnly"])
let key = try await admin.createAccessKey("billing", description: "billing job")
```

Names in the path come first, everything else has a label. For users, keys, policies and the
cluster the access key needs a policy of its own that allows the `iam:` or `admin:` actions.

## Good to know

- There is nothing to open or close: each request is signed with the access key. Many tasks can
  share one client.
- Failures throw a `NoglobeError` with `status`, a stable `code` such as `NoSuchKey` or
  `AccessDenied`, and for files a `requestId` to find it in the server's log. Without a connection it is a
  `URLError`.
- Broken connections and overloaded servers are tried again, up to three times.
- If people reach the storage under another address than the application, give it as
  `publicEndpoint`: it is used in links.
- Certificates that the system trusts are trusted. If your server has one of a private
  authority, add the certificate of the authority to the system: on a Mac to the keychain, on
  Linux to the system's CA certificates.

## More

- [Using noglobe from applications](https://noglobe.io/docs/clients.html)
- [All calls of the management API](https://noglobe.io/docs/api-reference.html)
- [Start a server](https://noglobe.io/docs/quick-start.html) to try it

Version 0.5 of the library needs noglobe 0.5. The API may still change until noglobe 1.0.

## Licence

[Apache-2.0](LICENSE). The code is written in the
[noglobe repository](https://github.com/noglobeio/noglobe/tree/main/clients); please open
issues and pull requests there.
