import Foundation

/// Convex Auth (Password provider) over the HTTP action API.
@MainActor
final class AuthManager: ObservableObject {
    @Published var token: String?

    private let client: ConvexClient
    private let store = UserDefaults.standard

    init(client: ConvexClient) {
        self.client = client
        self.token = store.string(forKey: "convexToken")
        client.authToken = token
    }

    var isSignedIn: Bool { token != nil }

    func signIn(email: String, password: String, signUp: Bool) async throws {
        let value = try await client.action("auth:signIn", [
            "provider": "password",
            "params": ["email": email, "password": password, "flow": signUp ? "signUp" : "signIn"],
        ])
        guard let dict = value as? [String: Any],
              let tokens = dict["tokens"] as? [String: Any],
              let tok = tokens["token"] as? String else {
            throw ConvexError(message: "Sign-in did not return a token")
        }
        token = tok
        client.authToken = tok
        store.set(tok, forKey: "convexToken")
        if let rt = tokens["refreshToken"] as? String { store.set(rt, forKey: "convexRefresh") }
    }

    func signOut() {
        token = nil
        client.authToken = nil
        store.removeObject(forKey: "convexToken")
        store.removeObject(forKey: "convexRefresh")
    }
}
