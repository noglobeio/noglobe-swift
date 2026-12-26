# Errors and retries

## The two kinds of errors

| Type | When |
|---|---|
| `NoglobeError` | The server refused the request, or an argument cannot be right |
| `URLError` | There was no usable answer: no connection, a wrong certificate, no data for too long, or the task was cancelled |

Two others are rare: reading or writing a file of yours can throw a `CocoaError`, and an answer of the
management API that is not the expected JSON throws a `DecodingError`.

`NoglobeError` has:

| Field | Meaning |
|---|---|
| `status` | The HTTP status, such as 404. It is 0 if nothing was sent because an argument was wrong |
| `code` | A stable text such as `NoSuchKey`. Use this one in your code |
| `message` | A sentence for people. It may change |
| `requestId` | Finds the request in the log of the server. Empty for `NoglobeAdmin` and for wrong arguments |

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

do {
    _ = try await storage.download(bucket: "statements", key: "2026/12/customer-9999.pdf")
} catch let error as NoglobeError where error.code == "NoSuchKey" {
    print("there is no such statement")
} catch let error as NoglobeError {
    print("refused:", error, "request", error.requestId)
} catch let error as URLError {
    print("not reachable:", error.localizedDescription)
}

do {
    _ = try storage.createLink(bucket: "statements", key: "a.pdf", expiresIn: .days(1000))
} catch let error as NoglobeError {
    print(error.status, error.code, error.message)
}
```

```text
there is no such statement
0 InvalidArgument expiresIn must be 1 to 31622400 seconds
```

## The usual codes of files

| Code | Status | Cause | What to do |
|---|---|---|---|
| `InvalidArgument` | 0 | An argument is wrong; nothing was sent | Read the message |
| `AccessDenied` | 403 | The policy of the key does not allow it, the key is disabled, or the file is missing and the key may not list the bucket | Check the key and its [rights](Files.md#the-rights-of-the-key) |
| `InvalidAccessKeyId` | 403 | There is no such access key | Check it for typing errors; it may have been deleted |
| `SignatureDoesNotMatch` | 403 | The secret key is wrong, or a proxy changes the `Host` header | Check the secret key, also for a space or a line end |
| `RequestTimeTooSkewed` | 403 | The clock is wrong by more than 15 minutes | Set the clock, best by NTP |
| `ExpiredToken` | 400 | The access key has ended | Make a new key |
| `AuthorizationHeaderMalformed` | 400 | Often a wrong `region` | Use the region of the server |
| `NoSuchKey` | 404 | There is no such file, or it has ended | |
| `NotFound` | 404 | The same, from `getInfo` | |
| `NoSuchBucket` | 404 | There is no such bucket | Check the name |
| `PreconditionFailed` | 412 | `overwrite: false`, and the file is there | Usually fine: somebody was faster |
| `KeyTooLongError` | 400 | The key has more than 1024 bytes | Shorten it |
| `MetadataTooLarge` | 400 | The metadata has more than 2 KiB | Shorten it |
| `EntityTooLarge` | 400 | The upload is larger than 5 GiB | Use an S3 SDK, which sends it in parts |
| `SlowDown` | 503 | The server has too much to do | Try again later; the library already did |
| `InsufficientStorage` | 507 | The disks of the server are full | Tell who runs the server |

`getInfo` and `exists` see only the status, so for them each 403 is `AccessDenied` and each 404 is `NotFound`.

A status between 300 and 399 means that the address points to something that sends requests elsewhere, for
example from `http` to `https`. The library does not follow it. Use the final address as `endpoint`.

## The usual codes of the administration

| Code | Status | Cause |
|---|---|---|
| `AccessDenied` | 403 | The key has no policy of its own with this `iam:` or `admin:` action, see [the key it needs](Administration.md#the-key-it-needs) |
| `BadRequest` | 400 | A value is not allowed, for example the name of a bucket. The message says which |
| `MalformedPolicy` | 400 | The policy cannot be understood. The message says where |
| `NoSuchBucket`, `NoSuchEntity` | 404 | There is no such bucket, or no such user, group or policy |
| `BucketAlreadyOwnedByYou`, `EntityAlreadyExists` | 409 | The name is taken |
| `BucketNotEmpty` | 409 | Delete the files first |
| `Conflict` | 409 | It is still in use, for example a policy of a user |

## What is repeated

If the connection cannot be made or breaks, or the server answers 500, 502, 503 or 504, the library tries again:
up to three attempts, with a pause of about 0.2 and then 0.6 seconds. You see an error only after the last one.

| Request | Repeated |
|---|---|
| Every call of `NoglobeClient` | yes |
| `upload` and `uploadFile` with `overwrite: false` | no: the first try may have arrived |
| Calls of `NoglobeAdmin` that only read | yes |
| Calls of `NoglobeAdmin` that change something | no: look first whether it has happened |
| Everything else, such as 403 or 404 | no: the answer would be the same |

`URLSession` itself may repeat a reading request once more when a connection breaks. The server can therefore see
more attempts than three.

If a job has to survive a longer outage, let it run again later. [Send a file to a
customer](Send-a-file-to-a-customer.md#why-it-is-written-this-way) shows how to make that safe.

## Time limits

- If no data arrives for 60 seconds, the request fails with `URLError.timedOut` and is repeated as described above.
- There is no limit for a whole transfer that the library sets. The one of `URLSession` is seven days.
- `URLSession` has no separate limit for making a connection.

To give up earlier, cancel the task. A cancelled request is not repeated:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let work = Task {
    try await storage.uploadFile(
        bucket: "statements", key: "2026/12/customer-1842.pdf", file: URL(fileURLWithPath: "statement.pdf"))
}
work.cancel()

do {
    _ = try await work.value
    print("stored")
} catch is CancellationError {
    print("cancelled")
} catch let error as URLError where error.code == .cancelled {
    print("cancelled")
}
```

```text
cancelled
```
