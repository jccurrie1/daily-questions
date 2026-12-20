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
            Button("") {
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

    private var visibleQuestions: [DailyQuestion] {
        store.questions.filter { ($0.archivedDay != nil) == showArchived }
    }

    /// The selected question, or the first in the current list so the page is never blank.
    private var shownQuestion: DailyQuestion? {
        visibleQuestions.first { $0.id == selectedID } ?? visibleQuestions.first
    }

    private var questionBrowser: some View {
        HStack(spacing: 0) {
            questionList
                .frame(width: 300)
            Divider()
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
            .background(Palette.surface)
        }
    }

    private var questionList: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Questions").font(.system(size: 22, weight: .bold))
                Spacer()
                Button { creating = true } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .help("New Question")
                .accessibilityLabel("New Question")
                .keyboardShortcut("n", modifiers: .command)
            }
            .padding(.top, 22)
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
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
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
            HStack(spacing: 8) {
                if !isActive {
                    Text("Archived").font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Button("View analytics", action: onPerformance)
                if isActive {
                    Button("Archive") {
                        do { try store.archiveQuestion(question); onArchive() }
                        catch { self.error = error.localizedDescription }
                    }
                }
            }
            .padding(.horizontal, 24).padding(.vertical, 14)
            Divider()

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
                            Divider()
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
                                .onChange(of: doneWhen) {
                                    if doneWhen.count > DailyStore.doneWhenLimit {
                                        doneWhen = String(doneWhen.prefix(DailyStore.doneWhenLimit))
                                    }
                                }
                            Text("\(doneWhen.count) / \(DailyStore.doneWhenLimit)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .accessibilityLabel("\(doneWhen.count) of \(DailyStore.doneWhenLimit) characters")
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
                Divider()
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
