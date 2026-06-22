import SwiftUI

private struct Node: Identifiable {
    let device: Device
    let pos: CGPoint
    let state: String   // trusted | new | known | threat
    var id: String { device.id }
}

struct NetworkMapView: View {
    let hub: Hub
    let devices: [Device]
    let threatMacs: Set<String>
    let online: Bool
    var onSelect: (Device) -> Void

    @EnvironmentObject var loc: Localizer

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let nodes = layout(in: size, center: center)

            ZStack {
                // soft radar backdrop + faint rings
                Canvas { ctx, _ in
                    let minSide = min(size.width, size.height)
                    let glow = Path(ellipseIn: CGRect(x: center.x - 52, y: center.y - 52, width: 104, height: 104))
                    ctx.fill(glow, with: .radialGradient(
                        Gradient(colors: [Color.safe.opacity(online ? 0.12 : 0.05), .clear]),
                        center: center, startRadius: 0, endRadius: 52))
                    for f in [0.5, 0.85] {
                        let rx = minSide * f / 2, ry = rx * 0.78
                        let rect = CGRect(x: center.x - rx, y: center.y - ry, width: rx * 2, height: ry * 2)
                        ctx.stroke(Path(ellipseIn: rect), with: .color(Color.gray.opacity(0.10)), lineWidth: 1)
                    }
                    for n in nodes {
                        var p = Path(); p.move(to: center); p.addLine(to: n.pos)
                        let threat = n.state == "threat"
                        ctx.stroke(p, with: .color(threat ? Color.alert.opacity(0.55) : Color.gray.opacity(0.22)),
                                   style: StrokeStyle(lineWidth: threat ? 2 : 1.2, dash: [3, 5]))
                    }
                }

                hubNode.position(center)

                ForEach(nodes) { n in
                    deviceNode(n)
                        .position(n.pos)
                        .onTapGesture { onSelect(n.device) }
                }

                if devices.isEmpty {
                    Text(loc.t("map.empty"))
                        .font(.subheadline).foregroundColor(.muted)
                        .multilineTextAlignment(.center).frame(width: 220)
                        .position(x: center.x, y: center.y + 110)
                }
            }
        }
    }

    // Hub: just the shield (identity already shown in the tiles), no overlapping text.
    private var hubNode: some View {
        ZStack {
            Circle().fill(Color.white)
                .overlay(Circle().stroke(online ? Color.safe : Color.muted.opacity(0.5), lineWidth: 3))
                .frame(width: 72, height: 72)
                .shadow(color: Color.safe.opacity(online ? 0.2 : 0), radius: 5)
            Image(systemName: online ? "checkmark.shield.fill" : "shield.slash.fill")
                .font(.title2).foregroundColor(online ? .safe : .muted)
        }
    }

    private func deviceNode(_ n: Node) -> some View {
        let color = stateColor(n.state)
        return VStack(spacing: 6) {
            ZStack {
                Circle().fill(Color.white)
                    .overlay(Circle().stroke(color, lineWidth: 3))
                    .frame(width: 52, height: 52)
                    .shadow(color: .black.opacity(0.10), radius: 5, y: 2)
                Image(systemName: deviceKind(n.device).symbol)
                    .foregroundColor(color).font(.system(size: 21))
                if n.state == "threat" {
                    Circle().fill(Color.alert).frame(width: 16, height: 16)
                        .overlay(Image(systemName: "exclamationmark").font(.system(size: 9, weight: .bold)).foregroundColor(.white))
                        .offset(x: 19, y: -19)
                }
            }
            // legible label chip (white bg so it reads over rings/links)
            VStack(spacing: 0) {
                Text(shorten(n.device.label)).font(.caption2).fontWeight(.semibold).foregroundColor(.ink)
                if let ip = n.device.ipAddress {
                    Text(ip).font(.system(size: 9)).foregroundColor(.muted)
                }
            }
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(Color.white).shadow(color: .black.opacity(0.06), radius: 3, y: 1))
        }
        .frame(width: 110)
        .contentShape(Rectangle())
    }

    private func stateColor(_ s: String) -> Color {
        switch s {
        case "threat": return .alert
        case "trusted": return .safe
        case "new": return .attention
        default: return Color.muted.opacity(0.5)
        }
    }

    private func shorten(_ s: String) -> String { s.count > 16 ? String(s.prefix(15)) + "…" : s }

    private func layout(in size: CGSize, center: CGPoint) -> [Node] {
        let n = devices.count
        let minSide = min(size.width, size.height)
        // Half-step offset so small counts straddle the sides (avoids a node
        // sitting directly above/below the hub).
        return devices.enumerated().map { (i, d) in
            let twoRing = n > 8
            let ring = twoRing && i % 2 == 1 ? 1 : 0
            let ringCount = twoRing ? (ring == 0 ? Int(ceil(Double(n) / 2)) : n / 2) : n
            let ringIndex = twoRing ? i / 2 : i
            let radius = minSide / 2 * (ring == 1 ? 0.46 : 0.82)
            let step = (.pi * 2) / Double(max(1, ringCount))
            let a = -.pi / 2 + step * (Double(ringIndex) + (ringCount % 2 == 0 ? 0.5 : 0))
            let pos = CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius * 0.78)
            let state = threatMacs.contains(d.macAddress) ? "threat"
                : (d.trusted ?? false) ? "trusted"
                : (d.isNew ?? false) ? "new" : "known"
            return Node(device: d, pos: pos, state: state)
        }
    }
}
