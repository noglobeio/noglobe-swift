# Links

A link opens one file for somebody who has no account. It is signed with your access key and ends at a
time that you choose. The library computes it without asking the server, so you can make thousands of them
in a moment.

That also means: the library does not check whether the file exists. A link to a missing file is only
noticed by the person who opens it.

## A link to download

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let key = "2026/12/customer-1842.pdf"
try await storage.uploadFile(bucket: "statements", key: key, file: URL(fileURLWithPath: "statement.pdf"))

// The browser shows the PDF.
let show = try storage.createLink(bucket: "statements", key: key, expiresIn: .days(30))

// The browser saves it under this name.
let save = try storage.createLink(
    bucket: "statements", key: key, expiresIn: .days(30), downloadAs: "Statement December 2026.pdf")

for link in [show, save] {
    let (data, response) = try await URLSession.shared.data(from: link)
    let answer = response as! HTTPURLResponse
    print(answer.statusCode, !data.isEmpty, answer.value(forHTTPHeaderField: "Content-Disposition") ?? "shown")
}
```

```text
200 true shown
200 true attachment; filename="Statement December 2026.pdf"; filename*=UTF-8''Statement%20December%202026.pdf
```

- `expiresIn` is 1 second to 366 days. Anything else is an error with the code `InvalidArgument`.
- `downloadAs` may have letters of every script. Without it, the browser decides by the type of the file
  whether to show or to save it.
- The link opens what is stored under the key at that moment. If you replace the file, the same link opens
  the new one.
- The end of the link and the end of the file are two things. After `expiresIn` of the upload the file is
  gone, also if the link would still work. Let the file live at least as long as the link.

## A link to upload

`createUploadLink` lets somebody send one file without a key: an app, a browser, a partner. It takes an HTTP
`PUT` with the content.

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let address = try storage.createUploadLink(
    bucket: "statements", key: "incoming/signed-1842.pdf", expiresIn: .minutes(10))

// What the other side does with it. It needs neither the key nor this library.
var request = URLRequest(url: address)
request.httpMethod = "PUT"
request.setValue("application/pdf", forHTTPHeaderField: "Content-Type")
let (_, response) = try await URLSession.shared.upload(for: request, fromFile: URL(fileURLWithPath: "statement.pdf"))
print((response as! HTTPURLResponse).statusCode)

let info = try await storage.getInfo(bucket: "statements", key: "incoming/signed-1842.pdf")
print(info.contentType ?? "no type")
```

```text
200
application/pdf
```

- `expiresIn` is 1 second to 7 days. Minutes are usually enough.
- **The link can be used more than once until it ends**, and each `PUT` replaces the file before it. Use a
  new key for each upload, and choose it yourself.
- The sender chooses the content, the size and the `Content-Type`. Check the file before you trust it.
- Files that arrive this way stay until you delete them. To remove them by themselves, set a
  [rule for the bucket](Administration.md#delete-old-files-by-a-rule).

## Upload from a browser

A browser lets a web page send a file to another address only if that address agrees. The bucket needs a
rule that names your page. Set it in the console, in the settings of the bucket under **Access from web pages
(CORS)**, or once with an [administration key](Administration.md#the-key-it-needs):

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let admin = try NoglobeAdmin(
    endpoint: "https://console.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

try await admin.setBucketCors("statements", rules: [
    CorsRule(origins: ["https://app.example.com"], methods: ["PUT"], headers: ["content-type"], maxAge: 3600),
])
print("allowed")
```

```text
allowed
```

This replaces all rules of the bucket. It gives nobody access: the page still needs a link. Your server makes
it with `createUploadLink` and gives it to the page, which does the rest:

```js
async function send(address, file) {
  const answer = await fetch(address, { method: "PUT", body: file, headers: { "content-type": file.type } });
  if (!answer.ok) throw new Error(`the upload failed: ${answer.status}`);
}
```

The question of the browser before the upload and the upload itself were tested with Node.js, not in a
browser.

## If people use another address

Sometimes your application reaches the storage under an internal address, while people need the public one.
Give both. Requests go to `endpoint`, and links get `publicEndpoint`:

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "http://storage.internal:9000",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "",
    publicEndpoint: "https://files.example.com")

print(try storage.createLink(bucket: "statements", key: "2026/12/customer-1842.pdf", expiresIn: .days(30)))
```

```text
https://files.example.com/statements/2026/12/customer-1842.pdf?…
```

The address is part of the signature. Do not change it in a finished link, and let a proxy in front of the
storage pass the `Host` header on unchanged.

## End a link early

A single link cannot be taken back, because the server does not know about it. There are two ways:

- **Delete the file.** All links to it stop working. The next example shows it.
- **Disable the access key** that made the link, in the console under **My access keys** or with
  `setAccessKeyStatus`. This ends all links made with this key, so give each application its own one. A key
  that ends by itself ends its links too.

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let key = "2026/12/customer-1842.pdf"
let link = try storage.createLink(bucket: "statements", key: key, expiresIn: .days(30))
try await storage.delete(bucket: "statements", key: key)
let (_, response) = try await URLSession.shared.data(from: link)
print((response as! HTTPURLResponse).statusCode)
```

```text
404
```

The status is 404 if the key may list the bucket, and otherwise 403, like for a link that has ended.

## What everybody can see in a link

A link contains the address, the bucket, the key of the file, the access key, the end and `downloadAs`. It does
not contain the secret key. Do not put names, mail addresses or account numbers into the key of a file.
Treat the link itself like the file: do not write it into a log.

More about this: [What a link protects, and what it does
not](Send-a-file-to-a-customer.md#what-a-link-protects-and-what-it-does-not).
