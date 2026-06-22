import SwiftUI

struct HomeView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer

    @State private var selectedDevice: Device?
    @State private var showSettings = false

    var body: some View {
        Group {
            if let hub = model.selectedHub, !(hub.onboarded ?? false) {
                OnboardingView(hub: hub)
            } else {
                dashboard
            }
        }
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }

    private var dashboard: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if !model.unowned.isEmpty { claimBanner }
                    if let hub = model.selectedHub {
                        HeroView(hub: hub)
                        SummaryGrid(hub: hub)
                        NetworkCard(selected: $selectedDevice)
                        LegendCard()
                        ActivityCard(hub: hub)
                    } else if model.loaded {
                        Text(loc.t("console.noHub")).foregroundColor(.muted)
                            .multilineTextAlignment(.center).padding().cardStyle()
                    } else {
                        ProgressView().padding(40)
                    }
                }
                .padding(16)
            }
            .background(Color.bgTop.ignoresSafeArea())
            .refreshable { await model.refresh() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if model.hubs.count > 1, let cur = model.selectedHub {
                        Menu {
                            ForEach(model.hubs) { h in
                                Button { model.select(hubId: h.hubId) } label: {
                                    Label(h.name, systemImage: h.hubId == cur.hubId ? "checkmark" : "")
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Circle().fill(cur.online ? Color.safe : Color.muted).frame(width: 7, height: 7)
                                Text(cur.name).font(.subheadline).bold().foregroundColor(.ink)
                                Image(systemName: "chevron.down").font(.caption2).foregroundColor(.muted)
                            }
                        }
                    } else if let cur = model.selectedHub {
                        HStack(spacing: 5) {
                            Circle().fill(cur.online ? Color.safe : Color.muted).frame(width: 7, height: 7)
                            Text(cur.name).font(.subheadline).bold().foregroundColor(.ink)
                        }
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                    Button { stopAndSignOut() } label: { Image(systemName: "rectangle.portrait.and.arrow.right") }
                }
            }
            .sheet(item: $selectedDevice) { d in DeviceDetailView(device: d) }
            .sheet(isPresented: $showSettings) {
                if let hub = model.selectedHub { SettingsView(hub: hub) }
            }
        }
    }

    private var claimBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc.t("claim.found", ["n": model.unowned.count])).font(.subheadline)
            ForEach(model.unowned) { h in
                Button(loc.t("action.connect", ["name": h.name])) { model.claim(h.hubId) }
                    .font(.subheadline).fontWeight(.semibold).foregroundColor(.safe)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14).background(Color.attentionBg)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.attention.opacity(0.4)))
        .cornerRadius(14)
    }

    private func stopAndSignOut() { model.stop(); auth.signOut() }
}

// MARK: - Hero

private struct HeroView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer
    let hub: Hub

    var body: some View {
        let tone = heroTone
        return HStack(spacing: 14) {
            Image(systemName: tone.symbol)
                .font(.title).foregroundColor(.white)
                .frame(width: 54, height: 54).background(tone.color).cornerRadius(16)
            VStack(alignment: .leading, spacing: 3) {
                Text(tone.title).font(.title3).bold()
                Text(tone.sub).font(.subheadline).foregroundColor(.muted)
            }
            Spacer()
        }
        .padding(16)
        .background(tone.color.opacity(0.12))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(tone.color.opacity(0.3)))
        .cornerRadius(20)
    }

    private var heroTone: (symbol: String, color: Color, title: String, sub: String) {
        if !hub.online { return ("exclamationmark.triangle.fill", .attention, loc.t("hero.offline.title"), loc.t("hero.offline.sub")) }
        if model.threatCount > 0 { return ("exclamationmark.shield.fill", .alert, loc.tn("hero.alert.title", model.threatCount), loc.t("hero.alert.sub")) }
        if model.newCount > 0 { return ("exclamationmark.triangle.fill", .attention, loc.tn("hero.new.title", model.newCount), loc.t("hero.new.sub")) }
        return ("checkmark.shield.fill", .safe, loc.t("hero.safe.title"), loc.t("hero.safe.sub"))
    }
}

// MARK: - Summary

