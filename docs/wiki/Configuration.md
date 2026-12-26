# Configuration

## NoglobeClient

| Option | Meaning | Default |
|---|---|---|
| `endpoint` | The S3 address of the server: `https://files.example.com`, with a port if it has one, without a path | needed |
| `accessKey` | The access key | needed |
| `secretKey` | The secret key | needed |
| `region` | The region in the configuration of the server | `us-east-1` |
| `publicEndpoint` | The address in links, [if people use another one](Links.md#if-people-use-another-address) | the `endpoint` |

## NoglobeAdmin

It has the same options without `publicEndpoint`. `endpoint` is the address of the console. On a single server
that is often the same as for files.

Both check the options when they are made and throw a `NoglobeError` with the code `InvalidArgument`. A host name
with other letters than `a` to `z` has to be written in its `xn--` form.

## Where the key comes from

Read it from the environment, or from what your system has for secrets. Do not write it into the source code, and
never into an app that people install. Printing a client shows its address and never a key:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")
print(storage)
```

```text
NoglobeClient(https://files.example.com)
```

This does not hold for `NewAccessKey`, the answer of `createAccessKey`. It contains the new secret key, so do not
print it.

## One client for the whole program

Make one client and use it everywhere, also from many tasks at once. It is `Sendable`, needs no lock, and keeps
connections open between requests. There is nothing to close.

One client sends up to 32 requests at the same time. Others wait, and their time limit does not run meanwhile.

## Certificates of your own authority

The library trusts what the system trusts. If the certificate of your server comes from your own authority, add
the certificate of the authority to the system:

- **macOS:** open it with *Keychain Access*, add it to the *System* keychain, and set it to *Always Trust*.
- **iOS:** install it as a profile, and switch it on under *Settings > General > About > Certificate Trust
  Settings*.
- **Linux:** add it to the CA certificates of the system, for example with `update-ca-certificates`.

There is no option to switch the check off. We have not tested a server with a certificate of an own authority with
this library.

On Apple systems an app may refuse `http://` addresses by itself (*App Transport Security*). Use `https://`.

## Proxies

The library has no option for a proxy. It uses `URLSession` with its usual settings, which on a Mac take the proxy
from the settings of the system. We have not tested this.

## Test your application

Do not spread calls of the library over your whole program. Put what you need behind a small protocol of your own.
Then a test can use a version that keeps everything in memory:

```swift
import Foundation
import Noglobe

/// What the application needs, in its own words.
protocol StatementStore: Sendable {
    func store(_ pdf: Data, customer: String) async throws -> URL
}

/// The real one.
struct NoglobeStatementStore: StatementStore {
    let storage: NoglobeClient

    func store(_ pdf: Data, customer: String) async throws -> URL {
        let key = "2026/12/customer-\(customer).pdf"
        try await storage.upload(bucket: "statements", key: key, data: pdf, expiresIn: .days(90))
        return try storage.createLink(bucket: "statements", key: key, expiresIn: .days(30))
    }
}

/// The one for tests.
actor MemoryStatementStore: StatementStore {
    private(set) var files: [String: Data] = [:]

    func store(_ pdf: Data, customer: String) async throws -> URL {
        files[customer] = pdf
        return URL(string: "https://files.example.com/\(customer)")!
    }
}

/// A part of the application. It does not know which one it has.
func mailText(for customer: String, pdf: Data, store: some StatementStore) async throws -> String {
    "Your statement: \(try await store.store(pdf, customer: customer))"
}

let memory = MemoryStatementStore()
print(try await mailText(for: "1842", pdf: Data("%PDF".utf8), store: memory))
print(await memory.files.count)

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")
print(try await mailText(for: "1842", pdf: Data("%PDF".utf8), store: NoglobeStatementStore(storage: storage)))
```

```text
Your statement: https://files.example.com/1842
1
Your statement: https://files.example.com/statements/2026/12/customer-1842.pdf?…
```

To test against a real server, [start one](https://noglobe.io/docs/quick-start.html) on your computer, with a bucket and
a key only for tests, and give its address to the program from outside.
