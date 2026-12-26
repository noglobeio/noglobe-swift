// Written by clients/generate.mjs from docs/api/openapi.json.
import Foundation

/// Part of an answer or a request. What the server may leave out is nil.
public struct Session: Codable, Sendable, Equatable {
    /// One of ok, mfa_required, mfa_enrollment_required
    public var status: String
    public var user: String
    public var csrfToken: String

    public init(status: String, user: String, csrfToken: String) {
        self.status = status
        self.user = user
        self.csrfToken = csrfToken
    }

    enum CodingKeys: String, CodingKey {
        case status = "status"
        case user = "user"
        case csrfToken = "csrf_token"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct SessionInfo: Codable, Sendable, Equatable {
    public var user: String
    public var isRoot: Bool
    /// Actions on users and the deployment, such as iam:CreateUser, that work on at least one resource. Empty until the second factor is done
    public var permissions: [String]
    /// One of ok, mfa_required, mfa_enrollment_required
    public var status: String
    public var mfaEnrolled: Bool
    public var hasPassword: Bool
    public var csrfToken: String
    /// Unix seconds
    public var expiresAtUnix: Int
    public var idleTimeoutSecs: Int

    public init(user: String, isRoot: Bool, permissions: [String], status: String, mfaEnrolled: Bool, hasPassword: Bool, csrfToken: String, expiresAtUnix: Int, idleTimeoutSecs: Int) {
        self.user = user
        self.isRoot = isRoot
        self.permissions = permissions
        self.status = status
        self.mfaEnrolled = mfaEnrolled
        self.hasPassword = hasPassword
        self.csrfToken = csrfToken
        self.expiresAtUnix = expiresAtUnix
        self.idleTimeoutSecs = idleTimeoutSecs
    }

    enum CodingKeys: String, CodingKey {
        case user = "user"
        case isRoot = "is_root"
        case permissions = "permissions"
        case status = "status"
        case mfaEnrolled = "mfa_enrolled"
        case hasPassword = "has_password"
        case csrfToken = "csrf_token"
        case expiresAtUnix = "expires_at_unix"
        case idleTimeoutSecs = "idle_timeout_secs"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct AccessKey: Codable, Sendable, Equatable {
    public var accessKeyId: String
    public var owner: String
    /// One of active, inactive
    public var status: String
    /// Unix seconds
    public var createdAt: Int
    public var expiresAt: Int?
    public var serviceAccount: Bool
    public var description: String

    public init(accessKeyId: String, owner: String, status: String, createdAt: Int, expiresAt: Int? = nil, serviceAccount: Bool, description: String) {
        self.accessKeyId = accessKeyId
        self.owner = owner
        self.status = status
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.serviceAccount = serviceAccount
        self.description = description
    }

    enum CodingKeys: String, CodingKey {
        case accessKeyId = "access_key_id"
        case owner = "owner"
        case status = "status"
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case serviceAccount = "service_account"
        case description = "description"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct NewAccessKey: Codable, Sendable, Equatable {
    public var accessKeyId: String
    public var owner: String
    /// One of active, inactive
    public var status: String
    /// Unix seconds
    public var createdAt: Int
    public var expiresAt: Int?
    public var serviceAccount: Bool
    public var description: String
    /// Returned only here
    public var secretKey: String

    public init(accessKeyId: String, owner: String, status: String, createdAt: Int, expiresAt: Int? = nil, serviceAccount: Bool, description: String, secretKey: String) {
        self.accessKeyId = accessKeyId
        self.owner = owner
        self.status = status
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.serviceAccount = serviceAccount
        self.description = description
        self.secretKey = secretKey
    }

    enum CodingKeys: String, CodingKey {
        case accessKeyId = "access_key_id"
        case owner = "owner"
        case status = "status"
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case serviceAccount = "service_account"
        case description = "description"
        case secretKey = "secret_key"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct User: Codable, Sendable, Equatable {
    public var name: String
    public var isRoot: Bool
    /// One of active, disabled
    public var status: String
    /// Unix seconds
    public var createdAt: Int
    public var mfaEnabled: Bool
    public var groups: [String]
    public var policies: [String]
    public var locked: Bool
    public var passwordSet: Bool

    public init(name: String, isRoot: Bool, status: String, createdAt: Int, mfaEnabled: Bool, groups: [String], policies: [String], locked: Bool, passwordSet: Bool) {
        self.name = name
        self.isRoot = isRoot
        self.status = status
        self.createdAt = createdAt
        self.mfaEnabled = mfaEnabled
        self.groups = groups
        self.policies = policies
        self.locked = locked
        self.passwordSet = passwordSet
    }

    enum CodingKeys: String, CodingKey {
        case name = "name"
        case isRoot = "is_root"
        case status = "status"
        case createdAt = "created_at"
        case mfaEnabled = "mfa_enabled"
        case groups = "groups"
        case policies = "policies"
        case locked = "locked"
        case passwordSet = "password_set"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct UserDetail: Codable, Sendable, Equatable {
    public var name: String
    public var isRoot: Bool
    /// One of active, disabled
    public var status: String
    /// Unix seconds
    public var createdAt: Int
    public var mfaEnabled: Bool
    public var groups: [String]
    public var policies: [String]
    public var locked: Bool
    public var passwordSet: Bool
    public var isSelf: Bool
    /// False if this user has administrative rights that the caller lacks
    public var canManage: Bool
    public var sessionCount: Int
    public var accessKeys: [AccessKey]

    public init(name: String, isRoot: Bool, status: String, createdAt: Int, mfaEnabled: Bool, groups: [String], policies: [String], locked: Bool, passwordSet: Bool, isSelf: Bool, canManage: Bool, sessionCount: Int, accessKeys: [AccessKey]) {
        self.name = name
        self.isRoot = isRoot
        self.status = status
        self.createdAt = createdAt
        self.mfaEnabled = mfaEnabled
        self.groups = groups
        self.policies = policies
        self.locked = locked
        self.passwordSet = passwordSet
        self.isSelf = isSelf
        self.canManage = canManage
        self.sessionCount = sessionCount
        self.accessKeys = accessKeys
    }

    enum CodingKeys: String, CodingKey {
        case name = "name"
        case isRoot = "is_root"
        case status = "status"
        case createdAt = "created_at"
        case mfaEnabled = "mfa_enabled"
        case groups = "groups"
        case policies = "policies"
        case locked = "locked"
        case passwordSet = "password_set"
        case isSelf = "is_self"
        case canManage = "can_manage"
        case sessionCount = "session_count"
        case accessKeys = "access_keys"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct Group: Codable, Sendable, Equatable {
    public var name: String
    /// Unix seconds
    public var createdAt: Int
    public var members: [String]
    public var policies: [String]

    public init(name: String, createdAt: Int, members: [String], policies: [String]) {
        self.name = name
        self.createdAt = createdAt
        self.members = members
        self.policies = policies
    }

    enum CodingKeys: String, CodingKey {
        case name = "name"
        case createdAt = "created_at"
        case members = "members"
        case policies = "policies"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct Bucket: Codable, Sendable, Equatable {
    public var name: String
    /// Unix seconds
    public var createdAt: Int
    public var objects: Int
    public var bytes: Int
    public var hasPolicy: Bool
    /// Readable without an account: everything, or something in it. One of all, some, 
    public var `public`: String?

    public init(name: String, createdAt: Int, objects: Int, bytes: Int, hasPolicy: Bool, `public`: String? = nil) {
        self.name = name
        self.createdAt = createdAt
        self.objects = objects
        self.bytes = bytes
        self.hasPolicy = hasPolicy
        self.`public` = `public`
    }

    enum CodingKeys: String, CodingKey {
        case name = "name"
        case createdAt = "created_at"
        case objects = "objects"
        case bytes = "bytes"
        case hasPolicy = "has_policy"
        case `public` = "public"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct Link: Codable, Sendable, Equatable {
    public var id: String
    public var key: String
    public var by: String
    /// Unix seconds
    public var createdAt: Int
    /// Unix seconds
    public var expiresAt: Int
    public var download: Bool
    /// Path and query of the link, for its creator and root
    public var address: String?

    public init(id: String, key: String, by: String, createdAt: Int, expiresAt: Int, download: Bool, address: String? = nil) {
        self.id = id
        self.key = key
        self.by = by
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.download = download
        self.address = address
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case key = "key"
        case by = "by"
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case download = "download"
        case address = "address"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct LifecycleRule: Codable, Sendable, Equatable {
    public var id: String
    public var enabled: Bool
    public var prefix: String
    public var largerThan: Int?
    public var smallerThan: Int?
    public var expireDays: Int?
    /// Unix seconds, midnight UTC
    public var expireDate: Int?
    public var expireMarkers: Bool?
    public var noncurrentDays: Int?
    public var noncurrentKeep: Int?
    public var abortDays: Int?
    /// Only objects with all of these tags
    public var tags: [String: String]?

    public init(id: String, enabled: Bool, prefix: String, largerThan: Int? = nil, smallerThan: Int? = nil, expireDays: Int? = nil, expireDate: Int? = nil, expireMarkers: Bool? = nil, noncurrentDays: Int? = nil, noncurrentKeep: Int? = nil, abortDays: Int? = nil, tags: [String: String]? = nil) {
        self.id = id
        self.enabled = enabled
        self.prefix = prefix
        self.largerThan = largerThan
        self.smallerThan = smallerThan
        self.expireDays = expireDays
        self.expireDate = expireDate
        self.expireMarkers = expireMarkers
        self.noncurrentDays = noncurrentDays
        self.noncurrentKeep = noncurrentKeep
        self.abortDays = abortDays
        self.tags = tags
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case enabled = "enabled"
        case prefix = "prefix"
        case largerThan = "larger_than"
        case smallerThan = "smaller_than"
        case expireDays = "expire_days"
        case expireDate = "expire_date"
        case expireMarkers = "expire_markers"
        case noncurrentDays = "noncurrent_days"
        case noncurrentKeep = "noncurrent_keep"
        case abortDays = "abort_days"
        case tags = "tags"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct CorsRule: Codable, Sendable, Equatable {
    public var id: String?
    public var origins: [String]
    public var methods: [String]
    public var headers: [String]?
    public var expose: [String]?
    /// Seconds
    public var maxAge: Int?

    public init(id: String? = nil, origins: [String], methods: [String], headers: [String]? = nil, expose: [String]? = nil, maxAge: Int? = nil) {
        self.id = id
        self.origins = origins
        self.methods = methods
        self.headers = headers
        self.expose = expose
        self.maxAge = maxAge
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case origins = "origins"
        case methods = "methods"
        case headers = "headers"
        case expose = "expose"
        case maxAge = "max_age"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct Queue: Codable, Sendable, Equatable {
    /// Events that are not sent yet
    public var waiting: Int
    /// Events dropped because too many were waiting
    public var lost: Int
    /// Why the last attempt failed
    public var error: String?
    /// Unix seconds
    public var since: Int?
    /// Existing objects are being copied
    public var syncing: Bool?

    public init(waiting: Int, lost: Int, error: String? = nil, since: Int? = nil, syncing: Bool? = nil) {
        self.waiting = waiting
        self.lost = lost
        self.error = error
        self.since = since
        self.syncing = syncing
    }

    enum CodingKeys: String, CodingKey {
        case waiting = "waiting"
        case lost = "lost"
        case error = "error"
        case since = "since"
        case syncing = "syncing"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct NotificationRule: Codable, Sendable, Equatable {
    public var id: String
    /// Name of a web hook
    public var target: String
    /// Such as s3:ObjectCreated:*
    public var events: [String]
    public var prefix: String?
    public var suffix: String?
    public var queue: Queue?

    public init(id: String, target: String, events: [String], prefix: String? = nil, suffix: String? = nil, queue: Queue? = nil) {
        self.id = id
        self.target = target
        self.events = events
        self.prefix = prefix
        self.suffix = suffix
        self.queue = queue
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case target = "target"
        case events = "events"
        case prefix = "prefix"
        case suffix = "suffix"
        case queue = "queue"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ReplicationRule: Codable, Sendable, Equatable {
    public var id: String
    public var enabled: Bool
    /// Name of an S3 server
    public var target: String
    /// Bucket on that server
    public var bucket: String
    public var prefix: String?
    /// Also delete there what is deleted here
    public var deletes: Bool?
    /// Copy the objects that exist already
    public var existing: Bool?
    public var queue: Queue?

    public init(id: String, enabled: Bool, target: String, bucket: String, prefix: String? = nil, deletes: Bool? = nil, existing: Bool? = nil, queue: Queue? = nil) {
        self.id = id
        self.enabled = enabled
        self.target = target
        self.bucket = bucket
        self.prefix = prefix
        self.deletes = deletes
        self.existing = existing
        self.queue = queue
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case enabled = "enabled"
        case target = "target"
        case bucket = "bucket"
        case prefix = "prefix"
        case deletes = "deletes"
        case existing = "existing"
        case queue = "queue"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct Target: Codable, Sendable, Equatable {
    public var name: String
    /// One of webhook, s3
    public var kind: String
    public var url: String
    public var region: String
    public var accessKey: String
    public var hasSecret: Bool
    /// Certificate authority in PEM format; empty: the public ones
    public var ca: String
    /// Buckets that use it
    public var buckets: [String]

    public init(name: String, kind: String, url: String, region: String, accessKey: String, hasSecret: Bool, ca: String, buckets: [String]) {
        self.name = name
        self.kind = kind
        self.url = url
        self.region = region
        self.accessKey = accessKey
        self.hasSecret = hasSecret
        self.ca = ca
        self.buckets = buckets
    }

    enum CodingKeys: String, CodingKey {
        case name = "name"
        case kind = "kind"
        case url = "url"
        case region = "region"
        case accessKey = "access_key"
        case hasSecret = "has_secret"
        case ca = "ca"
        case buckets = "buckets"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct DiskCheck: Codable, Sendable, Equatable {
    /// Unix seconds; null: requested, not begun
    public var startedAt: Int?
    /// Unix seconds; null: running
    public var finishedAt: Int?
    public var chunks: Int
    public var bytes: Int
    /// Bad copies that are replaced from good ones
    public var replaced: Int
    /// Bad copies without a good one
    public var lost: Int
    public var lostObjects: [String]
    /// Why the check ended early
    public var stopped: String?

    public init(startedAt: Int? = nil, finishedAt: Int? = nil, chunks: Int, bytes: Int, replaced: Int, lost: Int, lostObjects: [String], stopped: String? = nil) {
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.chunks = chunks
        self.bytes = bytes
        self.replaced = replaced
        self.lost = lost
        self.lostObjects = lostObjects
        self.stopped = stopped
    }

    enum CodingKeys: String, CodingKey {
        case startedAt = "started_at"
        case finishedAt = "finished_at"
        case chunks = "chunks"
        case bytes = "bytes"
        case replaced = "replaced"
        case lost = "lost"
        case lostObjects = "lost_objects"
        case stopped = "stopped"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ObjectVersion: Codable, Sendable, Equatable {
    public var id: String
    public var latest: Bool
    public var marker: Bool
    public var size: Int?
    public var etag: String?
    /// Unix seconds
    public var modified: Int
    public var legalHold: Bool
    public var retention: ObjectVersionRetention?

    public init(id: String, latest: Bool, marker: Bool, size: Int? = nil, etag: String? = nil, modified: Int, legalHold: Bool, retention: ObjectVersionRetention? = nil) {
        self.id = id
        self.latest = latest
        self.marker = marker
        self.size = size
        self.etag = etag
        self.modified = modified
        self.legalHold = legalHold
        self.retention = retention
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case latest = "latest"
        case marker = "marker"
        case size = "size"
        case etag = "etag"
        case modified = "modified"
        case legalHold = "legal_hold"
        case retention = "retention"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ObjectVersionRetention: Codable, Sendable, Equatable {
    /// One of GOVERNANCE, COMPLIANCE
    public var mode: String
    /// Unix seconds
    public var until: Int

    public init(mode: String, until: Int) {
        self.mode = mode
        self.until = until
    }

    enum CodingKeys: String, CodingKey {
        case mode = "mode"
        case until = "until"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct Provider: Codable, Sendable, Equatable {
    public var id: String?
    public var displayName: String
    public var enabled: Bool
    public var issuer: String
    public var clientId: String
    /// Write only; leave out to keep it
    public var clientSecret: String?
    public var scopes: [String]
    public var usernameClaim: String
    public var groupsClaim: String?
    public var groupMappings: [String: [String]]?
    public var defaultGroups: [String]?
    /// Create an account at the first sign-in
    public var createUsers: Bool
    /// Only when changing a provider
    public var removeClientSecret: Bool?

    public init(id: String? = nil, displayName: String, enabled: Bool, issuer: String, clientId: String, clientSecret: String? = nil, scopes: [String], usernameClaim: String, groupsClaim: String? = nil, groupMappings: [String: [String]]? = nil, defaultGroups: [String]? = nil, createUsers: Bool, removeClientSecret: Bool? = nil) {
        self.id = id
        self.displayName = displayName
        self.enabled = enabled
        self.issuer = issuer
        self.clientId = clientId
        self.clientSecret = clientSecret
        self.scopes = scopes
        self.usernameClaim = usernameClaim
        self.groupsClaim = groupsClaim
        self.groupMappings = groupMappings
        self.defaultGroups = defaultGroups
        self.createUsers = createUsers
        self.removeClientSecret = removeClientSecret
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case displayName = "display_name"
        case enabled = "enabled"
        case issuer = "issuer"
        case clientId = "client_id"
        case clientSecret = "client_secret"
        case scopes = "scopes"
        case usernameClaim = "username_claim"
        case groupsClaim = "groups_claim"
        case groupMappings = "group_mappings"
        case defaultGroups = "default_groups"
        case createUsers = "create_users"
        case removeClientSecret = "remove_client_secret"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct Cluster: Codable, Sendable, Equatable {
    /// One of standalone, distributed
    public var mode: String
    public var node: Int
    public var leader: Int?
    public var voters: ClusterVoters
    public var nodes: [ClusterNode]
    public var disks: [ClusterDisk]
    public var repair: ClusterRepair
    public var scrub: ClusterScrub
    public var rebalance: ClusterRebalance

    public init(mode: String, node: Int, leader: Int? = nil, voters: ClusterVoters, nodes: [ClusterNode], disks: [ClusterDisk], repair: ClusterRepair, scrub: ClusterScrub, rebalance: ClusterRebalance) {
        self.mode = mode
        self.node = node
        self.leader = leader
        self.voters = voters
        self.nodes = nodes
        self.disks = disks
        self.repair = repair
        self.scrub = scrub
        self.rebalance = rebalance
    }

    enum CodingKeys: String, CodingKey {
        case mode = "mode"
        case node = "node"
        case leader = "leader"
        case voters = "voters"
        case nodes = "nodes"
        case disks = "disks"
        case repair = "repair"
        case scrub = "scrub"
        case rebalance = "rebalance"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ClusterVoters: Codable, Sendable, Equatable {
    public var total: Int
    public var online: Int
    public var needed: Int

    public init(total: Int, online: Int, needed: Int) {
        self.total = total
        self.online = online
        self.needed = needed
    }

    enum CodingKeys: String, CodingKey {
        case total = "total"
        case online = "online"
        case needed = "needed"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ClusterNode: Codable, Sendable, Equatable {
    public var id: Int
    public var address: String?
    /// One of leader, follower, joining, not a member
    public var role: String
    public var online: Bool
    public var this: Bool

    public init(id: Int, address: String? = nil, role: String, online: Bool, this: Bool) {
        self.id = id
        self.address = address
        self.role = role
        self.online = online
        self.this = this
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case address = "address"
        case role = "role"
        case online = "online"
        case this = "this"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ClusterDisk: Codable, Sendable, Equatable {
    public var id: String
    public var node: Int?
    /// One of online, missing, lost
    public var status: String
    public var inUse: Bool
    public var sizeBytes: Int?
    public var freeBytes: Int?
    /// False if too little space is left for new data
    public var acceptsData: Bool?

    public init(id: String, node: Int? = nil, status: String, inUse: Bool, sizeBytes: Int? = nil, freeBytes: Int? = nil, acceptsData: Bool? = nil) {
        self.id = id
        self.node = node
        self.status = status
        self.inUse = inUse
        self.sizeBytes = sizeBytes
        self.freeBytes = freeBytes
        self.acceptsData = acceptsData
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case node = "node"
        case status = "status"
        case inUse = "in_use"
        case sizeBytes = "size_bytes"
        case freeBytes = "free_bytes"
        case acceptsData = "accepts_data"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ClusterRepair: Codable, Sendable, Equatable {
    public var queued: Int
    public var more: Bool

    public init(queued: Int, more: Bool) {
        self.queued = queued
        self.more = more
    }

    enum CodingKeys: String, CodingKey {
        case queued = "queued"
        case more = "more"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ClusterScrub: Codable, Sendable, Equatable {
    /// Every disk is checked so often; 0: never
    public var days: Int
    /// By disk id
    public var disks: [String: DiskCheck]

    public init(days: Int, disks: [String: DiskCheck]) {
        self.days = days
        self.disks = disks
    }

    enum CodingKeys: String, CodingKey {
        case days = "days"
        case disks = "disks"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ClusterRebalance: Codable, Sendable, Equatable {
    public var running: Bool
    public var startedAt: Int?
    public var finishedAt: Int?
    public var checked: Int
    public var moved: Int
    public var bytes: Int
    public var failed: Int
    /// Why it does not go on at the moment
    public var waiting: String?

    public init(running: Bool, startedAt: Int? = nil, finishedAt: Int? = nil, checked: Int, moved: Int, bytes: Int, failed: Int, waiting: String? = nil) {
        self.running = running
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.checked = checked
        self.moved = moved
        self.bytes = bytes
        self.failed = failed
        self.waiting = waiting
    }

    enum CodingKeys: String, CodingKey {
        case running = "running"
        case startedAt = "started_at"
        case finishedAt = "finished_at"
        case checked = "checked"
        case moved = "moved"
        case bytes = "bytes"
        case failed = "failed"
        case waiting = "waiting"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct StartMfaEnrollmentResult: Codable, Sendable, Equatable {
    public var secret: String
    public var otpauthUri: String
    public var enrollmentToken: String

    public init(secret: String, otpauthUri: String, enrollmentToken: String) {
        self.secret = secret
        self.otpauthUri = otpauthUri
        self.enrollmentToken = enrollmentToken
    }

    enum CodingKeys: String, CodingKey {
        case secret = "secret"
        case otpauthUri = "otpauth_uri"
        case enrollmentToken = "enrollment_token"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct FinishMfaEnrollmentResult: Codable, Sendable, Equatable {
    public var status: String
    public var recoveryCodes: [String]

    public init(status: String, recoveryCodes: [String]) {
        self.status = status
        self.recoveryCodes = recoveryCodes
    }

    enum CodingKeys: String, CodingKey {
        case status = "status"
        case recoveryCodes = "recovery_codes"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListBucketsResult: Codable, Sendable, Equatable {
    public var buckets: [Bucket]
    public var canCreate: Bool

    public init(buckets: [Bucket], canCreate: Bool) {
        self.buckets = buckets
        self.canCreate = canCreate
    }

    enum CodingKeys: String, CodingKey {
        case buckets = "buckets"
        case canCreate = "can_create"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct GetBucketPolicyResult: Codable, Sendable, Equatable {
    public var document: String?

    public init(document: String? = nil) {
        self.document = document
    }

    enum CodingKeys: String, CodingKey {
        case document = "document"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct SetBucketObjectLockDefault: Codable, Sendable, Equatable {
    /// One of GOVERNANCE, COMPLIANCE
    public var mode: String
    public var period: Int
    public var years: Bool

    public init(mode: String, period: Int, years: Bool) {
        self.mode = mode
        self.period = period
        self.years = years
    }

    enum CodingKeys: String, CodingKey {
        case mode = "mode"
        case period = "period"
        case years = "years"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct GetBucketLifecycleResult: Codable, Sendable, Equatable {
    public var rules: [LifecycleRule]

    public init(rules: [LifecycleRule]) {
        self.rules = rules
    }

    enum CodingKeys: String, CodingKey {
        case rules = "rules"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct GetBucketNotificationsResult: Codable, Sendable, Equatable {
    public var rules: [NotificationRule]
    public var targets: [String]

    public init(rules: [NotificationRule], targets: [String]) {
        self.rules = rules
        self.targets = targets
    }

    enum CodingKeys: String, CodingKey {
        case rules = "rules"
        case targets = "targets"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct GetBucketReplicationResult: Codable, Sendable, Equatable {
    public var rules: [ReplicationRule]
    public var targets: [String]

    public init(rules: [ReplicationRule], targets: [String]) {
        self.rules = rules
        self.targets = targets
    }

    enum CodingKeys: String, CodingKey {
        case rules = "rules"
        case targets = "targets"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListTargetsResult: Codable, Sendable, Equatable {
    public var targets: [Target]

    public init(targets: [Target]) {
        self.targets = targets
    }

    enum CodingKeys: String, CodingKey {
        case targets = "targets"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct TestTargetResult: Codable, Sendable, Equatable {
    public var ok: Bool
    public var message: String

    public init(ok: Bool, message: String) {
        self.ok = ok
        self.message = message
    }

    enum CodingKeys: String, CodingKey {
        case ok = "ok"
        case message = "message"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListObjectVersionsResult: Codable, Sendable, Equatable {
    public var versions: [ObjectVersion]
    public var more: Bool

    public init(versions: [ObjectVersion], more: Bool) {
        self.versions = versions
        self.more = more
    }

    enum CodingKeys: String, CodingKey {
        case versions = "versions"
        case more = "more"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListDeletedObjectsResult: Codable, Sendable, Equatable {
    public var entries: [ListDeletedObjectsResultEntry]
    public var next: String?

    public init(entries: [ListDeletedObjectsResultEntry], next: String? = nil) {
        self.entries = entries
        self.next = next
    }

    enum CodingKeys: String, CodingKey {
        case entries = "entries"
        case next = "next"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListDeletedObjectsResultEntry: Codable, Sendable, Equatable {
    public var key: String
    public var id: String
    /// Unix seconds
    public var deletedAt: Int

    public init(key: String, id: String, deletedAt: Int) {
        self.key = key
        self.id = id
        self.deletedAt = deletedAt
    }

    enum CodingKeys: String, CodingKey {
        case key = "key"
        case id = "id"
        case deletedAt = "deleted_at"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct GetSharingResult: Codable, Sendable, Equatable {
    public var enabled: Bool
    public var base: String?
    public var `public`: [GetSharingResultPublic]
    public var links: [Link]
    public var canPublishAll: Bool

    public init(enabled: Bool, base: String? = nil, `public`: [GetSharingResultPublic], links: [Link], canPublishAll: Bool) {
        self.enabled = enabled
        self.base = base
        self.`public` = `public`
        self.links = links
        self.canPublishAll = canPublishAll
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case base = "base"
        case `public` = "public"
        case links = "links"
        case canPublishAll = "can_publish_all"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct GetSharingResultPublic: Codable, Sendable, Equatable {
    public var path: String
    public var address: String
    public var by: String
    /// Unix seconds
    public var at: Int

    public init(path: String, address: String, by: String, at: Int) {
        self.path = path
        self.address = address
        self.by = by
        self.at = at
    }

    enum CodingKeys: String, CodingKey {
        case path = "path"
        case address = "address"
        case by = "by"
        case at = "at"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct SetPublicResult: Codable, Sendable, Equatable {
    public var address: String

    public init(address: String) {
        self.address = address
    }

    enum CodingKeys: String, CodingKey {
        case address = "address"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct PutObjectResult: Codable, Sendable, Equatable {
    public var etag: String

    public init(etag: String) {
        self.etag = etag
    }

    enum CodingKeys: String, CodingKey {
        case etag = "etag"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct BeginUploadResult: Codable, Sendable, Equatable {
    public var id: String

    public init(id: String) {
        self.id = id
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct UploadPartResult: Codable, Sendable, Equatable {
    public var etag: String

    public init(etag: String) {
        self.etag = etag
    }

    enum CodingKeys: String, CodingKey {
        case etag = "etag"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct CompleteUploadPart: Codable, Sendable, Equatable {
    public var part: Int
    public var etag: String

    public init(part: Int, etag: String) {
        self.part = part
        self.etag = etag
    }

    enum CodingKeys: String, CodingKey {
        case part = "part"
        case etag = "etag"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct CompleteUploadResult: Codable, Sendable, Equatable {
    public var etag: String

    public init(etag: String) {
        self.etag = etag
    }

    enum CodingKeys: String, CodingKey {
        case etag = "etag"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListUsersResult: Codable, Sendable, Equatable {
    public var users: [User]

    public init(users: [User]) {
        self.users = users
    }

    enum CodingKeys: String, CodingKey {
        case users = "users"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListUserKeysResult: Codable, Sendable, Equatable {
    public var accessKeys: [AccessKey]

    public init(accessKeys: [AccessKey]) {
        self.accessKeys = accessKeys
    }

    enum CodingKeys: String, CodingKey {
        case accessKeys = "access_keys"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListGroupsResult: Codable, Sendable, Equatable {
    public var groups: [Group]

    public init(groups: [Group]) {
        self.groups = groups
    }

    enum CodingKeys: String, CodingKey {
        case groups = "groups"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct CheckPolicyResult: Codable, Sendable, Equatable {
    public var valid: Bool
    public var path: String?
    public var message: String?

    public init(valid: Bool, path: String? = nil, message: String? = nil) {
        self.valid = valid
        self.path = path
        self.message = message
    }

    enum CodingKeys: String, CodingKey {
        case valid = "valid"
        case path = "path"
        case message = "message"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct SimulateResult: Codable, Sendable, Equatable {
    public var allowed: Bool
    public var reason: String
    public var matched: [JSONValue]

    public init(allowed: Bool, reason: String, matched: [JSONValue]) {
        self.allowed = allowed
        self.reason = reason
        self.matched = matched
    }

    enum CodingKeys: String, CodingKey {
        case allowed = "allowed"
        case reason = "reason"
        case matched = "matched"
    }
}

/// Part of an answer or a request. What the server may leave out is nil.
public struct ListAllKeysResult: Codable, Sendable, Equatable {
    public var keys: [AccessKey]

    public init(keys: [AccessKey]) {
        self.keys = keys
    }

    enum CodingKeys: String, CodingKey {
        case keys = "keys"
    }
}

extension Noglobe {
    /// Begin two-factor enrollment.
    @discardableResult
    public func startMfaEnrollment(currentPassword: String? = nil) async throws -> StartMfaEnrollmentResult {
        try await call("POST", "/auth/mfa/enroll/start", [], ["current_password": currentPassword])
    }

    /// Confirm two-factor enrollment.
    @discardableResult
    public func finishMfaEnrollment(enrollmentToken: String, code: String) async throws -> FinishMfaEnrollmentResult {
        try await call("POST", "/auth/mfa/enroll/finish", [], ["enrollment_token": enrollmentToken, "code": code])
    }

    /// Who is signed in, and what they may administer.
    @discardableResult
    public func getSession() async throws -> SessionInfo {
        try await call("GET", "/auth/session", [], nil)
    }

    /// Change your password.
    public func changePassword(currentPassword: String, newPassword: String) async throws {
        try await callEmpty("POST", "/auth/password", [], ["current_password": currentPassword, "new_password": newPassword])
    }

    /// Providers offered on the sign-in page.
    @discardableResult
    public func listSignInProviders() async throws -> JSONValue {
        try await call("GET", "/auth/providers", [], nil)
    }

    /// List buckets.
    @discardableResult
    public func listBuckets() async throws -> ListBucketsResult {
        try await call("GET", "/buckets", [], nil)
    }

    /// Create a bucket.
    public func createBucket(name: String, versioning: Bool? = nil, objectLock: Bool? = nil, encryption: Bool? = nil) async throws {
        try await callEmpty("POST", "/buckets", [], ["name": name, "versioning": versioning, "object_lock": objectLock, "encryption": encryption])
    }

    /// Details of a bucket.
    @discardableResult
    public func getBucket(_ bucket: String) async throws -> JSONValue {
        try await call("GET", Self.path("/buckets/{bucket}", bucket), [], nil)
    }

    /// Delete an empty bucket.
    public func deleteBucket(_ bucket: String) async throws {
        try await callEmpty("DELETE", Self.path("/buckets/{bucket}", bucket), [], nil)
    }

    /// Read the bucket policy.
    @discardableResult
    public func getBucketPolicy(_ bucket: String) async throws -> GetBucketPolicyResult {
        try await call("GET", Self.path("/buckets/{bucket}/policy", bucket), [], nil)
    }

    /// Replace the bucket policy.
    public func putBucketPolicy(_ bucket: String, document: String) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/policy", bucket), [], ["document": document])
    }

    /// Remove the bucket policy.
    public func deleteBucketPolicy(_ bucket: String) async throws {
        try await callEmpty("DELETE", Self.path("/buckets/{bucket}/policy", bucket), [], nil)
    }

    /// Turn versioning on or suspend it.
    public func setBucketVersioning(_ bucket: String, enabled: Bool) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/versioning", bucket), [], ["enabled": enabled])
    }

    /// Encrypt new objects on disk.
    public func setBucketEncryption(_ bucket: String, enabled: Bool) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/encryption", bucket), [], ["enabled": enabled])
    }

    /// Turn object lock on, or change the default retention.
    public func setBucketObjectLock(_ bucket: String, `default`: SetBucketObjectLockDefault) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/object-lock", bucket), [], ["default": `default`])
    }

    /// Read the lifecycle rules.
    @discardableResult
    public func getBucketLifecycle(_ bucket: String) async throws -> GetBucketLifecycleResult {
        try await call("GET", Self.path("/buckets/{bucket}/lifecycle", bucket), [], nil)
    }

    /// Replace the lifecycle rules; an empty list removes them.
    public func putBucketLifecycle(_ bucket: String, rules: [LifecycleRule]) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/lifecycle", bucket), [], ["rules": rules])
    }

    /// Replace the tags of a bucket.
    public func putBucketTags(_ bucket: String, tags: [String: String]) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/tags", bucket), [], ["tags": tags])
    }

    /// Replace the rules for web pages of other origins; an empty list removes them.
    public func putBucketCors(_ bucket: String, rules: [CorsRule]) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/cors", bucket), [], ["rules": rules])
    }

    /// Read the notification rules and what waits to be sent.
    @discardableResult
    public func getBucketNotifications(_ bucket: String) async throws -> GetBucketNotificationsResult {
        try await call("GET", Self.path("/buckets/{bucket}/notifications", bucket), [], nil)
    }

    /// Replace the notification rules; the field queue is ignored.
    public func putBucketNotifications(_ bucket: String, rules: [NotificationRule]) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/notifications", bucket), [], ["rules": rules])
    }

    /// Read the replication rules and what waits to be sent.
    @discardableResult
    public func getBucketReplication(_ bucket: String) async throws -> GetBucketReplicationResult {
        try await call("GET", Self.path("/buckets/{bucket}/replication", bucket), [], nil)
    }

    /// Replace the replication rules; the field queue is ignored.
    public func putBucketReplication(_ bucket: String, rules: [ReplicationRule]) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/replication", bucket), [], ["rules": rules])
    }

    /// Copy all objects again that the other side does not have.
    public func syncBucketReplication(_ bucket: String, id: String) async throws {
        try await callEmpty("POST", Self.path("/buckets/{bucket}/replication/sync", bucket), [], ["id": id])
    }

    /// List web hooks and S3 servers.
    @discardableResult
    public func listTargets() async throws -> ListTargetsResult {
        try await call("GET", "/admin/targets", [], nil)
    }

    /// Add a web hook or an S3 server.
    public func createTarget(name: String, kind: String, url: String, region: String? = nil, accessKey: String? = nil, secret: String? = nil, ca: String? = nil) async throws {
        try await callEmpty("POST", "/admin/targets", [], ["name": name, "kind": kind, "url": url, "region": region, "access_key": accessKey, "secret": secret, "ca": ca])
    }

    /// Change a target.
    public func putTarget(_ target: String, kind: String, url: String, region: String? = nil, accessKey: String? = nil, secret: String? = nil, ca: String? = nil) async throws {
        try await callEmpty("PUT", Self.path("/admin/targets/{name}", target), [], ["kind": kind, "url": url, "region": region, "access_key": accessKey, "secret": secret, "ca": ca])
    }

    /// Remove a target that no bucket uses.
    public func deleteTarget(_ target: String) async throws {
        try await callEmpty("DELETE", Self.path("/admin/targets/{name}", target), [], nil)
    }

    /// Try to reach a target with its credentials.
    @discardableResult
    public func testTarget(_ target: String) async throws -> TestTargetResult {
        try await call("POST", Self.path("/admin/targets/{name}/test", target), [], nil)
    }

    /// Replace the tags of an object.
    public func putObjectTags(_ bucket: String, key: String, tags: [String: String]) async throws {
        try await callEmpty("PUT", Self.path("/buckets/{bucket}/object/tags", bucket), [("key", "\(key)")], ["tags": tags])
    }

    /// Versions of one object, newest first.
    @discardableResult
    public func listObjectVersions(_ bucket: String, key: String) async throws -> ListObjectVersionsResult {
        try await call("GET", Self.path("/buckets/{bucket}/versions", bucket), [("key", "\(key)")], nil)
    }

    /// Make a version the current one, or delete it for good.
    public func changeObjectVersion(_ bucket: String, key: String, id: String, action: String) async throws {
        try await callEmpty("POST", Self.path("/buckets/{bucket}/versions", bucket), [], ["key": key, "id": id, "action": action])
    }

    /// Objects hidden by a delete marker.
    @discardableResult
    public func listDeletedObjects(_ bucket: String, prefix: String? = nil, after: String? = nil) async throws -> ListDeletedObjectsResult {
        try await call("GET", Self.path("/buckets/{bucket}/deleted", bucket), [("prefix", prefix.map { "\($0)" }), ("after", after.map { "\($0)" })], nil)
    }

    /// Bring a deleted object back.
    public func undeleteObject(_ bucket: String, key: String, id: String) async throws {
        try await callEmpty("POST", Self.path("/buckets/{bucket}/undelete", bucket), [], ["key": key, "id": id])
    }

    /// List one folder level.
    @discardableResult
    public func listObjects(_ bucket: String, prefix: String? = nil, after: String? = nil) async throws -> JSONValue {
        try await call("GET", Self.path("/buckets/{bucket}/objects", bucket), [("prefix", prefix.map { "\($0)" }), ("after", after.map { "\($0)" })], nil)
    }

    /// What people without an account can read.
    @discardableResult
    public func getSharing(_ bucket: String, key: String? = nil) async throws -> GetSharingResult {
        try await call("GET", Self.path("/buckets/{bucket}/sharing", bucket), [("key", key.map { "\($0)" })], nil)
    }

    /// Make an object, a folder or the bucket public or private.
    @discardableResult
    public func setPublic(_ bucket: String, path: String, `public`: Bool) async throws -> SetPublicResult {
        try await call("PUT", Self.path("/buckets/{bucket}/sharing/public", bucket), [], ["path": path, "public": `public`])
    }

    /// Create a link to an object.
    @discardableResult
    public func createLink(_ bucket: String, key: String, seconds: Int, download: Bool) async throws -> Link {
        try await call("POST", Self.path("/buckets/{bucket}/sharing/links", bucket), [], ["key": key, "seconds": seconds, "download": download])
    }

    /// End a link.
    public func endLink(_ bucket: String, id: String) async throws {
        try await callEmpty("DELETE", Self.path("/buckets/{bucket}/sharing/links", bucket), [("id", "\(id)")], nil)
    }

    /// Details of an object.
    @discardableResult
    public func getObjectDetails(_ bucket: String, key: String) async throws -> JSONValue {
        try await call("GET", Self.path("/buckets/{bucket}/object", bucket), [("key", "\(key)")], nil)
    }

    /// Upload an object (the body is its content).
    @discardableResult
    public func putObject(_ bucket: String, data: Payload, key: String, overwrite: Bool? = nil) async throws -> PutObjectResult {
        try await upload("PUT", Self.path("/buckets/{bucket}/object", bucket), [("key", "\(key)"), ("overwrite", overwrite.map { "\($0)" })], data)
    }

    /// Download an object.
    /// The result is a temporary file: move or delete it.
    public func getObject(_ bucket: String, key: String, version: String? = nil) async throws -> URL {
        try await download("GET", Self.path("/buckets/{bucket}/download", bucket), [("key", "\(key)"), ("version", version.map { "\($0)" })])
    }

    /// Delete keys or a whole prefix, up to 500 objects per call.
    public func deleteObjects(_ bucket: String, keys: [String]? = nil, prefix: String? = nil) async throws {
        try await callEmpty("POST", Self.path("/buckets/{bucket}/delete", bucket), [], ["keys": keys, "prefix": prefix])
    }

    /// Unfinished multipart uploads.
    @discardableResult
    public func listUploads(_ bucket: String) async throws -> JSONValue {
        try await call("GET", Self.path("/buckets/{bucket}/uploads", bucket), [], nil)
    }

    /// Begin to upload a large object in parts.
    @discardableResult
    public func beginUpload(_ bucket: String, key: String, contentType: String? = nil, overwrite: Bool? = nil) async throws -> BeginUploadResult {
        try await call("POST", Self.path("/buckets/{bucket}/uploads", bucket), [], ["key": key, "content_type": contentType, "overwrite": overwrite])
    }

    /// Abort a multipart upload.
    public func abortUpload(_ bucket: String, key: String, id: String) async throws {
        try await callEmpty("DELETE", Self.path("/buckets/{bucket}/uploads", bucket), [("key", "\(key)"), ("id", "\(id)")], nil)
    }

    /// Upload one part (the body is its content): 5 MiB to 5 GiB, the last may be smaller.
    @discardableResult
    public func uploadPart(_ bucket: String, data: Payload, key: String, id: String, part: Int) async throws -> UploadPartResult {
        try await upload("PUT", Self.path("/buckets/{bucket}/uploads/part", bucket), [("key", "\(key)"), ("id", "\(id)"), ("part", "\(part)")], data)
    }

    /// Make an object of the parts.
    @discardableResult
    public func completeUpload(_ bucket: String, key: String, id: String, parts: [CompleteUploadPart], overwrite: Bool? = nil) async throws -> CompleteUploadResult {
        try await call("POST", Self.path("/buckets/{bucket}/uploads/complete", bucket), [], ["key": key, "id": id, "parts": parts, "overwrite": overwrite])
    }

    /// List users.
    @discardableResult
    public func listUsers() async throws -> ListUsersResult {
        try await call("GET", "/iam/users", [], nil)
    }

    /// Create a user.
    public func createUser(name: String, password: String? = nil, policies: [String]? = nil, groups: [String]? = nil) async throws {
        try await callEmpty("POST", "/iam/users", [], ["name": name, "password": password, "policies": policies, "groups": groups])
    }

    /// Details of a user.
    @discardableResult
    public func getUser(_ user: String) async throws -> UserDetail {
        try await call("GET", Self.path("/iam/users/{name}", user), [], nil)
    }

    /// Delete a user.
    public func deleteUser(_ user: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/users/{name}", user), [], nil)
    }

    /// Enable or disable a user.
    public func setUserStatus(_ user: String, status: String) async throws {
        try await callEmpty("POST", Self.path("/iam/users/{name}/status", user), [], ["status": status])
    }

    /// Set a user's password.
    public func setUserPassword(_ user: String, password: String) async throws {
        try await callEmpty("POST", Self.path("/iam/users/{name}/password", user), [], ["password": password])
    }

    /// Remove a user's second factor.
    public func resetUserMfa(_ user: String) async throws {
        try await callEmpty("POST", Self.path("/iam/users/{name}/mfa/reset", user), [], nil)
    }

    /// Attach a policy.
    public func attachUserPolicy(_ user: String, policy: String) async throws {
        try await callEmpty("POST", Self.path("/iam/users/{name}/policies", user), [], ["policy": policy])
    }

    /// Detach a policy.
    public func detachUserPolicy(_ user: String, _ policy: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/users/{name}/policies/{policy}", user, policy), [], nil)
    }

    /// Open sessions of a user.
    @discardableResult
    public func listUserSessions(_ user: String) async throws -> JSONValue {
        try await call("GET", Self.path("/iam/users/{name}/sessions", user), [], nil)
    }

    /// End a session.
    public func endSession(_ sessionId: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/sessions/{id}", sessionId), [], nil)
    }

    /// List a user's access keys.
    @discardableResult
    public func listUserKeys(_ user: String) async throws -> ListUserKeysResult {
        try await call("GET", Self.path("/iam/users/{name}/keys", user), [], nil)
    }

    /// Create an access key or service account.
    @discardableResult
    public func createKey(_ user: String, description: String? = nil, expiresInDays: Int? = nil, policy: String? = nil) async throws -> NewAccessKey {
        try await call("POST", Self.path("/iam/users/{name}/keys", user), [], ["description": description, "expires_in_days": expiresInDays, "policy": policy])
    }

    /// Enable or disable a key.
    public func setKeyStatus(_ keyId: String, status: String) async throws {
        try await callEmpty("POST", Self.path("/iam/keys/{id}/status", keyId), [], ["status": status])
    }

    /// Delete a key.
    public func deleteKey(_ keyId: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/keys/{id}", keyId), [], nil)
    }

    /// List groups.
    @discardableResult
    public func listGroups() async throws -> ListGroupsResult {
        try await call("GET", "/iam/groups", [], nil)
    }

    /// Create a group.
    public func createGroup(name: String) async throws {
        try await callEmpty("POST", "/iam/groups", [], ["name": name])
    }

    /// Details of a group.
    @discardableResult
    public func getGroup(_ group: String) async throws -> Group {
        try await call("GET", Self.path("/iam/groups/{name}", group), [], nil)
    }

    /// Delete a group.
    public func deleteGroup(_ group: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/groups/{name}", group), [], nil)
    }

    /// Add a member.
    public func addGroupMember(_ group: String, user: String) async throws {
        try await callEmpty("POST", Self.path("/iam/groups/{name}/members", group), [], ["user": user])
    }

    /// Remove a member.
    public func removeGroupMember(_ group: String, _ user: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/groups/{name}/members/{user}", group, user), [], nil)
    }

    /// Attach a policy.
    public func attachGroupPolicy(_ group: String, policy: String) async throws {
        try await callEmpty("POST", Self.path("/iam/groups/{name}/policies", group), [], ["policy": policy])
    }

    /// Detach a policy.
    public func detachGroupPolicy(_ group: String, _ policy: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/groups/{name}/policies/{policy}", group, policy), [], nil)
    }

    /// List policies.
    @discardableResult
    public func listPolicies() async throws -> JSONValue {
        try await call("GET", "/iam/policies", [], nil)
    }

    /// Create or change a policy.
    public func putPolicy(name: String, document: String) async throws {
        try await callEmpty("POST", "/iam/policies", [], ["name": name, "document": document])
    }

    /// A policy with its versions.
    @discardableResult
    public func getPolicy(_ policy: String) async throws -> JSONValue {
        try await call("GET", Self.path("/iam/policies/{name}", policy), [], nil)
    }

    /// Delete a policy.
    public func deletePolicy(_ policy: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/policies/{name}", policy), [], nil)
    }

    /// Check a document without saving.
    @discardableResult
    public func checkPolicy(document: String) async throws -> CheckPolicyResult {
        try await call("POST", "/iam/policy-check", [], ["document": document])
    }

    /// Known actions, conditions and operators.
    @discardableResult
    public func getPolicyCatalogue() async throws -> JSONValue {
        try await call("GET", "/iam/policy-catalogue", [], nil)
    }

    /// Would this request be allowed?.
    @discardableResult
    public func simulate(user: String, action: String, resource: String, context: [String: [String]]? = nil) async throws -> SimulateResult {
        try await call("POST", "/iam/simulate", [], ["user": user, "action": action, "resource": resource, "context": context])
    }

    /// List providers.
    @discardableResult
    public func listIdentityProviders() async throws -> JSONValue {
        try await call("GET", "/iam/identity-providers", [], nil)
    }

    /// Add a provider.
    public func createIdentityProvider(displayName: String, enabled: Bool, issuer: String, clientId: String, scopes: [String], usernameClaim: String, createUsers: Bool, id: String? = nil, clientSecret: String? = nil, groupsClaim: String? = nil, groupMappings: [String: [String]]? = nil, defaultGroups: [String]? = nil, removeClientSecret: Bool? = nil) async throws {
        try await callEmpty("POST", "/iam/identity-providers", [], ["display_name": displayName, "enabled": enabled, "issuer": issuer, "client_id": clientId, "scopes": scopes, "username_claim": usernameClaim, "create_users": createUsers, "id": id, "client_secret": clientSecret, "groups_claim": groupsClaim, "group_mappings": groupMappings, "default_groups": defaultGroups, "remove_client_secret": removeClientSecret])
    }

    /// A provider.
    @discardableResult
    public func getIdentityProvider(_ provider: String) async throws -> Provider {
        try await call("GET", Self.path("/iam/identity-providers/{id}", provider), [], nil)
    }

    /// Change a provider.
    public func putIdentityProvider(_ provider: String, displayName: String, enabled: Bool, issuer: String, clientId: String, scopes: [String], usernameClaim: String, createUsers: Bool, id: String? = nil, clientSecret: String? = nil, groupsClaim: String? = nil, groupMappings: [String: [String]]? = nil, defaultGroups: [String]? = nil, removeClientSecret: Bool? = nil) async throws {
        try await callEmpty("PUT", Self.path("/iam/identity-providers/{id}", provider), [], ["display_name": displayName, "enabled": enabled, "issuer": issuer, "client_id": clientId, "scopes": scopes, "username_claim": usernameClaim, "create_users": createUsers, "id": id, "client_secret": clientSecret, "groups_claim": groupsClaim, "group_mappings": groupMappings, "default_groups": defaultGroups, "remove_client_secret": removeClientSecret])
    }

    /// Remove a provider.
    public func deleteIdentityProvider(_ provider: String) async throws {
        try await callEmpty("DELETE", Self.path("/iam/identity-providers/{id}", provider), [], nil)
    }

    /// Read a provider's configuration.
    public func testIdentityProvider(issuer: String) async throws {
        try await callEmpty("POST", "/iam/identity-provider-test", [], ["issuer": issuer])
    }

    /// Findings for the security center.
    @discardableResult
    public func getSecurityOverview() async throws -> JSONValue {
        try await call("GET", "/security/overview", [], nil)
    }

    /// Every access key.
    @discardableResult
    public func listAllKeys() async throws -> ListAllKeysResult {
        try await call("GET", "/security/keys", [], nil)
    }

    /// Every open session.
    @discardableResult
    public func listAllSessions() async throws -> JSONValue {
        try await call("GET", "/security/sessions", [], nil)
    }

    /// Version and disks of this node.
    @discardableResult
    public func getSystemInfo() async throws -> JSONValue {
        try await call("GET", "/system/info", [], nil)
    }

    /// Nodes, disks and repairs.
    @discardableResult
    public func getCluster() async throws -> Cluster {
        try await call("GET", "/cluster", [], nil)
    }

    /// Declare a missing disk lost.
    public func declareDiskLost(diskId: String) async throws {
        try await callEmpty("POST", "/cluster/lost-disks", [], ["disk_id": diskId])
    }

    /// Remove a stopped node.
    public func removeNode(_ node: String) async throws {
        try await callEmpty("DELETE", Self.path("/cluster/nodes/{id}", node), [], nil)
    }

    /// Check all stored data now.
    public func checkDisks() async throws {
        try await callEmpty("POST", "/cluster/scrub", [], nil)
    }

    /// Start or stop moving data to disks and nodes that were added.
    public func rebalance(running: Bool) async throws {
        try await callEmpty("POST", "/cluster/rebalance", [], ["running": running])
    }
}
