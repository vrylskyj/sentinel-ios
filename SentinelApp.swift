import SwiftUI

@main
struct SentinelApp: App {
    @StateObject private var auth: AuthManager
    @StateObject private var model: AppModel
    @StateObject private var loc = Localizer()

    init() {
        // One shared client so the auth token also authorizes data queries.
        let client = ConvexClient(baseURL: Config.convexURL)
        _auth = StateObject(wrappedValue: AuthManager(client: client))
        _model = StateObject(wrappedValue: AppModel(client: client))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
                .environmentObject(model)
                .environmentObject(loc)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var auth: AuthManager
    var body: some View {
        Group {
            if auth.isSignedIn { HomeView() } else { SignInView() }
        }
        .tint(.safe)
        .preferredColorScheme(.light)   // app is a light-themed design
        .foregroundStyle(Color.ink)     // default text color on light cards
    }
}
