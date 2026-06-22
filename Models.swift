import Foundation

struct Hub: Codable, Identifiable, Hashable {
    let _id: String
    let hubId: String
    let name: String
    let lastSeenAt: Double?
    let agentVersion: String?
    let currentRuleVersion: Int?
    let notifyEmail: String?
    let notifyOnCritical: Bool?
    let wifiSsid: String?
    let wifiPassword: String?
    let onboarded: Bool?

    var id: String { _id }
    var online: Bool {
        guard let ls = lastSeenAt else { return false }
        return Date().timeIntervalSince1970 * 1000 - ls < 15 * 60 * 1000
    }
}

struct Device: Codable, Identifiable, Hashable {
    let _id: String
    let hubId: String
    let macAddress: String
    let displayName: String?
    let ipAddress: String?
    let hostname: String?
    let vendor: String?
    let deviceType: String?
    let firstSeenAt: Double?
    let lastSeenAt: Double?
    let trusted: Bool?
    let isNew: Bool?
    let blocked: Bool?

    var id: String { _id }
    var label: String { displayName ?? hostname ?? vendor ?? macAddress }
}

struct Incident: Codable, Identifiable, Hashable {
    let _id: String
    let hubId: String
    let timestamp: String
    let ruleId: String
    let severity: String
    let description: String?
    let srcIp: String?
    let dstIp: String?
    let deviceMac: String?
    let actionsTaken: [String]
    let acknowledged: Bool?

    var id: String { _id }
}

struct CurrentUser: Codable {
    let email: String?
    let name: String?
}
