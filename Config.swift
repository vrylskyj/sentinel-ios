import Foundation

enum Config {
    /// Your Convex deployment URL — the CONVEX_URL (…convex.cloud) value from
    /// cloud/.env.local. Replace with your own deployment.
    static let convexURL = URL(string: "https://kindred-sparrow-138.eu-west-1.convex.cloud")!

    /// How often to re-poll the backend for fresh data (Convex HTTP API is not
    /// reactive, so we poll for a "live" feel).
    static let pollInterval: TimeInterval = 4
}
