import SwiftUI

struct GitHubSettings: View {
    @ViewState private var token = ""
    @ViewState private var saved = Token.exists
    @ViewState private var tokenError = ""
    @ViewState private var removing = false
    @ViewState private var account: Account?
    @ViewState private var accountError = ""
    @AppStorage("accountRevision") private var revision = ""

    private var tokenTitle: String {
        if saved { return "Replace token" }
        return "Connect to GitHub"
    }

    private var saveLabel: String {
        if saved { return "Replace" }
        return "Save"
    }

    var body: some View {
        Group {
            if saved {
                accountCard
            }

            tokenForm
        }
        .task(id: revision) { await load() }
        .onDisappear { token = "" }
    }

    private var accountCard: some View {
        SettingsGroup(title: "Account") {
            HStack(spacing: Space.m) {
                if let user = account?.user {
                    Avatar(handle: user.login, size: 40, picture: user.avatar_url)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: user.name ?? user.login).font(.geist(.title, .semibold))
                        Text(verbatim: "@" + user.login)
                            .font(.label)
                            .foregroundStyle(Color.muted)
                    }
                } else if accountError.isEmpty {
                    ProgressView().controlSize(.small)
                    Text("Asking GitHub…").foregroundStyle(Color.muted)
                } else {
                    Symbol("cancel", 24).foregroundStyle(Color.coral)
                    Text(verbatim: accountError)
                        .foregroundStyle(Color.coral)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
                if account != nil { Tag("Connected", .mint) }
                Button("Remove") { removing = true }.buttonStyle(StudioButton())
                    .alert("Remove the GitHub token from Keychain?", isPresented: $removing) {
                        Button("Cancel", role: .cancel) {}
                        Button("Remove", role: .destructive) { store(nil) }
                    }
            }
            .padding(Space.l)
            .edge(.bottom, .rowLine)
            if let account { access(account) }
        }
    }

    private var tokenForm: some View {
        SettingsGroup(title: tokenTitle) {
            VStack(alignment: .leading, spacing: Space.m) {
                HStack(spacing: Space.s) {
                    SecureField(
                        "Personal access token",
                        text: $token,
                        prompt: Text("ghp_… or github_pat_…").foregroundStyle(Color.muted)
                    )
                    .textFieldStyle(.plain)
                    .font(.metadata)
                    .onSubmit(saveToken)
                    .inputChrome()
                    Button(saveLabel, action: saveToken).buttonStyle(StudioButton(primary: true))
                        .disabled(token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if !tokenError.isEmpty { Text(tokenError).font(.label).foregroundStyle(Color.coral) }
                Text(
                    "Potoo needs the repo and read:org scopes. The token stays in your Mac's Keychain and goes only to GitHub."
                )
                .font(.label)
                .foregroundStyle(Color.muted)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                Link(
                    "Create a token on GitHub ↗",
                    destination: URL(
                        string:
                            "https://github.com/settings/tokens/new?scopes=repo,read:org&description=Potoo%20for%20Mac"
                    )!
                )
                .font(.label)
                .foregroundStyle(Color.link)
            }.padding(Space.l)
        }
    }

    @ViewBuilder private func access(_ account: Account) -> some View {
        SettingsRow(title: "Access", detail: accessDetail(account)) {
            HStack(spacing: Space.s) {
                if account.scopes == nil {
                    Tag("Fine-grained")
                } else {
                    ForEach(["repo", "read:org"], id: \.self) { scope in
                        if account.allows(scope) { Tag(scope, .mint) } else { Tag(scope + " missing", .coral) }
                    }
                }
            }
        }

        SettingsRow(title: "Expires", detail: "GitHub stops accepting the token after this day") {
            if let expires = account.expires {
                Text(expires.formatted(date: .abbreviated, time: .omitted)).foregroundStyle(expiryColor(expires))
            } else {
                Text("No date given").foregroundStyle(Color.muted)
            }
        }

        if let remaining = account.remaining, let limit = account.limit {
            SettingsRow(title: "Requests left this hour", detail: "GitHub's limit for this account") {
                Text("\(remaining.formatted()) of \(limit.formatted())").monospacedDigit()
            }
        }
    }

    private func accessDetail(_ account: Account) -> String {
        if account.scopes == nil { return "Fine-grained tokens don't list what they allow" }
        return "What Potoo needs from this token"
    }

    private func expiryColor(_ expires: Date) -> Color {
        let twoWeeks: TimeInterval = 14 * 86400
        if expires.timeIntervalSinceNow < twoWeeks { return .amber }
        return .text
    }

    private func load() async {
        account = nil
        accountError = ""
        guard saved else { return }
        do {
            let value = try await GitHub.account()
            if !Task.isCancelled { account = value }
        } catch {
            if !Task.isCancelled { accountError = error.localizedDescription }
        }
    }

    private func saveToken() {
        let value = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty { store(value) }
    }

    private func store(_ value: String?) {
        do {
            try Token.save(value)
            saved = value != nil
            token = ""
            tokenError = ""
            revision = UUID().uuidString
        } catch { tokenError = error.localizedDescription }
    }
}
