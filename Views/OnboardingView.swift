import SwiftUI

struct OnboardingView: View {
    let hub: Hub
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer

    @State private var name: String
    @State private var ssid: String
    @State private var password = ""

    init(hub: Hub) {
        self.hub = hub
        _name = State(initialValue: hub.name)
        _ssid = State(initialValue: hub.wifiSsid ?? "Sentinel")
    }

    private var valid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && !ssid.trimmingCharacters(in: .whitespaces).isEmpty
            && password.count >= 8
    }

    var body: some View {
        ZStack {
            Color.bgTop.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        Image("Logo").resizable().frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading) {
                            Text(loc.t("onboarding.title")).font(.title2).bold()
                            Text(loc.t("onboarding.welcome")).font(.subheadline).foregroundColor(.muted)
                        }
                    }

                    field(loc.t("onboarding.hubName"), text: $name, hint: loc.t("onboarding.hubNameHint"))

                    VStack(alignment: .leading, spacing: 12) {
                        Label(loc.t("settings.wifi"), systemImage: "wifi").font(.subheadline).bold()
                        field(loc.t("onboarding.wifiName"), text: $ssid, hint: nil)
                        field(loc.t("onboarding.wifiPassword"), text: $password, hint: loc.t("onboarding.wifiHint"))
                    }
                    .padding(14).background(Color.card2).cornerRadius(16)

                    Button {
                        model.completeOnboarding(hub.hubId, name: name, ssid: ssid, password: password)
                    } label: {
                        Text(loc.t("onboarding.finish")).frame(maxWidth: .infinity).padding(12)
                            .background(valid ? Color.safe : Color.muted).foregroundColor(.white)
                            .cornerRadius(12).bold()
                    }.disabled(!valid)
                }
                .padding(20)
                .cardStyle(8)
                .padding(16)
            }
        }
    }

    private func field(_ label: String, text: Binding<String>, hint: String?) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.subheadline).bold()
            TextField(label, text: text).textFieldStyle(.roundedBorder).autocapitalization(.none)
            if let hint { Text(hint).font(.caption).foregroundColor(.muted) }
        }
    }
}
