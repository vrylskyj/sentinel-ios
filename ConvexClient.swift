import Foundation

struct ConvexError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// Minimal Convex HTTP API client (query / mutation / action).
/// Docs: POST {url}/api/{query|mutation|action} with {path, args, format:"json"}.
final class ConvexClient {
    let baseURL: URL
    var authToken: String?

    init(baseURL: URL) { self.baseURL = baseURL }

    func query<T: Decodable>(_ path: String, _ args: [String: Any] = [:], as: T.Type) async throws -> T {
        try decode(await callRaw("query", path, args))
    }

    @discardableResult
    func mutation(_ path: String, _ args: [String: Any] = [:]) async throws -> Any? {
        try await callRaw("mutation", path, args)
    }

    @discardableResult
    func action(_ path: String, _ args: [String: Any] = [:]) async throws -> Any? {
        try await callRaw("action", path, args)
    }

    // MARK: - internals

    private func decode<T: Decodable>(_ value: Any?) throws -> T {
        // Convex returns null for empty; default to empty container when possible.
        let obj = value ?? (T.self == [Any].self ? [] : NSNull())
        let data = try JSONSerialization.data(withJSONObject: obj)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func callRaw(_ kind: String, _ path: String, _ args: [String: Any]) async throws -> Any? {
        var req = URLRequest(url: baseURL.appendingPathComponent("api/\(kind)"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let t = authToken { req.setValue("Bearer \(t)", forHTTPHeaderField: "Authorization") }
        req.httpBody = try JSONSerialization.data(
            withJSONObject: ["path": path, "args": args, "format": "json"])

        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, http.statusCode == 401 {
            throw ConvexError(message: "unauthenticated")
        }
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        if (json["status"] as? String) == "success" { return json["value"] }
        throw ConvexError(message: (json["errorMessage"] as? String) ?? "Request failed")
    }
}
