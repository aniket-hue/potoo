import SwiftUI

struct RequestBox: View {
    let pulls: [Pull]
    @Binding var groups: [ReviewerGroup]
    let suggestions: [String]
    @Binding var busy: Bool
    let close: () -> Void
    let finished: () -> Void
    @AppStorage("defaultReviewerGroup") private var defaultGroup = ""
    @ViewState private var members: Set<String> = []
    @ViewState private var people: Set<String> = []
    @ViewState private var find = ""
    @ViewState private var name = ""
    @ViewState private var naming = false
    @ViewState private var report: [(id: String, result: String)] = []
    @ViewState private var warning: String?

    private var handles: [String] {
        var options = members.union(people).union(suggestions).union(groups.flatMap(\.members))
        if let handle = validHandle(find) { options.insert(handle) }
        return options.filter { find.isEmpty || $0.localizedCaseInsensitiveContains(find) }.sorted()
    }

    private var shownGroups: [ReviewerGroup] {
        groups.filter { !$0.members.isEmpty && (find.isEmpty || $0.name.localizedCaseInsensitiveContains(find)) }
    }

    private var title: String {
        if pulls.count == 1 { return "Request review on \(pulls[0].repo) #\(pulls[0].number)" }
        return "Request review on \(pulls.count) pull requests"
    }

    private var action: String {
        if pulls.count == 1 { return "Request \(members.count)" }
        return "Request \(members.count) on \(pulls.count) PRs"
    }

    private func state(_ group: ReviewerGroup) -> Check {
        if group.members.isSubset(of: members) { return .on }
        if group.members.isDisjoint(with: members) { return .off }
        return .mixed
    }

    // The list grows with its rows and scrolls past 300pt, so a short list leaves no empty space.
    private var listHeight: CGFloat {
        let rows = shownGroups.count + min(handles.count, 80)
        return min(CGFloat(rows) * Size.control + 80, 340)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if busy || !report.isEmpty || !members.isEmpty || pulls.count > 1 {
                HStack(spacing: Space.xs) {
                    Text(title)
                        .font(.geist(.label, .medium))
                        .foregroundStyle(Color.text)
                        .lineLimit(1)
                        .help(pulls.map(\.id).joined(separator: "\n"))
                    Spacer(minLength: Space.xs)
                    IconButton(symbol: "close", help: "Close", small: true, action: close).disabled(busy)
                }
                .padding(.leading, Space.m)
                .padding(.trailing, Space.s)
                .frame(height: Size.header)
                .edge(.bottom)
            }

            if busy || !report.isEmpty {
                results
            } else {
                picker
            }
        }
        .frame(width: 340)
        .dropdownChrome()
        .task {
            if let group = groups.first(where: { $0.id.uuidString == defaultGroup }) {
                members = group.members
            }

            let repo = pulls[0].repo
            do {
                let users: [Pull.Author] = try await GitHub.pages("repos/\(repo)/collaborators")
                people.formUnion(users.map { $0.login.lowercased() })
                let teams: [Team] = try await GitHub.pages("repos/\(repo)/teams")
                let owner = repo.split(separator: "/")[0].lowercased()
                people.formUnion(teams.map { owner + "/" + $0.slug.lowercased() })
            } catch { warning = "Some suggestions are unavailable. Type a login or org/team." }
        }
    }

    @ViewBuilder private var picker: some View {
        PickerSearch(prompt: "Find a person, team or group", text: $find)
        ThinScroll {
            VStack(alignment: .leading, spacing: 0) {
                SectionHeader(title: "Groups")
                if shownGroups.isEmpty { Notice("Pick people below, then Save as group.") }
                ForEach(shownGroups) { group in
                    MenuRow(title: group.name, symbol: "group", hint: "\(group.members.count)", check: state(group)) {
                        if state(group) == .on {
                            members.subtract(group.members)
                        } else {
                            members.formUnion(group.members)
                        }
                    }.help(group.members.sorted().joined(separator: ", "))
                }

                SectionHeader(title: "People and teams").padding(.top, Space.xs)
                ForEach(handles.prefix(80), id: \.self) { handle in MemberRow(handle: handle, selected: $members) }
                if let warning { Notice(warning, .amber) }
            }.padding(Space.xs)
        }.frame(height: listHeight)
        if !members.isEmpty || naming {
            HStack(spacing: Space.xs) {
                if naming {
                    StudioField(prompt: "Name the group of \(members.count)", text: $name) { saveGroup() }
                    IconButton(symbol: "close", help: "Cancel new group") { naming = false }
                    Button("Save") { saveGroup() }.buttonStyle(StudioButton(primary: true))
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                } else {
                    Button("Save as group") { naming = true }.buttonStyle(StudioButton())
                    Spacer()
                    Button(action) { send() }.buttonStyle(StudioButton(primary: true))
                }
            }
            .padding(Space.s)
            .edge(.top)
        }
    }

    @ViewBuilder private var results: some View {
        ThinScroll {
            VStack(alignment: .leading, spacing: Space.s) {
                ForEach(report.indices, id: \.self) { index in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: report[index].id)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.text)
                        Text(verbatim: report[index].result)
                            .font(.label)
                            .foregroundStyle(tone(report[index].result))
                    }.textSelection(.enabled)
                }

                if busy {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Sending \(report.count + 1) of \(pulls.count)")
                            .font(.label)
                            .foregroundStyle(Color.muted)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.m)
        }.frame(height: min(CGFloat(report.count + 1) * 48 + 8, 340))
        HStack {
            Spacer()
            Button("Done") { finished() }
                .buttonStyle(StudioButton(primary: true))
                .disabled(busy)
        }
        .padding(Space.s)
        .edge(.top)
    }

    private func tone(_ result: String) -> Color {
        if result.hasPrefix("Sent") { return .mint }
        if result.hasPrefix("Unconfirmed") { return .amber }
        return .muted
    }

    private func send() {
        guard !busy else { return }
        let selected = members
        busy = true
        Task {
            for pr in pulls {
                let result = await GitHub.request(pr, members: selected)
                report.append((pr.id, result))
            }

            busy = false
        }
    }

    private func saveGroup() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty, !members.isEmpty else { return }
        groups.append(ReviewerGroup(name: name, members: members))
        naming = false
        name = ""
    }
}