private struct SummaryGrid: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer
    let hub: Hub

    var body: some View {
        let cols = [GridItem(.flexible()), GridItem(.flexible())]
        return LazyVGrid(columns: cols, spacing: 12) {
            tile(hub.online ? "wifi" : "wifi.slash", hub.online ? .safe : .attention,
                 loc.t(hub.online ? "sum.protected" : "sum.offline"), loc.t("sum.status"))
            tile("point.3.connected.trianglepath.dotted", .info, "\(model.devices.count)", loc.t("sum.devices"))
            tile("bell.fill", model.threatCount > 0 ? .alert : .safe, "\(model.threatCount)", loc.t("sum.needAttention"))
            tile("list.bullet.rectangle", .info, "\(model.incidents.count)", loc.t("sum.recentAlerts"))
        }
    }

    private func tile(_ symbol: String, _ color: Color, _ value: String, _ label: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundColor(color)
                .frame(width: 40, height: 40).background(color.opacity(0.14)).cornerRadius(12)
            VStack(alignment: .leading, spacing: 2) {
                Text(value).font(.title3).bold()
                Text(label).font(.caption).foregroundColor(.muted)
            }
            Spacer()
        }.cardStyle(14)
    }
}

// MARK: - Network card

private struct NetworkCard: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer
    @Binding var selected: Device?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loc.t("map.title")).font(.headline)
            NetworkMapView(hub: model.selectedHub!, devices: model.devices,
                           threatMacs: model.threatMacs, online: model.selectedHub!.online) { d in
                selected = d
            }
            .frame(height: max(260, min(380, CGFloat(120 + model.devices.count * 26))))
        }.cardStyle()
    }
}

// MARK: - Legend

private struct LegendCard: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            row(.safe, loc.t("legend.safe"), nil)
            row(.attention, loc.t("legend.new"), model.newCount)
            row(.alert, loc.t("legend.attention"), model.threatCount)
        }.frame(maxWidth: .infinity, alignment: .leading).cardStyle()
    }
    private func row(_ c: Color, _ text: String, _ n: Int?) -> some View {
        HStack(spacing: 10) {
            Circle().stroke(c, lineWidth: 3).frame(width: 15, height: 15)
            Text(text + (n != nil && n! > 0 ? " (\(n!))" : "")).font(.subheadline)
            Spacer()
        }
    }
}

// MARK: - Activity

private struct ActivityCard: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer
    let hub: Hub

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(loc.t("log.title")).font(.headline)
                Spacer()
                let unread = model.incidents.filter { !($0.acknowledged ?? false) }.count
                if unread > 0 {
                    Button { model.acknowledgeAll(hub.hubId) } label: {
                        Label("\(loc.t("action.markAllRead")) (\(unread))", systemImage: "checkmark.circle")
                            .font(.caption).fontWeight(.semibold)
                    }.foregroundColor(.safe)
                }
            }.padding(.bottom, 8)

            if model.incidents.isEmpty {
                Text(loc.t("log.empty")).foregroundColor(.muted).font(.subheadline).padding(.vertical, 8)
            } else {
                ForEach(model.incidents) { i in
                    IncidentRow(incident: i)
                    if i.id != model.incidents.last?.id { Divider() }
                }
            }
        }.cardStyle()
    }
}

struct IncidentRow: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer
    let incident: Incident

    var body: some View {
        let keys = alertKeys(ruleId: incident.ruleId, severity: incident.severity)
        let sev = severityInfo(incident.severity)
        return HStack(alignment: .top, spacing: 10) {
            Circle().fill(severityColor(incident.severity)).frame(width: 9, height: 9).padding(.top, 6)
            VStack(alignment: .leading, spacing: 3) {
                Text(loc.t(keys.title)).font(.subheadline).fontWeight(.semibold)
                HStack(spacing: 6) {
                    Text(loc.t(sev.key)).font(.caption2).fontWeight(.bold)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(severityColor(incident.severity).opacity(0.15))
                        .foregroundColor(severityColor(incident.severity)).cornerRadius(6)
                    if let ip = incident.srcIp { Text(loc.t("log.from", ["ip": ip])).font(.caption).foregroundColor(.muted) }
                }
            }
            Spacer()
            if !(incident.acknowledged ?? false) {
                Button { model.acknowledge(incident) } label: { Image(systemName: "checkmark") }
                    .foregroundColor(.muted)
            }
        }
        .padding(.vertical, 8)
        .opacity((incident.acknowledged ?? false) ? 0.5 : 1)
    }
}
