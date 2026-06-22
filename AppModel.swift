import Foundation
import Combine

/// Loads + polls hubs, devices, incidents from Convex and exposes them to the UI.
@MainActor
final class AppModel: ObservableObject {
    @Published var hubs: [Hub] = []
    @Published var unowned: [Hub] = []
    @Published var selectedHubId: String?
    @Published var devices: [Device] = []
    @Published var incidents: [Incident] = []
    @Published var currentUser: CurrentUser?
    @Published var loaded = false
    @Published var errorMessage: String?

    let client: ConvexClient
    private var timer: Timer?

    init(client: ConvexClient) { self.client = client }

    var selectedHub: Hub? { hubs.first { $0.hubId == selectedHubId } ?? hubs.first }

    // MARK: counts

    var threatMacs: Set<String> {
        var s = Set<String>()
        for i in incidents {
            if let m = i.deviceMac { s.insert(m) }
            if let ip = i.srcIp, let d = devices.first(where: { $0.ipAddress == ip }) { s.insert(d.macAddress) }
        }
        return s
    }
    var threatCount: Int { devices.filter { threatMacs.contains($0.macAddress) }.count }
    var newCount: Int { devices.filter { ($0.isNew ?? false) && !($0.trusted ?? false) }.count }
    var criticalCount: Int { incidents.filter { $0.severity == "CRITICAL" }.count }

    func incidents(for device: Device) -> [Incident] {
        incidents.filter { i in
            i.deviceMac == device.macAddress || (device.ipAddress != nil && i.srcIp == device.ipAddress)
        }
    }

    // MARK: loading

    func start() {
        Task { await refresh() }
        timer = Timer.scheduledTimer(withTimeInterval: Config.pollInterval, repeats: true) { [weak self] _ in
            Task { await self?.refresh() }
        }
    }

    func stop() { timer?.invalidate(); timer = nil }

    func refresh() async {
        do {
            async let hubsR: [Hub] = client.query("hubs:list", as: [Hub].self)
            async let unownedR: [Hub] = client.query("hubs:listUnowned", as: [Hub].self)
            async let userR: CurrentUser? = try? client.query("users:currentUser", as: CurrentUser?.self)
            hubs = try await hubsR
            unowned = try await unownedR
            currentUser = await userR ?? nil
            if selectedHubId == nil { selectedHubId = hubs.first?.hubId }
            if let hid = selectedHub?.hubId {
                async let devR: [Device] = client.query("devices:listByHub", ["hubId": hid], as: [Device].self)
                async let incR: [Incident] = client.query("incidents:listByHub", ["hubId": hid, "limit": 100], as: [Incident].self)
                devices = try await devR
                incidents = try await incR
            } else {
                devices = []; incidents = []
            }
            errorMessage = nil
            loaded = true
        } catch {
            errorMessage = (error as? ConvexError)?.message ?? error.localizedDescription
        }
    }

    func select(hubId: String) { selectedHubId = hubId; devices = []; incidents = []; Task { await refresh() } }

    // MARK: mutations

    func claim(_ hubId: String) { run("hubs:claim", ["hubId": hubId]) }
    func renameHub(_ hubId: String, _ name: String) { run("hubs:rename", ["hubId": hubId, "name": name]) }
    func setNotifications(_ hubId: String, email: String, onCritical: Bool) {
        run("hubs:setNotifications", ["hubId": hubId, "notifyEmail": email, "notifyOnCritical": onCritical])
    }
    func setWifi(_ hubId: String, ssid: String, password: String) {
        run("hubs:setWifi", ["hubId": hubId, "ssid": ssid, "password": password])
    }
    func completeOnboarding(_ hubId: String, name: String, ssid: String, password: String) {
        run("hubs:completeOnboarding", ["hubId": hubId, "name": name, "ssid": ssid, "password": password])
    }
    func clearData(_ hubId: String) { run("hubs:clearData", ["hubId": hubId]) }
    func setAccountName(_ name: String) { run("users:setName", ["name": name]) }
    func seedDemo(_ hubId: String) { run("dev:seedDemo", ["hubId": hubId]) }
    func simulateAttack(_ hubId: String) { run("dev:simulateAttack", ["hubId": hubId]) }
    func changePassword(_ newPassword: String) async throws {
        _ = try await client.action("users:changePassword", ["newPassword": newPassword])
    }
    func trust(_ device: Device) { run("devices:markTrusted", ["deviceId": device._id, "trusted": true]) }
    func renameDevice(_ device: Device, _ name: String) { run("devices:setName", ["deviceId": device._id, "name": name]) }
    func setBlocked(_ device: Device, _ blocked: Bool) { run("devices:setBlocked", ["deviceId": device._id, "blocked": blocked]) }
    func acknowledge(_ incident: Incident) { run("incidents:acknowledge", ["incidentId": incident._id]) }
    func acknowledgeAll(_ hubId: String) { run("incidents:acknowledgeAll", ["hubId": hubId]) }

    private func run(_ path: String, _ args: [String: Any]) {
        Task {
            do { _ = try await client.mutation(path, args); await refresh() }
            catch { errorMessage = (error as? ConvexError)?.message ?? error.localizedDescription }
        }
    }
}
