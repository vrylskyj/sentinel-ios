import SwiftUI

struct SignInView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var loc: Localizer

    @State private var email = ""
    @State private var password = ""
    @State private var signUp = false
    @State private var busy = false
    @State private var errorMsg: String?

    var body: some View {
        ZStack {
            Color.bgTop.ignoresSafeArea()
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    Image("Logo").resizable().frame(width: 40, height: 40)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    Text("Sentinel").font(.largeTitle).bold()
                }
                Text(loc.t("signin.welcome"))
                    .foregroundColor(.muted).multilineTextAlignment(.center)

                VStack(spacing: 10) {
                    TextField(loc.t("signin.email"), text: $email)
                        .textContentType(.emailAddress).keyboardType(.emailAddress)
                        .autocapitalization(.none).disableAutocorrection(true)
                        .padding(12).background(Color.card2).cornerRadius(11)
                    SecureField(loc.t("signin.password"), text: $password)
                        .padding(12).background(Color.card2).cornerRadius(11)
                    if let errorMsg { Text(errorMsg).foregroundColor(.alert).font(.footnote) }
                    Button(action: submit) {
                        Text(busy ? "…" : loc.t(signUp ? "signin.create" : "signin.signIn"))
                            .frame(maxWidth: .infinity).padding(12)
                            .background(Color.safe).foregroundColor(.white).cornerRadius(11).bold()
                    }.disabled(busy)
                }

                Button(loc.t(signUp ? "signin.toSignIn" : "signin.toCreate")) {
                    errorMsg = nil; signUp.toggle()
                }.foregroundColor(.safe).font(.subheadline)

                LangSwitch().padding(.top, 8)
            }
            .padding(24)
            .cardStyle(8)
            .padding(24)
        }
    }

    private func submit() {
        busy = true; errorMsg = nil
        Task {
            do { try await auth.signIn(email: email, password: password, signUp: signUp) }
            catch { errorMsg = loc.t("signin.error") }
            busy = false
        }
    }
}

struct LangSwitch: View {
    @EnvironmentObject var loc: Localizer
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Lang.allCases, id: \.self) { l in
                Button(l.label) { loc.lang = l }
                    .font(.subheadline).fontWeight(.semibold)
                    .padding(.vertical, 7).padding(.horizontal, 14)
                    .background(loc.lang == l ? Color.card : Color.clear)
                    .foregroundColor(loc.lang == l ? .ink : .muted)
                    .cornerRadius(8)
            }
        }
        .padding(4).background(Color.card2).cornerRadius(11)
    }
}
