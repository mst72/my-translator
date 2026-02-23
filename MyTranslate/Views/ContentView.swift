import SwiftUI
import SwiftData

enum SidebarItem: String, CaseIterable, Identifiable {
    case translator = "Translator"
    case vocabulary = "Vocabulary"
    case exercises = "Exercises"
    case history = "History"
    case settings = "Settings"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .translator: return "character.book.closed"
        case .vocabulary: return "rectangle.stack"
        case .exercises: return "brain.head.profile"
        case .history: return "clock"
        case .settings: return "gear"
        }
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedItem: SidebarItem? = .translator
    @State private var translatorVM = TranslatorViewModel()
    @State private var vocabularyVM = VocabularyViewModel()
    @State private var exerciseVM = ExerciseViewModel()
    @State private var historyVM = HistoryViewModel()
    @State private var settingsVM = SettingsViewModel()
    @State private var showDebugPanel = false

    private var debugLog: DebugLogService { .shared }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }

    private var providerLabel: String {
        let model = settingsVM.model
        guard !model.isEmpty else { return settingsVM.provider.displayName }
        return "\(settingsVM.provider.displayName) · \(model)"
    }

    var body: some View {
        VStack(spacing: 0) {
            NavigationSplitView {
                List(SidebarItem.allCases, selection: $selectedItem) { item in
                    Label(item.rawValue, systemImage: item.icon)
                        .tag(item)
                }
                .navigationSplitViewColumnWidth(min: 180, ideal: 200)
            } detail: {
                switch selectedItem {
                case .translator:
                    TranslatorView(viewModel: translatorVM, settingsVM: settingsVM)
                case .vocabulary:
                    VocabularyListView(viewModel: vocabularyVM)
                case .exercises:
                    ExerciseSessionView(viewModel: exerciseVM, settingsVM: settingsVM, vocabularyVM: vocabularyVM)
                case .history:
                    HistoryListView(viewModel: historyVM, translatorVM: translatorVM, selectedTab: $selectedItem)
                case .settings:
                    SettingsView(viewModel: settingsVM)
                case nil:
                    Text("Select an item from the sidebar")
                        .foregroundStyle(.secondary)
                }
            }

            // Debug panel
            if debugLog.isEnabled {
                Divider()
                debugPanel
            }
        }
        .frame(minWidth: 800, minHeight: 600)
        .navigationTitle("MyTranslate (v\(appVersion))")
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(providerLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .help("AI provider and model — change in Settings")
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    withAnimation { showDebugPanel.toggle() }
                    debugLog.isEnabled = showDebugPanel
                } label: {
                    Image(systemName: showDebugPanel ? "ladybug.fill" : "ladybug")
                }
                .help("Toggle debug log")
            }
        }
        .onAppear {
            settingsVM.loadSettings(modelContext: modelContext)
            translatorVM.sourceLanguageCode = settingsVM.sourceLanguageCode
            translatorVM.targetLanguageCode = settingsVM.targetLanguageCode
            #if DEBUG
            showDebugPanel = true
            debugLog.isEnabled = true
            #endif
        }
    }

    private var debugPanel: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "ladybug.fill")
                    .foregroundStyle(.orange)
                Text("Debug Log")
                    .font(.caption)
                    .fontWeight(.semibold)
                Text("(\(debugLog.entries.count) entries)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Clear") { debugLog.clear() }
                    .buttonStyle(.borderless)
                    .font(.caption)
                Button {
                    withAnimation {
                        showDebugPanel = false
                        debugLog.isEnabled = false
                    }
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.background.secondary)

            // Log entries
            if showDebugPanel {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(debugLog.entries) { entry in
                                HStack(alignment: .top, spacing: 4) {
                                    Image(systemName: entry.icon)
                                        .font(.caption2)
                                        .foregroundStyle(iconColor(entry.level))
                                        .frame(width: 14)
                                    Text(entry.timestamp, format: .dateTime.hour().minute().second())
                                        .font(.system(.caption2, design: .monospaced))
                                        .foregroundStyle(.tertiary)
                                    Text(entry.message)
                                        .font(.system(.caption2, design: .monospaced))
                                        .foregroundStyle(entry.level == .error ? .red : .primary)
                                        .textSelection(.enabled)
                                }
                                .id(entry.id)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    }
                    .frame(height: 150)
                    .onChange(of: debugLog.entries.count) {
                        if let last = debugLog.entries.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }
        }
    }

    private func iconColor(_ level: DebugLogService.LogEntry.Level) -> Color {
        switch level {
        case .info: return .blue
        case .request: return .green
        case .response: return .purple
        case .error: return .red
        }
    }
}
