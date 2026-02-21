import Foundation
import SwiftData

@MainActor @Observable
final class HistoryViewModel {
    var records: [TranslationRecord] = []
    var searchText = ""
    var selectedLanguageFilter: String?

    func loadRecords(modelContext: ModelContext) {
        var descriptor = FetchDescriptor<TranslationRecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        if !searchText.isEmpty {
            let search = searchText
            descriptor.predicate = #Predicate<TranslationRecord> {
                $0.sourceText.localizedStandardContains(search) ||
                $0.translatedText.localizedStandardContains(search)
            }
        }

        records = (try? modelContext.fetch(descriptor)) ?? []

        if let lang = selectedLanguageFilter {
            records = records.filter {
                $0.sourceLanguage == lang || $0.targetLanguage == lang
            }
        }
    }

    func deleteRecord(_ record: TranslationRecord, modelContext: ModelContext) {
        modelContext.delete(record)
        try? modelContext.save()
        loadRecords(modelContext: modelContext)
    }
}
