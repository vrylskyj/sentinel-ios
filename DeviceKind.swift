import Foundation

enum DeviceKind: String {
    case lock, camera, motion, smoke, bulb, plug, thermostat, speaker, tv, computer, router, generic

    /// SF Symbol name (native equivalent of the web's lucide icons).
    var symbol: String {
        switch self {
        case .lock: return "lock.fill"
        case .camera: return "video.fill"
        case .motion: return "sensor.fill"
        case .smoke: return "smoke.fill"
        case .bulb: return "lightbulb.fill"
        case .plug: return "powerplug.fill"
        case .thermostat: return "thermometer.medium"
        case .speaker: return "hifispeaker.fill"
        case .tv: return "tv.fill"
        case .computer: return "laptopcomputer"
        case .router: return "wifi.router.fill"
        case .generic: return "cpu.fill"
        }
    }

    var labelKey: String { "kind.\(rawValue)" }
}

private let rules: [(DeviceKind, [String])] = [
    (.lock, ["lock", "deadbolt", "door"]),
    (.camera, ["cam", "hikvision", "reolink", "dahua", "wyze", "doorbell"]),
    (.motion, ["motion", "pir", "presence", "occupancy", "sensor"]),
    (.smoke, ["smoke", "co2", "carbon", "fire", "alarm"]),
    (.bulb, ["bulb", "light", "lamp", "hue", "lifx", "yeelight"]),
    (.plug, ["plug", "socket", "outlet", "tuya", "smartplug"]),
    (.thermostat, ["thermo", "nest", "ecobee", "climate", "hvac"]),
    (.speaker, ["echo", "alexa", "sonos", "homepod", "speaker", "audio"]),
    (.tv, ["tv", "roku", "chromecast", "firetv", "appletv", "bravia"]),
    (.computer, ["macbook", "iphone", "ipad", "android", "laptop", "desktop", "phone", "tablet"]),
    (.router, ["router", "gateway", "modem", "unifi", "eero"]),
]

func deviceKind(_ d: Device) -> DeviceKind {
    let hay = [d.deviceType, d.hostname, d.vendor].compactMap { $0 }.joined(separator: " ").lowercased()
    for (kind, keys) in rules where keys.contains(where: { hay.contains($0) }) { return kind }
    return .generic
}
