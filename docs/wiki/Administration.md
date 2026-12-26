# Administration

`NoglobeAdmin` does from a program what an administrator does in the console: make buckets, users, access keys and
policies, and change settings. Applications that only store files do not need it.

## The key it needs

For buckets, a key with the matching `s3:` rights is enough. For users, keys, policies and the cluster, the key needs
**a policy of its own** that names the `iam:` or `admin:` actions. A personal key never has these rights, not even one
of root.

Make the key in the console: sign in with a second factor, open **My access keys**, choose **Create access key**, and give it a
policy. This one is enough for the examples on this page:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:ListAllMyBuckets", "s3:CreateBucket", "s3:ListBucket",
        "s3:GetLifecycleConfiguration", "s3:PutLifecycleConfiguration",
        "iam:ListUsers", "iam:CreateUser", "iam:AttachUserPolicy",
        "iam:CreateServiceAccount", "iam:UpdateAccessKey", "iam:DeleteServiceAccount",
        "iam:CreatePolicy"
      ],
      "Resource": "*"
    }
  ]
}
```

- Only somebody who has these rights can put them into a key.
- The key cannot change the user it belongs to, and it cannot give others more than it may do itself.
- It works without a second factor. Store it like the password of an administrator, let it end by itself, and do not
  give it to the application that stores files.

More: [Users and policies](https://github.com/noglobeio/noglobe/blob/main/docs/wiki/Users-and-policies.md#keys-for-administration).

## Make a bucket

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let admin = try NoglobeAdmin(
    endpoint: "https://console.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

do {
    try await admin.createBucket(name: "statements")
    print("made")
} catch let error as NoglobeError where error.code == "BucketAlreadyOwnedByYou" {
    print("was there already")
}

for bucket in try await admin.listBuckets().buckets {
    print(bucket.name, bucket.objects, "files,", bucket.bytes, "bytes")
}
```

```text
made
statements 0 files, 0 bytes
```

```text
was there already
statements 0 files, 0 bytes
```

The second output is that of a second run. `createBucket` has more options: `versioning` keeps old versions of files,
`objectLock` protects files from being deleted, `encryption` encrypts new files on the disk.

`setBucketObjectLock` turns object lock on later; with `default: nil`, new files get no retention by themselves.

## An access key for an application

