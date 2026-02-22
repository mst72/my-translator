import SwiftUI
import SwiftData

struct MenuBarView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var sourceText = ""
    @State private var translatedText = ""
    @State private var isTranslating = false
    @State private var error: String?

    private let aiService = AIService()

    var body: some View {
        VStack(spacing: 12) {
            Text("Quick Translate")
                .font(.headline)

            TextField("Enter text...", text: $sourceText, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(3)
                .onSubmit {
                    translate()
                }

            if isTranslating {
                ProgressView()
                    .controlSize(.small)
            }

            if !translatedText.isEmpty {
                Text(translatedText)
                    .textSelection(.enabled)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background.secondary)
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                HStack {
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(translatedText, forType: .string)
                    } label: {
                        Image(systemName: "doc.on.doc")
                        Text("Copy")
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)

                    Button {
                        TTSService.shared.speak(text: translatedText, languageCode: targetLanguage)
                    } label: {
                        Image(systemName: "speaker.wave.2")
                    }
                    .buttonStyle(.borderless)
                }
            }

            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Button("Translate") {
                translate()
            }
            .buttonStyle(.borderedProminent)
            .disabled(sourceText.isEmpty || isTranslating)
            .keyboardShortcut(.return)
        }
        .padding()
        .frame(width: 300)
    }

    private var targetLanguage: String {
        let descriptor = FetchDescriptor<UserSettings>()
        return (try? modelContext.fetch(descriptor).first)?.targetLanguageCode ?? "ru"
    }

    private func translate() {
        let text = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        isTranslating = true
        error = nil

        Task {
            let descriptor = FetchDescriptor<UserSettings>()
            guard let settings = try? modelContext.fetch(descriptor).first else {
                error = "Please configure API key in Settings"
                isTranslating = false
                return
            }

            let detected = LanguageService.shared.detectLanguage(text)
            let sourceLang = LanguageService.shared.languageName(for: detected ?? settings.sourceLanguageCode)
            let targetLang = LanguageService.shared.languageName(for: settings.targetLanguageCode)
            let apiKey = KeychainService.shared.readOrLegacy(settings.apiKey)

            do {
                let response = try await aiService.translate(
                    text: text,
                    sourceLanguage: sourceLang,
                    targetLanguage: targetLang,
                    endpoint: settings.endpoint,
                    apiKey: apiKey,
                    model: settings.model,
                    provider: settings.aiProvider,
                    includeMorphology: false,
                    includeGrammar: false
                )
                translatedText = response.translation

                // Save to history
                let record = TranslationRecord(
                    sourceText: text,
                    translatedText: response.translation,
                    sourceLanguage: detected ?? settings.sourceLanguageCode,
                    targetLanguage: settings.targetLanguageCode
                )
                modelContext.insert(record)
                try? modelContext.save()
            } catch {
                self.error = error.localizedDescription
            }

            isTranslating = false
        }
    }
}
