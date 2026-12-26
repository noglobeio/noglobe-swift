# noglobe for Swift

[noglobe](https://noglobe.io) is storage for files on your own servers. An application sends it a
file and gets it back later, or gives somebody a link that opens this one file and ends by itself.

This library does that from Swift:

- **`NoglobeClient`** is for applications: store files, read them, list them, make links.
- **`NoglobeAdmin`** is for administration: buckets, users, access keys, policies, settings.

A *bucket* is a named place for files, like a drive. A *key* is the name of a file in it, such as
`2026/12/customer-1842.pdf`. An *access key* is what an application proves itself with. It has two
parts: the access key, which is a name, and the secret key, which is like a password.

## What it needs

| | |
|---|---|
| Swift | 5.9 or newer |
| System | macOS 12 or iOS 15, or newer |
| Server | noglobe 0.5 or newer |
| Other packages | none |

The tests ran on macOS 27 with Swift 6.4. **iOS was not tested.** The code is written for Linux with
Swift 6 too, but **it was not tested there**.

An app that people install must never contain a secret key. Read
[The same in an app](Send-a-file-to-a-customer.md#the-same-in-an-app) before you write one.

## The shortest useful program

It stores a file and prints a link that works for 30 days:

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
print(try storage.createLink(bucket: "statements", key: key, expiresIn: .days(30)))
```

[Getting started](Getting-started.md) shows how to get to the point where this runs.

## The pages

| Page | What it answers |
|---|---|
| [Getting started](Getting-started.md) | How do I install it, and how does the first program run? |
| [Send a file to a customer](Send-a-file-to-a-customer.md) | The whole case: a job that stores statements and mails links, and an app that shows them |
| [Files](Files.md) | Every method for files, with its options and errors |
| [Links](Links.md) | Links to download and to upload, also from a browser |
| [Administration](Administration.md) | Buckets, users, keys and policies from a program |
| [Errors and retries](Errors-and-retries.md) | What can go wrong, and what the library repeats by itself |
| [Configuration](Configuration.md) | All options, certificates, many tasks, tests of your application |
| [Upgrading from 0.4](Upgrading-from-0.4.md) | From sign-in with a password to access keys |

About the server: [documentation of noglobe](https://noglobe.io/docs/clients.html).
