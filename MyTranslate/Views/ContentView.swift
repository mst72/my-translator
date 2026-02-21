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
    @State private var selectedItem: SidebarItem? = .translator
    @State private var translatorVM = TranslatorViewModel()
    @State private var vocabularyVM = VocabularyViewModel()
    @State private var exerciseVM = ExerciseViewModel()
    @State private var historyVM = HistoryViewModel()
    @State private var settingsVM = SettingsViewModel()

    var body: some View {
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
                HistoryListView(viewModel: historyVM, translatorVM: translatorVM)
            case .settings:
                SettingsView(viewModel: settingsVM)
            case nil:
                Text("Select an item from the sidebar")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minWidth: 800, minHeight: 600)
    }
}
