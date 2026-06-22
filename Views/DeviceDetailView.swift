import SwiftUI

struct DeviceDetailView: View {
    let device: Device
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var loc: Localizer
    @Environment(\.dismiss) private var dismiss

    @State private var editingName = false
    @State private var draft = ""

    private var dev: Device { model.devices.first { $0.id == device.id } ?? device }

    var body: some View {
        let kind = deviceKind(dev)
        let mine = model.incidents(for: dev)
        let worst = mine.max { rank($0.severity) < rank($1.severity) }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header(kind)
                    if let w = worst {
                        let keys = alertKeys(ruleId: w.ruleId, severity: w.severity)
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "lightbulb.fill").foregroundColor(.info)
                            Text(loc.t(keys.advice)).font(.subheadline)
                        }
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.infoBg).cornerRadius(12)
                    }
                    infoCard
                    activityCard(mine)
                }
                .padding(16)
            }
            .background(Color.bgTop.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(loc.t("action.close")) { dismiss() } } }
        }
    }

    private func header(_ kind: DeviceKind) -> some View {
        let state = stateOf(dev)
        return HStack(spacing: 14) {
            Image(systemName: kind.symbol).font(.title)
                .foregroundColor(stateColor(state))
                .frame(width: 64, height: 64)
                .background(stateColor(state).opacity(0.14)).cornerRadius(18)
            VStack(alignment: .leading, spacing: 4) {
                if editingName {
                    HStack {
                        TextField(loc.t("detail.renamePlaceholder"), text: $draft)
                            .textFieldStyle(.roundedBorder)
                        Button { model.renameDevice(dev, draft); editingName = false } label: { Image(systemName: "checkmark") }
                    }
                } else {
                    HStack(spacing: 6) {
                        Text(dev.label).font(.title2).bold()
                        Button { draft = dev.displayName ?? ""; editingName = true } label: { Image(systemName: "pencil") }
                            .foregroundColor(.muted)
                    }
                }
                HStack(spacing: 6) {
                    Text(loc.t(kind.labelKey)).font(.caption).foregroundColor(.muted)
                    if dev.isNew ?? false { chip(loc.t("detail.new"), .attention) }
                    if dev.blocked ?? false { chip(loc.t("detail.blocked"), .alert) }
                    chip(loc.t((dev.trusted ?? false) ? "detail.trusted" : "detail.untrusted"),
                         (dev.trusted ?? false) ? .safe : .muted)
                }
            }
            Spacer()
        }
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            infoRow(loc.t("detail.mac"), dev.macAddress, mono: true)
            infoRow(loc.t("detail.ip"), dev.ipAddress ?? "—", mono: true)
            infoRow(loc.t("detail.vendor"), dev.vendor ?? "—")
            infoRow(loc.t("detail.firstSeen"), fmt(dev.firstSeenAt))
            infoRow(loc.t("detail.lastSeen"), fmt(dev.lastSeenAt))
            if !(dev.trusted ?? false) {
                Button { model.trust(dev) } label: {
                    Text(loc.t("action.markTrusted")).frame(maxWidth: .infinity).padding(10)
                        .background(Color.safe).foregroundColor(.white).cornerRadius(11).bold()
                }.padding(.top, 4)
            }
            let blocked = dev.blocked ?? false
            Button { model.setBlocked(dev, !blocked) } label: {
                Text(loc.t(blocked ? "action.unblock" : "action.block"))
                    .frame(maxWidth: .infinity).padding(10)
                    .background(blocked ? Color.card2 : Color.clear)
                    .foregroundColor(blocked ? .ink : .alert)
                    .overlay(RoundedRectangle(cornerRadius: 11)
                        .stroke(blocked ? Color.border : Color.alert, lineWidth: 1))
                    .cornerRadius(11).fontWeight(.semibold)
            }.padding(.top, 4)
        }.frame(maxWidth: .infinity, alignment: .leading).cardStyle()
    }

    private func activityCard(_ mine: [Incident]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(loc.t("detail.activity")) · \(mine.count)")
                .font(.caption).fontWeight(.bold).foregroundColor(.muted)
            if mine.isEmpty {
                Text(loc.t("detail.clean")).font(.subheadline).foregroundColor(.muted)
            } else {
                ForEach(mine) { i in IncidentRow(incident: i); if i.id != mine.last?.id { Divider() } }
            }
        }.frame(maxWidth: .infinity, alignment: .leading).cardStyle()
    }

    private func infoRow(_ k: String, _ v: String, mono: Bool = false) -> some View {
        HStack {
            Text(k).foregroundColor(.muted)
            Spacer()
            Text(v).font(.system(.subheadline, design: mono ? .monospaced : .default)).fontWeight(.medium)
        }.font(.subheadline)
    }

    private func chip(_ text: String, _ color: Color) -> some View {
        Text(text).font(.caption2).fontWeight(.bold)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(color.opacity(0.15)).foregroundColor(color).cornerRadius(999)
    }

    private func stateOf(_ d: Device) -> String {
        if model.threatMacs.contains(d.macAddress) { return "threat" }
        if d.trusted ?? false { return "trusted" }
        if d.isNew ?? false { return "new" }
        return "known"
    }
    private func stateColor(_ s: String) -> Color {
        switch s { case "threat": return .alert; case "trusted": return .safe; case "new": return .attention; default: return .muted }
    }
    private func rank(_ s: String) -> Int { s == "CRITICAL" ? 3 : s == "HIGH" ? 2 : 1 }
    private func fmt(_ ms: Double?) -> String {
        guard let ms else { return "—" }
        let d = Date(timeIntervalSince1970: ms / 1000)
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short
        return f.string(from: d)
    }
}
