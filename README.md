# noglobe client for Swift

[noglobe](https://noglobe.io) is open-source object storage for your own servers, with an
S3-compatible API and a web console. This library is for its management API: buckets,
users, access keys, policies, replication, the cluster. It covers everything the console
can do.

## Install

macOS 12 or iOS 15, and Swift 5.9 or newer. No dependencies. With the Swift Package
Manager, in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/noglobeio/noglobe-swift", branch: "main"),
],
targets: [
    .target(name: "App", dependencies: [.product(name: "Noglobe", package: "noglobe-swift")]),
]
```

In Xcode: **File > Add Package Dependencies**, with the same address. Linux is not supported.

## Example

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let c = try Noglobe("https://storage.example.com")
try await c.login(user: "admin", password: env["PASSWORD"]!, totpSecret: env["TOTP_SECRET"])

try await c.createBucket(name: "photos")
try await c.createUser(name: "website", policies: ["ReadOnly"])
let key = try await c.createKey("website", description: "web server")
let s3 = c.s3Settings(key)  // endpoint, region, accessKeyId, secretAccessKey

try await c.logout()
```

Applications that store objects should use the AWS SDK for Swift; `s3Settings()` returns
what it needs.

## Good to know

- Every call of the [console API](https://github.com/noglobeio/noglobe/blob/main/docs/wiki/Console-API.md)
  has a method: names in the path come first, everything else has a label.
- Failures throw a `NoglobeError` with `status` and a stable `code` such as
  `AccessDenied`.
- `putObject` takes `.data(...)` or `.file(...)`. `getObject` returns a temporary file:
  move or delete it. Files of any size need little memory.
- `Noglobe` is an actor, so several tasks can share one.

The calls are generated: `node clients/generate.mjs` in the noglobe repository. Tests against
a fresh server: `NOGLOBE_TEST_ADDRESS=... NOGLOBE_TEST_PASSWORD=... swift test`

## More

- [Using noglobe from applications](https://noglobe.io/docs/clients.html)
- [The management API](https://noglobe.io/docs/console-api.html) and
  [all of its calls](https://noglobe.io/docs/api-reference.html)
- [Start a server](https://noglobe.io/docs/quick-start.html) to try it

The version of the library follows its own count; it works with noglobe 0.4. The API may
still change until noglobe 1.0.

## Licence

[Apache-2.0](LICENSE). The code is written in the
[noglobe repository](https://github.com/noglobeio/noglobe/tree/main/clients); please open
issues and pull requests there.
