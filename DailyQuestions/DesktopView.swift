import SwiftUI

struct DesktopView: View {
    let store: DailyStore
    @State private var section = "Questions"
    @State private var selectedID: UUID?
    @State private var analyticsQuestionID: UUID?
    @State private var analyticsBackSection = "Analytics"
    @State private var showArchived = false
    @State private var creating = false
    @State private var sidebarVisibility: NavigationSplitViewVisibility = .all
    @State private var sidebarToggling = false

    private var selectedQuestion: DailyQuestion? {
        store.questions.first { $0.id == selectedID }
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $sidebarVisibility) {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 14) {
                    Image("AppLogo")
                        .resizable().scaledToFit()
                        .frame(width: 76, height: 76)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .accessibilityHidden(true)
                    Text("Daily Questions").font(.title2.bold())
                }
                .padding(.horizontal, 24).padding(.top, 24)
                List(selection: Binding(get: { section }, set: { section = $0; analyticsQuestionID = nil })) {
                    Label("Questions", systemImage: "list.bullet").tag("Questions")
                    Label("Analytics", systemImage: "chart.bar.xaxis").tag("Analytics")
                }
                .listStyle(.sidebar)
                .scrollContentBackground(.hidden)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Palette.sidebar.ignoresSafeArea())

            .navigationSplitViewColumnWidth(min: 210, ideal: 230, max: 260)
        } detail: {
            Group {
                if section == "Analytics" {
                    if let question = store.questions.first(where: { $0.id == analyticsQuestionID }) {
                        QuestionPerformanceView(question: question, store: store, backTitle: analyticsBackSection) {
                            analyticsQuestionID = nil
                            section = analyticsBackSection
                        }
                    } else {
                        AnalyticsOverview(store: store) { question in
                            analyticsBackSection = "Analytics"
                            analyticsQuestionID = question.id
                        }
                    }
                } else {
                    questionBrowser
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.background)
        }
        .navigationTitle("")
        .toolbarBackground(.hidden, for: .windowToolbar)
        .frame(minWidth: 950, minHeight: 610)
        .foregroundStyle(Palette.ink)
        .background {
            Button("", action: toggleSidebar)
            .keyboardShortcut("b", modifiers: .command)
            .frame(width: 0, height: 0)
            .opacity(0)
            .accessibilityHidden(true)
        }
        .sheet(isPresented: $creating) {
            NewQuestionSheet(store: store) { question in
                showArchived = false
                selectedID = question.id
                section = "Questions"
            }
        }
    }

    private func toggleSidebar() {
        guard !sidebarToggling else { return }
        sidebarToggling = true
        withAnimation(.smooth) {
            sidebarVisibility = sidebarVisibility == .detailOnly ? .all : .detailOnly
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.5))
            sidebarToggling = false
        }
    }

    private var visibleQuestions: [DailyQuestion] {
        store.questions.filter { ($0.archivedDay != nil) == showArchived }
    }

    /// The selected question, or the first in the current list so the page is never blank.
    private var shownQuestion: DailyQuestion? {
        visibleQuestions.first { $0.id == selectedID } ?? visibleQuestions.first
    }

    /// The Questions header and the page's buttons live in the window toolbar, like Claude's,
    /// so they line up with the window controls and the line below meets the bottom of the title bar.
    private var questionBrowser: some View {
        HStack(spacing: 0) {
            questionList
                .frame(width: 300)
            Divider().ignoresSafeArea(.container, edges: .top)
            Group {
                if let question = shownQuestion {
                    QuestionPage(question: question, store: store) {
                        analyticsBackSection = "Questions"
                        analyticsQuestionID = question.id
                        section = "Analytics"
                    } onArchive: {
                        selectedID = nil
                    }
                    .id(question.id)
                } else {
                    Text(showArchived ? "No archived questions" : "No active questions")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay(alignment: .top) { Divider() }
        .toolbar {
            // The title is plain text; the + is a standard toolbar button, like View analytics and
            // Archive. The title's width keeps the + at the list column's right edge. With the
            // sidebar hidden the title starts after the window controls, so it has less room.
            ToolbarItem(placement: .navigation) {
                Text("Questions")
                    .font(.system(size: 20, weight: .bold))
                    .frame(width: sidebarVisibility == .detailOnly ? 148 : 246, alignment: .leading)
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .navigation) {
                Button { creating = true } label: {
                    Label("New Question", systemImage: "plus")
                }
                .help("New Question")
                .keyboardShortcut("n", modifiers: .command)
            }
        }
    }

    private var questionList: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
            Picker("Question status", selection: $showArchived) {
                Text("Active").tag(false)
                Text("Archived").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            ScrollView {
                VStack(spacing: 2) {
                    ForEach(visibleQuestions) { question in
                        let selected = question.id == shownQuestion?.id
                        Button { selectedID = question.id } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(question.text)
                                    .font(.system(size: 14, weight: .semibold))
                                Text(question.doneWhen.isEmpty ? (question.archivedDay == nil ? "No finish line yet" : "No finish line") : question.doneWhen)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .background(selected ? Palette.selection : .clear, in: RoundedRectangle(cornerRadius: 8))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
            .scrollIndicators(.never)
            }
            .padding(14)
        }
    }
}


/// Option A: the selected question as a writing surface, with its finish line below.
private struct QuestionPage: View {
    let question: DailyQuestion
    let store: DailyStore
    let onPerformance: () -> Void
    let onArchive: () -> Void
    @State private var text: String
    @State private var doneWhen: String
    @State private var error: String?
    @FocusState private var titleFocused: Bool
    @FocusState private var doneFocused: Bool

    init(question: DailyQuestion, store: DailyStore, onPerformance: @escaping () -> Void, onArchive: @escaping () -> Void) {
        self.question = question
        self.store = store
        self.onPerformance = onPerformance
        self.onArchive = onArchive
        _text = State(initialValue: question.text)
        _doneWhen = State(initialValue: question.doneWhen)
    }

    private var isActive: Bool { question.archivedDay == nil }
    private var unchanged: Bool { text == question.text && doneWhen == question.doneWhen }

    var body: some View {
        VStack(spacing: 0) {

            ScrollView {
                VStack(alignment: .leading, spacing: 36) {
                    VStack(alignment: .leading, spacing: 8) {
                        fieldLabel("Question")
                        if isActive {
                            TextField("Question", text: $text, axis: .vertical)
                                .textFieldStyle(.plain)
                                .font(.system(size: 30, weight: .bold))
                                .lineLimit(1...4)
                                .accessibilityIdentifier("questionText")
                                .focused($titleFocused)
                                .inputBox(focused: titleFocused) { titleFocused = true }
                        } else {
                            Text(question.text)
                                .font(.system(size: 30, weight: .bold))
                                .textSelection(.enabled)
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        fieldLabel("How will I know I\u{2019}m done?")
                        if isActive {
                            TextField("Write what has to be true to answer Yes.", text: $doneWhen, axis: .vertical)
                                .textFieldStyle(.plain)
                                .font(.system(size: 20))
                                .lineSpacing(6)
                                .lineLimit(3...8)
                                .accessibilityLabel("How will I know I\u{2019}m done?")
                                .accessibilityIdentifier("doneWhenText")
                                .focused($doneFocused)
                                .inputBox(focused: doneFocused) { doneFocused = true }
                                .onChange(of: doneWhen) {
                                    if doneWhen.count > DailyStore.doneWhenLimit {
                                        doneWhen = String(doneWhen.prefix(DailyStore.doneWhenLimit))
                                    }
                                }
                        } else {
                            Text(question.doneWhen.isEmpty ? "No finish line" : question.doneWhen)
                                .font(.system(size: 20))
                                .foregroundStyle(question.doneWhen.isEmpty ? .secondary : .primary)
                                .textSelection(.enabled)
                        }
                    }
                    if let error {
                        Text(error).foregroundStyle(.red).font(.callout)
                    }
                }
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 72).padding(.top, 48).padding(.bottom, 24)
            }

            if isActive {
                HStack(spacing: 10) {
                    Spacer()
                    Button("Cancel") {
                        text = question.text
                        doneWhen = question.doneWhen
                        error = nil
                    }
                    .disabled(unchanged && error == nil)
                    Button("Save Changes") {
                        do {
                            try store.updateQuestion(question, text: text, doneWhen: doneWhen)
                            text = question.text
                            doneWhen = question.doneWhen
                            error = nil
                        } catch { self.error = error.localizedDescription }
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut("s", modifiers: .command)
                    .disabled(unchanged)
                }
                .controlSize(.large)
                .padding(.horizontal, 24).padding(.vertical, 14)
            }
        }
        .tint(Palette.ink)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if !isActive {
                    Text("Archived").font(.callout).foregroundStyle(.secondary)
                }
                // Same icon as Analytics in the sidebar, where this button leads.
                Button(action: onPerformance) {
                    Label("View analytics", systemImage: "chart.bar.xaxis")
                }
                .help("View analytics")
                if isActive {
                    // Mail's archive icon; toolbars show the icon and keep the name for VoiceOver.
                    Button {
                        do { try store.archiveQuestion(question); onArchive() }
                        catch { self.error = error.localizedDescription }
                    } label: {
                        Label("Archive", systemImage: "archivebox")
                    }
                    .help("Archive")
                }
            }
        }
        .task {
            // macOS focuses the first text field when the page appears, selecting the whole
            // question so the next keystroke would replace it. Start with nothing focused.
            try? await Task.sleep(for: .milliseconds(50))
            titleFocused = false
        }
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .tracking(0.6)
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }
}

private struct NewQuestionSheet: View {
    let store: DailyStore
    let onCreate: (DailyQuestion) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var doneWhen = ""
    @State private var error: String?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("New Question").font(.title2.bold())
            TextField("Question", text: $text)
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .accessibilityIdentifier("newQuestionText")
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text("How will I know I\u{2019}m done?").font(.callout.weight(.semibold))
                    Spacer()
                    Text("Optional").font(.caption).foregroundStyle(.secondary)
                }
                .accessibilityHidden(true)
                TextField("What has to be true to answer Yes?", text: $doneWhen, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(3...5)
                    .accessibilityLabel("How will I know I\u{2019}m done? Optional")
                    .accessibilityIdentifier("newQuestionDoneWhen")
                    .onChange(of: doneWhen) {
                        if doneWhen.count > DailyStore.doneWhenLimit {
                            doneWhen = String(doneWhen.prefix(DailyStore.doneWhenLimit))
                        }
                    }
            }
            if let error { Text(error).foregroundStyle(.red).font(.callout) }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Create") {
                    do {
                        let question = try store.createQuestion(text, doneWhen: doneWhen)
                        onCreate(question)
                        dismiss()
                    } catch { self.error = error.localizedDescription }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28).frame(width: 420)
        .tint(Palette.ink)
        .onAppear { focused = true }
    }
}

private extension View {
    /// A visible field box for the page's editable text, so it reads as an input. The border
    /// turns ink while typing. Clicking the box's padding focuses the field too.
    func inputBox(focused: Bool, focus: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        return frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Palette.surface, in: shape)
            .overlay(shape.strokeBorder(focused ? Palette.ink : Palette.border, lineWidth: focused ? 2 : 1))
            .contentShape(shape)
            .onTapGesture(perform: focus)
            .animation(.easeOut(duration: 0.12), value: focused)
    }
}
