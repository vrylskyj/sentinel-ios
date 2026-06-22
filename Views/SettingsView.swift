import SwiftUI

struct SettingsView: View {
    let hub: Hub
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer
    @Environment(\.dismiss) private var dismiss

    @State private var hubName: String
    @State private var ssid: String
    @State private var wifiPassword: String
    @State private var email: String
    @State private var onCritical: Bool
    @State private var displayName = ""
    @State private var newPassword = ""

    init(hub: Hub) {
        self.hub = hub
        _hubName = State(initialValue: hub.name)
        _ssid = State(initialValue: hub.wifiSsid ?? "Sentinel")
        _wifiPassword = State(initialValue: hub.wifiPassword ?? "")
        _email = State(initialValue: hub.notifyEmail ?? "")
        _onCritical = State(initialValue: hub.notifyOnCritical ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(loc.t("settings.account")) {
                    HStack {
                        Text(loc.t("settings.signedInAs")).foregroundColor(.muted)
                        Spacer(); Text(model.currentUser?.email ?? "…")
                    }
                    HStack {
                        TextField(loc.t("account.name"), text: $displayName).autocapitalization(.words)
                        Button(loc.t("account.update")) {
                            if !displayName.trimmingCharacters(in: .whitespaces).isEmpty { model.setAccountName(displayName) }
                        }.buttonStyle(.borderless).disabled(displayName.isEmpty)
                    }
                    HStack {
                        SecureField(loc.t("account.newPassword"), text: $newPassword)
                        Button(loc.t("account.changePassword")) {
                            let p = newPassword
                            Task { try? await model.changePassword(p); newPassword = "" }
                        }.buttonStyle(.borderless).disabled(newPassword.count < 8)
                    }
                }

                Section(loc.t("settings.language")) { LangSwitch() }

                Section(loc.t("settings.hub")) {
                    TextField(loc.t("settings.hubName"), text: $hubName)
                    HStack {
                        Text(loc.t("settings.hubId")).foregroundColor(.muted)
                        Spacer(); Text(hub.hubId).font(.system(.body, design: .monospaced)).foregroundColor(.muted)
                    }
                }

                Section(loc.t("settings.wifi")) {
                    TextField(loc.t("settings.wifiName"), text: $ssid).autocapitalization(.none)
                    TextField(loc.t("settings.wifiPassword"), text: $wifiPassword).autocapitalization(.none)
                }

                Section {
                    TextField(loc.t("settings.alertEmail"), text: $email)
                        .keyboardType(.emailAddress).autocapitalization(.none)
                    Toggle(loc.t("settings.emailToggle"), isOn: $onCritical)
                } header: { Text(loc.t("settings.notifications")) }
                  footer: { Text(loc.t("settings.emailHint")) }

                Section {
                    Button(role: .destructive) { model.clearData(hub.hubId) } label: {
                        Text(loc.t("settings.clearData"))
                    }
                } header: { Text(loc.t("settings.data")) }
                  footer: { Text(loc.t("settings.clearHint")) }

                Section {
                    Button(loc.t("dev.seed")) { model.seedDemo(hub.hubId) }
                    Button(loc.t("dev.simulate")) { model.simulateAttack(hub.hubId) }
                } header: { Text(loc.t("settings.developer")) }
                  footer: { Text(loc.t("dev.note")) }
            }
            .navigationTitle(loc.t("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button(loc.t("action.close")) { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { Button(loc.t("action.save")) { save() }.bold() }
            }
        }
    }

    private func save() {
        model.renameHub(hub.hubId, hubName)
        model.setWifi(hub.hubId, ssid: ssid, password: wifiPassword)
        model.setNotifications(hub.hubId, email: email, onCritical: onCritical)
        dismiss()
    }
}
