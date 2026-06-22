import Foundation

private let known: Set<String> = [
    "9000001", "9000002", "9000003", "9000004", "9000005", "9000006",
    "9000007", "9000008", "dns-0001", "dns-0002", "heur-new-device", "ai-anomaly",
]

/// i18n keys for an incident's friendly title + advice.
func alertKeys(ruleId: String, severity: String) -> (title: String, advice: String) {
    let base = known.contains(ruleId) ? "alert.\(ruleId)" : "alert.fb.\(severity)"
    return ("\(base).title", "\(base).advice")
}

/// i18n key + tone for a severity badge.
func severityInfo(_ sev: String) -> (key: String, tone: String) {
    switch sev {
    case "CRITICAL": return ("sev.alert", "alert")
    case "HIGH": return ("sev.attention", "attention")
    default: return ("sev.info", "info")
    }
}
