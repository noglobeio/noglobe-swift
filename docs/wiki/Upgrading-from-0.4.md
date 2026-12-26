# Upgrading from 0.4

## What changed, and why

In 0.4 the library signed in like a person: with a user name, a password and a second factor. For a program that is the wrong
way. It needed the password of a person, it held a session that could end at any moment, and for files you needed another
library.

From 0.5 on a program has an **access key** and signs each request with it. There is no session, nothing to open and nothing to
close. A key can be limited to one bucket and disabled alone. The library now stores files too, and makes links that end by
themselves.

`Noglobe` is replaced by two types: `NoglobeClient` for files and links, and `NoglobeAdmin` for administration.

**Version 0.5 of the library needs a server of version 0.5 or newer.** Update the server first.

## Step by step

1. Update the server to 0.5.
2. For files, open the bucket in the console, choose **Connect an application**, and store the key where your program reads its
   secrets. For administration, make a key with a policy of its own, see [the key it needs](Administration.md#the-key-it-needs).
3. Change the version in `Package.swift` to `from: "0.5.0"`. The installation has not changed otherwise.
4. Replace `Noglobe(address)` and `login` with `NoglobeClient` or `NoglobeAdmin`. Remove `logout` and everything around the
   second factor.
5. Rename the calls as in the tables below. The compiler finds each place.
6. Remove the password and the TOTP secret from the settings of the program, and change the password of that user.

Before:

```text
let c = try Noglobe("https://storage.example.com")
try await c.login(user: "admin", password: password, totpSecret: secret)
try await c.createBucket(name: "photos")
try await c.putBucketTags("photos", tags: ["team": "media"])
try await c.logout()
```

After:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let admin = try NoglobeAdmin(
    endpoint: "https://console.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")
try await admin.createBucket(name: "photos")
try await admin.setBucketTags("photos", tags: ["team": "media"])
print("done")
```

```text
done
```

## Files

These calls are now in `NoglobeClient`. They have the labels `bucket:` and `key:`.

| 0.4 | 0.5 | Different |
|---|---|---|
| `putObject(_:data: .data(…), key:)` | `upload(bucket:key:data:)` | **Replaces an existing file, unless you give `overwrite: false`.** In 0.4 it was the other way round |
| `putObject(_:data: .file(…), key:)` | `uploadFile(bucket:key:file:)` | The same |
| `getObject(_:key:)` | `download(bucket:key:)` or `downloadFile(bucket:key:file:)` | You choose where the file goes; there is no temporary file to delete |
| `getObject(_:key:version:)` | none | Use an S3 SDK for old versions |
| `getObjectDetails(_:key:)` | `getInfo(bucket:key:)` | Returns `ObjectInfo` |
| `listObjects(_:prefix:after:)` | `list(bucket:prefix:)` | A loop over all files; no pages, and no folders |
| `beginUpload`, `uploadPart`, `completeUpload` | `uploadFile(bucket:key:file:)` | One upload is at most 5 GiB. For more, use an S3 SDK |
| `createLink(_:key:seconds:download:)` | `createLink(bucket:key:expiresIn:downloadAs:)` | Computed by the library, see [Links](Links.md) |
| `s3Settings(_:region:)` | none | Give the key to the S3 SDK directly |

The code for a file that exists was `ObjectExists` with status 409. It is `PreconditionFailed` with status 412 now.

The links that the server keeps in a list, as in the console, still exist: `createShareLink` and `deleteShareLink` of
`NoglobeAdmin`.

## Administration

| 0.4 | 0.5 |
|---|---|
| `putBucketPolicy` | `setBucketPolicy` |
| `putBucketLifecycle` | `setBucketLifecycle` |
| `putBucketTags` | `setBucketTags` |
| `putBucketCors` | `setBucketCors` |
| `putBucketNotifications` | `setBucketNotifications` |
| `putBucketReplication` | `setBucketReplication` |
| `putTarget` | `updateTarget` |
| `putObjectTags` | `setObjectTags` |
| `undeleteObject` | `restoreDeletedObject` |
| `setPublic` | `setPublicAccess` |
| `createLink` | `createShareLink` |
| `endLink` | `deleteShareLink` |
| `listUploads` | `listUnfinishedUploads` |
| `endSession` | `deleteSession` |
| `listUserKeys` | `listUserAccessKeys` |
| `createKey` | `createAccessKey` |
| `setKeyStatus` | `setAccessKeyStatus` |
| `deleteKey` | `deleteAccessKey` |
| `listAllKeys` | `listAccessKeys` |
| `listAllSessions` | `listSessions` |
| `putPolicy` | `setPolicy` |
| `checkPolicy` | `validatePolicy` |
| `simulate` | `simulatePolicy` |
| `putIdentityProvider` | `updateIdentityProvider` |
| `checkDisks` | `startDiskCheck` |
| `rebalance` | `setRebalancing` |

All other calls have kept their names and arguments. `deleteObjects` now returns a result: a folder is empty
when its `more` is `false`, so repeat the call until then.

These results have other names: `SetPublicResult` is `SetPublicAccessResult`, `ListUserKeysResult` is `ListUserAccessKeysResult`,
`ListAllKeysResult` is `ListAccessKeysResult`, `CheckPolicyResult` is `ValidatePolicyResult`, and `SimulateResult` is
`SimulatePolicyResult`.

## Gone

| 0.4 | Instead |
|---|---|
| `login`, `logout`, `getSession`, `listSignInProviders` | nothing: there is no session |
| `totp`, `startMfaEnrollment`, `finishMfaEnrollment`, `changePassword` | people do this in the console |
| `Payload` | `upload` takes `Data`, `uploadFile` a file |

## Errors

`NoglobeError` has the new field `requestId`. A wrong argument has the code `InvalidArgument` and the status 0. In 0.4 there were
`InvalidAddress` and `EmptyName`. The other codes are in [Errors and retries](Errors-and-retries.md).
