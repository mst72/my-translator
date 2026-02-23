import SwiftUI
import SwiftData

struct HistoryListView: View {
    @Bindable var viewModel: HistoryViewModel
    @Bindable var translatorVM: TranslatorViewModel
    @Binding var selectedTab: SidebarItem?
    @Environment(\.modelContext) private var modelContext

    private let languageService = LanguageService.shared

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search translations...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .onChange(of: viewModel.searchText) {
                        viewModel.loadRecords(modelContext: modelContext)
                    }

                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                        viewModel.loadRecords(modelContext: modelContext)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                    .buttonStyle(.borderless)
                }

                Picker("Language", selection: Binding(
                    get: { viewModel.selectedLanguageFilter ?? "" },
                    set: { viewModel.selectedLanguageFilter = $0.isEmpty ? nil : $0 }
                )) {
                    Text("All Languages").tag("")
                    ForEach(languageService.supportedLanguages) { lang in
                        Text(lang.name).tag(lang.code)
                    }
                }
                .frame(width: 160)
                .onChange(of: viewModel.selectedLanguageFilter) {
                    viewModel.loadRecords(modelContext: modelContext)
                }
            }
            .padding()

            Divider()

            if viewModel.records.isEmpty {
                ContentUnavailableView(
                    "No Translations",
                    systemImage: "clock",
                    description: Text(viewModel.searchText.isEmpty
                        ? "Your translation history will appear here"
                        : "No results for \"\(viewModel.searchText)\"")
                )
            } else {
                List {
                    ForEach(viewModel.records, id: \.createdAt) { record in
                        HistoryRow(record: record)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                loadTranslation(record)
                            }
                            .contextMenu {
                                Button("Load") { loadTranslation(record) }
                                Button("Delete", role: .destructive) {
                                    viewModel.deleteRecord(record, modelContext: modelContext)
                                }
                            }
                    }
                }
            }
        }
        .onAppear {
            viewModel.loadRecords(modelContext: modelContext)
        }
    }

    private func loadTranslation(_ record: TranslationRecord) {
        translatorVM.sourceText = record.sourceText
        translatorVM.translatedText = record.translatedText
        translatorVM.sourceLanguageCode = record.sourceLanguage
        translatorVM.targetLanguageCode = record.targetLanguage
        translatorVM.currentRecord = record
        selectedTab = .translator
    }
}

struct HistoryRow: View {
    let record: TranslationRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(record.sourceText)
                    .lineLimit(1)
                    .fontWeight(.medium)
                Spacer()
                Text(record.createdAt, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Text(record.translatedText)
                .lineLimit(1)
                .foregroundStyle(.secondary)
            HStack(spacing: 4) {
                Text(LanguageService.shared.languageName(for: record.sourceLanguage))
                Image(systemName: "arrow.right")
                    .font(.caption2)
                Text(LanguageService.shared.languageName(for: record.targetLanguage))
            }
            .font(.caption2)
            .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}