An application gets its own user and its own key. The key can do only what both the policies of the user and the
policy of the key allow:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let admin = try NoglobeAdmin(
    endpoint: "https://console.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let policy = """
    { "Version": "2012-10-17",
      "Statement": [{
        "Effect": "Allow",
        "Action": ["s3:PutObject", "s3:GetObject"],
        "Resource": "arn:aws:s3:::statements/*" }] }
    """

// A user without a password cannot sign in to the console.
try await admin.createUser(name: "statement-mailer", policies: ["ReadWrite"])
let key = try await admin.createAccessKey(
    "statement-mailer", description: "statement mailer", expiresInDays: 365, policy: policy)
print("access key", key.accessKeyId)

// The secret key is shown only now. Give it to what your system has for secrets; do not print it.
let storage = try NoglobeClient(
    endpoint: "https://files.example.com", accessKey: key.accessKeyId, secretKey: key.secretKey)
try await storage.upload(bucket: "statements", key: "test.txt", data: Data("works".utf8))
print("the key works")

// Stop the key. All links that were made with it stop working too.
try await admin.setAccessKeyStatus(key.accessKeyId, status: "inactive")
try await admin.deleteAccessKey(key.accessKeyId)
print("the key is gone")
```

```text
access key …
the key works
the key is gone
```

When a key ends, its links end too. A key that makes links for 30 days should therefore live longer than its last link.

## A policy

A policy says what somebody may do. The document is JSON in the format known from S3. Check it before you save it:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let admin = try NoglobeAdmin(
    endpoint: "https://console.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let document = """
    { "Version": "2012-10-17",
      "Statement": [{
        "Effect": "Allow",
        "Action": ["s3:GetObject", "s3:ListBucket"],
        "Resource": ["arn:aws:s3:::statements", "arn:aws:s3:::statements/*"] }] }
    """

let check = try await admin.validatePolicy(document: document)
if check.valid {
    try await admin.setPolicy(name: "ReadStatements", document: document)
    try await admin.createUser(name: "auditor")
    try await admin.attachUserPolicy("auditor", policy: "ReadStatements")
    print("saved and attached")
} else {
    print(check.path ?? "", check.message ?? "")
}
```

```text
saved and attached
```

`setPolicy` makes a policy or replaces it. Ready ones are `ReadOnly`, `ReadWrite`, `WriteOnly`, `StorageAdmin`, `IamAdmin`,
`SecurityAudit`, `Diagnostics` and `ConsoleAdmin`.

## Delete old files by a rule

A lifecycle rule deletes files by their age. Use it for files that arrive without an end, for example through upload links:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let admin = try NoglobeAdmin(
    endpoint: "https://console.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

// Read, add, write back: the call replaces all rules of the bucket.
var rules = try await admin.getBucketLifecycle("statements").rules
rules.append(LifecycleRule(id: "incoming", enabled: true, prefix: "incoming/", expireDays: 30))
try await admin.setBucketLifecycle("statements", rules: rules)
print(rules.count, "rule")
```

```text
1 rule
```

If the end depends on the single file, `expiresIn` of [`upload`](Files.md#upload-from-memory) is simpler.

## Any other call

`request` sends any call of the [management API](https://noglobe.io/docs/api-reference.html). Without `as:` the answer is a
`JSONValue`, which you read with names in brackets. With `as:` it becomes a type of yours:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let admin = try NoglobeAdmin(
    endpoint: "https://console.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let bucket = try await admin.request("GET", "/buckets/statements")
if case .string(let name)? = bucket["name"] {
    print(name)
}

struct Users: Decodable {
    struct User: Decodable { let name: String }
    let users: [User]
}
let answer = try await admin.request("GET", "/iam/users", as: Users.self)
print(answer.users.map(\.name).contains("auditor"))

try await admin.request("PUT", "/buckets/statements/lifecycle", body: ["rules": [LifecycleRule]()])
print("rules removed")
```

```text
statements
true
rules removed
```

Names in the path have to be percent-encoded, and a query goes into `query:`, not into the path.

## All calls

What is in the path comes first, without a label. Everything else has a label. An argument with `?` can be left out. All calls
are `async` and can throw. `set…` replaces a setting as a whole.

### Buckets

| Call | Does |
|---|---|
| `listBuckets()` | List buckets |
| `createBucket(name:, versioning:?, objectLock:?, encryption:?)` | Create a bucket |
| `getBucket(bucket)` | Details of a bucket |
| `deleteBucket(bucket)` | Delete an empty bucket |
| `getBucketPolicy(bucket)` | Read the bucket policy |
| `setBucketPolicy(bucket, document:)` | Replace the bucket policy |
| `deleteBucketPolicy(bucket)` | Remove the bucket policy |
| `setBucketVersioning(bucket, enabled:)` | Turn versioning on or suspend it |
| `setBucketEncryption(bucket, enabled:)` | Encrypt new objects on disk |
| `setBucketObjectLock(bucket, default:)` | Turn object lock on, or change the default retention |
| `getBucketLifecycle(bucket)` | Read the lifecycle rules |
| `setBucketLifecycle(bucket, rules:)` | Replace the lifecycle rules; an empty list removes them |
| `setBucketTags(bucket, tags:)` | Replace the tags of a bucket |
| `setBucketCors(bucket, rules:)` | Replace the rules for web pages of other origins; an empty list removes them |

### Files, versions and sharing

| Call | Does |
|---|---|
| `setObjectTags(bucket, key:, tags:)` | Replace the tags of an object |
| `listObjectVersions(bucket, key:)` | Versions of one object, newest first |
| `changeObjectVersion(bucket, key:, id:, action:)` | Make a version the current one, or delete it for good |
| `listDeletedObjects(bucket, prefix:?, after:?)` | Objects hidden by a delete marker |
| `restoreDeletedObject(bucket, key:, id:)` | Bring a deleted object back |
| `getSharing(bucket, key:?)` | What people without an account can read |
| `setPublicAccess(bucket, path:, public:)` | Make an object, a folder or the bucket public or private |
| `createShareLink(bucket, key:, seconds:, download:)` | Create a link to an object |
| `deleteShareLink(bucket, id:)` | End a link |
| `deleteObjects(bucket, keys:?, prefix:?)` | Delete up to 1000 keys, or a folder: repeat it while more is true |
| `listUnfinishedUploads(bucket)` | Unfinished multipart uploads |
| `abortUpload(bucket, key:, id:)` | Abort a multipart upload |

### Notifications and replication

| Call | Does |
|---|---|
| `getBucketNotifications(bucket)` | Read the notification rules and what waits to be sent |
| `setBucketNotifications(bucket, rules:)` | Replace the notification rules; the field queue is ignored |
| `getBucketReplication(bucket)` | Read the replication rules and what waits to be sent |
| `setBucketReplication(bucket, rules:)` | Replace the replication rules; the field queue is ignored |
| `syncBucketReplication(bucket, id:)` | Copy all objects again that the other side does not have |
| `listTargets()` | List web hooks and S3 servers |
| `createTarget(name:, kind:, url:, region:?, accessKey:?, secret:?, ca:?)` | Add a web hook or an S3 server |
| `updateTarget(target, kind:, url:, region:?, accessKey:?, secret:?, ca:?)` | Change a target |
| `deleteTarget(target)` | Remove a target that no bucket uses |
| `testTarget(target)` | Try to reach a target with its credentials |

### Users and groups

| Call | Does |
|---|---|
| `listUsers()` | List users |
| `createUser(name:, password:?, policies:?, groups:?)` | Create a user |
| `getUser(user)` | Details of a user |
| `deleteUser(user)` | Delete a user |
| `setUserStatus(user, status:)` | Enable or disable a user |
| `setUserPassword(user, password:)` | Set a user's password |
| `resetUserMfa(user)` | Remove a user's second factor |
| `attachUserPolicy(user, policy:)` | Attach a policy |
| `detachUserPolicy(user, policy)` | Detach a policy |
| `listGroups()` | List groups |
| `createGroup(name:)` | Create a group |
| `getGroup(group)` | Details of a group |
| `deleteGroup(group)` | Delete a group |
| `addGroupMember(group, user:)` | Add a member |
| `removeGroupMember(group, user)` | Remove a member |
| `attachGroupPolicy(group, policy:)` | Attach a policy |
| `detachGroupPolicy(group, policy)` | Detach a policy |

### Access keys and sessions

| Call | Does |
|---|---|
| `listUserSessions(user)` | Open sessions of a user |
| `deleteSession(sessionId)` | End a session |
| `listUserAccessKeys(user)` | List a user's access keys |
| `createAccessKey(user, description:?, expiresInDays:?, policy:?)` | Create an access key or service account |
| `setAccessKeyStatus(keyId, status:)` | Enable or disable a key |
| `deleteAccessKey(keyId)` | Delete a key |
| `listAccessKeys()` | Every access key |
| `listSessions()` | Every open session |

### Policies

| Call | Does |
|---|---|
| `listPolicies()` | List policies |
| `setPolicy(name:, document:)` | Create or change a policy |
| `getPolicy(policy)` | A policy with its versions |
| `deletePolicy(policy)` | Delete a policy |
| `validatePolicy(document:)` | Check a document without saving |
| `getPolicyCatalogue()` | Known actions, conditions and operators |
| `simulatePolicy(user:, action:, resource:, context:?)` | Would this request be allowed? |

### Single sign-on

| Call | Does |
|---|---|
| `listIdentityProviders()` | List providers |
| `createIdentityProvider(displayName:, enabled:, issuer:, clientId:, scopes:, usernameClaim:, createUsers:, id:?, clientSecret:?, groupsClaim:?, groupMappings:?, defaultGroups:?, removeClientSecret:?)` | Add a provider |
| `getIdentityProvider(provider)` | A provider |
| `updateIdentityProvider(provider, displayName:, enabled:, issuer:, clientId:, scopes:, usernameClaim:, createUsers:, id:?, clientSecret:?, groupsClaim:?, groupMappings:?, defaultGroups:?, removeClientSecret:?)` | Change a provider |
| `deleteIdentityProvider(provider)` | Remove a provider |
| `testIdentityProvider(issuer:)` | Read a provider's configuration |

### Server and cluster

| Call | Does |
|---|---|
| `getSecurityOverview()` | Findings for the security center |
| `getSystemInfo()` | Version and disks of this node |
| `getCluster()` | Nodes, disks and repairs |
| `declareDiskLost(diskId:)` | Declare a missing disk lost |
| `removeNode(node)` | Remove a stopped node |
| `startDiskCheck()` | Check all stored data now |
| `setRebalancing(running:)` | Start or stop moving data to disks and nodes that were added |

The fields of requests and answers are in the [reference of the management API](https://noglobe.io/docs/api-reference.html). In Swift
their names are written together: `expire_days` becomes `expireDays`. Times are Unix seconds. What the server may leave out is `nil`.
