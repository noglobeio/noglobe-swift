# Send a file to a customer

A company sends its customers a statement every month. The PDF is not attached to the mail. The mail
has a link to it: it works for 30 days, and after 90 days the server deletes the file.

This page has two programs:

- a [job for the command line](#the-job) that stores the statements and writes the mails,
- [an app](#the-same-in-an-app) that opens a statement and sends a photo, without holding a key.

## Before you begin

Make the bucket `statements` and a key for it, as in [Getting started](Getting-started.md). The
rights **Store files** and **Read files and create links to them** are enough.

The job reads `customers.csv`, with a customer number and a mail address in each line:

```csv
1842,customer-1842@example.com
1843,customer-1843@example.com
```

Another program has already put the PDFs into the folder `pdf`: `pdf/1842.pdf` and so on. If your
program makes them itself, see [Make the PDF in Swift](#make-the-pdf-in-swift).

## The job

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let folder = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

/// Stores the statement. It is no error if an earlier run has already done it.
func store(_ customer: String, as key: String) async throws {
    let pdf = folder.appendingPathComponent("pdf/\(customer).pdf")
    do {
        try await storage.uploadFile(
            bucket: "statements", key: key, file: pdf, expiresIn: .days(90), overwrite: false)
    } catch let error as NoglobeError where error.code == "PreconditionFailed" {
        print(customer, "was stored before")
    }
}

/// Hands the mail over. Here it becomes a file; put the call of your mail service in its place.
func send(to address: String, customer: String, link: URL) throws {
    let mail = """
        To: \(address)
        Subject: Your statement for December 2026

        Your statement is ready. This link works for 30 days:
        \(link)
        """
    let outbox = folder.appendingPathComponent("outbox")
    try FileManager.default.createDirectory(at: outbox, withIntermediateDirectories: true)
    try mail.write(to: outbox.appendingPathComponent("\(customer).eml"), atomically: true, encoding: .utf8)
}

// The customers who already have their mail. With a database, this is a column in it.
let doneFile = folder.appendingPathComponent("done-2026-12.txt")
var done: [String] = []
if FileManager.default.fileExists(atPath: doneFile.path) {
    done = try String(contentsOf: doneFile, encoding: .utf8).split(separator: "\n").map(String.init)
}

var failures = 0
let customers = try String(contentsOf: folder.appendingPathComponent("customers.csv"), encoding: .utf8)
for line in customers.split(separator: "\n") {
    let fields = line.split(separator: ",").map(String.init)
    guard fields.count == 2 else { continue }
    let (customer, address) = (fields[0], fields[1])
    if done.contains(customer) {
        print(customer, "has the mail")
        continue
    }
    do {
        let key = "2026/12/customer-\(customer).pdf"
        try await store(customer, as: key)
        let link = try storage.createLink(
            bucket: "statements", key: key, expiresIn: .days(30), downloadAs: "Statement December 2026.pdf")
        try send(to: address, customer: customer, link: link)
        done.append(customer)
        try done.joined(separator: "\n").write(to: doneFile, atomically: true, encoding: .utf8)
        print(customer, "sent")
    } catch {
        // One customer must not stop the others.
        failures += 1
        print(customer, "failed:", error)
    }
}
exit(failures == 0 ? 0 : 1)
```

The first run prints:

```text
1842 sent
1843 sent
```

Run it a second time, and nobody gets a second mail:

```text
1842 has the mail
1843 has the mail
```

Handing the mail to a mail service is left to you; the job was tested as it stands here, with files
in the folder `outbox`.

## Why it is written this way

**The key can be computed.** It is made of the month and the customer number, not of a random
number. A second run finds the same file and does not store another one.

**`overwrite: false` protects what was sent.** If the file is there, the server refuses the upload
with the code `PreconditionFailed`, and the customer's link keeps opening the same statement. If you
have to correct a statement, upload it once without `overwrite: false`. The link that was sent then
opens the new one.

**The list of finished customers is written after each mail.** If the job is stopped between a mail
and this line, that customer gets the mail once more at the next run. That is better than no mail.

**One failure does not end the job.** The library has already repeated what is worth it, see
[Errors and retries](Errors-and-retries.md). What still fails is printed, the exit code is 1, and the
next run tries only these customers again.

**An upload with `overwrite: false` is not repeated by the library**, because the first try may have
arrived. The next run of the job sorts it out: it finds the file or stores it.

## Make the PDF in Swift

On a Mac, CoreGraphics and CoreText can make one. `upload` takes the `Data` directly, so no file is
needed:

```swift
import CoreText
import Foundation
import Noglobe

func makeStatement(customer: String, balance: String) -> Data {
    let data = NSMutableData()
    var page = CGRect(x: 0, y: 0, width: 595, height: 842)  // A4
    let context = CGContext(consumer: CGDataConsumer(data: data)!, mediaBox: &page, nil)!
    context.beginPDFPage(nil)
    let font = CTFontCreateWithName("Helvetica" as CFString, 14, nil)
    for (i, line) in ["Statement December 2026", "Customer \(customer)", "Balance \(balance)"].enumerated() {
        let text = NSAttributedString(string: line, attributes: [.init(kCTFontAttributeName as String): font])
        context.textPosition = CGPoint(x: 72, y: 750 - 24 * CGFloat(i))
        CTLineDraw(CTLineCreateWithAttributedString(text), context)
    }
    context.endPDFPage()
    context.closePDF()
    return data as Data
}

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

let pdf = makeStatement(customer: "1844", balance: "120.50")
try await storage.upload(
    bucket: "statements", key: "2026/12/customer-1844.pdf", data: pdf, expiresIn: .days(90))
print("stored")
```

```text
stored
```

## The same in an app

**Never put the secret key into an app.** Anybody who installs the app can take the key out of it, and
then read and replace the files of all customers. Obfuscation and the keychain do not help, because
the app itself has to be able to read the key.

The app asks *your* server instead, which knows who is signed in:

1. The app asks your server for a link, with the session of the user.
2. Your server checks that this file belongs to this user, and makes a link for a few minutes.
3. The app downloads or uploads with this link, directly from or to the storage.

The app needs only `URLSession`. It does not need this library.

### On your server

This is the part that makes the links. It is written as a small command so that you can try it; in a
web server the two functions belong into a route, after the check who is signed in. We have not tested
it with a particular web framework.

```swift
import Foundation
import Noglobe

let env = ProcessInfo.processInfo.environment
let storage = try NoglobeClient(
    endpoint: "https://files.example.com",
    accessKey: env["NOGLOBE_ACCESS_KEY"] ?? "",
    secretKey: env["NOGLOBE_SECRET_KEY"] ?? "")

/// `customer` comes from the session, never from what the app sends.
func statementLink(customer: String) throws -> URL {
    try storage.createLink(
        bucket: "statements", key: "2026/12/customer-\(customer).pdf", expiresIn: .minutes(5))
}

/// The server chooses the key, so an app can never replace the file of somebody else.
func photoLink(customer: String) throws -> URL {
    try storage.createUploadLink(
        bucket: "statements", key: "photos/customer-\(customer)/\(UUID().uuidString).jpg", expiresIn: .minutes(5))
}

let wanted = CommandLine.arguments.dropFirst().first ?? "statement"
let link = try wanted == "photo" ? photoLink(customer: "1842") : statementLink(customer: "1842")
print(String(decoding: try JSONEncoder().encode(["url": link]), as: UTF8.self))
```

```text
{"url":"…"}
```

### In the app

```swift
import Foundation

/// Talks to your own server and to the links it gives. There is no key in here.
struct StatementService {
    let server = URL(string: "https://app.example.com/api")!

    struct Answer: Decodable { let url: URL }
    struct Refused: Error { let status: Int }

    /// Downloads the statement of the user who is signed in.
    func downloadStatement(to file: URL) async throws {
        let (received, response) = try await URLSession.shared.download(from: try await link("statement"))
        try check(response)
        if FileManager.default.fileExists(atPath: file.path) {
            try FileManager.default.removeItem(at: file)
        }
        try FileManager.default.moveItem(at: received, to: file)
    }

    /// Sends a photo from a file, so that a large one is not in memory.
    func sendPhoto(_ photo: URL) async throws {
        var request = URLRequest(url: try await link("photo"))
        request.httpMethod = "PUT"
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        let (_, response) = try await URLSession.shared.upload(for: request, fromFile: photo)
        try check(response)
    }

    private func link(_ name: String) async throws -> URL {
        let (data, response) = try await URLSession.shared.data(from: server.appendingPathComponent(name))
        try check(response)
        return try JSONDecoder().decode(Answer.self, from: data).url
    }

    private func check(_ response: URLResponse) throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw Refused(status: status) }
    }
}

let service = StatementService()
try await service.downloadStatement(to: URL(fileURLWithPath: "downloaded.pdf"))
try await service.sendPhoto(URL(fileURLWithPath: "photo.jpg"))
print("done")
```

```text
done
```

The last four lines only try it out; in an app, a button calls these methods. The example ran as a
program on a Mac, not on an iPhone.

If the storage answers 403, the link has ended: ask your server for a new one. Do not keep links in
the app.

## What a link protects, and what it does not

- **It opens one file.** Changing anything in the link makes it invalid, so nobody gets from it to
  another customer's statement.
- **Whoever has the link can open the file**, as often as they like until it ends. If the customer
  forwards the mail, the other person can read the statement too.
- **The link shows the key of the file and the name in `downloadAs`.** Use a number, not a name, a mail
  address or an account number. The customer number in the example can be read by whoever has the link.
- **To end it early**, delete the file or disable the access key, see
  [Links](Links.md#end-a-link-early).
- For very sensitive files, let the customer sign in to your application, and make a link for a few
  minutes there. That is what the [app](#the-same-in-an-app) does.
