import SwiftUI
import SwiftData

struct TranslatorView: View {
    @Bindable var viewModel: TranslatorViewModel
    @Bindable var settingsVM: SettingsViewModel
    @Environment(\.modelContext) private var modelContext
    @State private var showDiscussion = false

    private let languageService = LanguageService.shared

    var body: some View {
        VStack(spacing: 0) {
            // Language bar
            languageBar
                .padding(.horizontal)
                .padding(.top, 12)

            // Input/Output
            HSplitView {
                // Source
                VStack(alignment: .leading, spacing: 4) {
                    Text("Source")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextEditor(text: $viewModel.sourceText)
                        .font(.body)
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .background(.background.secondary)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .onChange(of: viewModel.sourceText) {
                            viewModel.updateDetectedLanguage()
                        }
                    HStack {
                        Button {
                            TTSService.shared.speak(
                                text: viewModel.sourceText,
                                languageCode: viewModel.sourceLanguageCode
                            )
                        } label: {
                            Image(systemName: "speaker.wave.2")
                        }
                        .buttonStyle(.borderless)
                        .disabled(viewModel.sourceText.isEmpty)

                        Spacer()
                        Text("\(viewModel.sourceText.count) chars")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding()
                .frame(minWidth: 250)

                // Target
                VStack(alignment: .leading, spacing: 4) {
                    Text("Translation")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextEditor(text: .constant(viewModel.translatedText))
                        .font(.body)
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .background(.background.secondary)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    HStack {
                        Button {
                            TTSService.shared.speak(
                                text: viewModel.translatedText,
                                languageCode: viewModel.targetLanguageCode
                            )
                        } label: {
                            Image(systemName: "speaker.wave.2")
                        }
                        .buttonStyle(.borderless)
                        .disabled(viewModel.translatedText.isEmpty)

                        if viewModel.currentRecord != nil {
                            Button("Discuss") {
                                showDiscussion = true
                            }
                            .buttonStyle(.borderless)
                        }

                        Spacer()
                    }
                }
                .padding()
                .frame(minWidth: 250)
            }
            .frame(minHeight: 200)

            // Status bar: error / vocab feedback / translate button
            HStack {
                if viewModel.isTranslating {
                    ProgressView()
                        .controlSize(.small)
                    Text("Translating...")
                        .foregroundStyle(.secondary)
                } else if let word = viewModel.addedToVocabularyWord {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("\"\(word)\" added to vocabulary")
                        .foregroundStyle(.green)
                        .font(.caption)
                } else if let error = viewModel.error {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                        .lineLimit(2)
                }

                Spacer()

                Button("Translate") {
                    let settings = settingsVM.getSettings(modelContext: modelContext)
                    Task {
                        await viewModel.translate(settings: settings, modelContext: modelContext)
                    }
                }
                .keyboardShortcut(.return, modifiers: .command)
                .buttonStyle(.borderedProminent)
                .disabled(!viewModel.canTranslate)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            // Results tabs
            if viewModel.currentRecord != nil {
                resultsTabs
            }
        }
        .sheet(isPresented: $showDiscussion) {
            if let record = viewModel.currentRecord {
                DiscussionView(record: record, settingsVM: settingsVM)
                    .frame(minWidth: 500, minHeight: 400)
            }
        }
        .onAppear {
            applySavedLanguagePair()
        }
        .onChange(of: viewModel.sourceLanguageCode) {
            persistLanguagePair()
        }
        .onChange(of: viewModel.targetLanguageCode) {
            persistLanguagePair()
        }
    }

    private var languageBar: some View {
        HStack {
            Picker("From", selection: $viewModel.sourceLanguageCode) {
                ForEach(languageService.supportedLanguages) { lang in
                    Text(lang.name).tag(lang.code)
                }
            }
            .frame(width: 200)

            // Detected language hint
            if let detected = viewModel.detectedLanguageName {
                Button {
                    withAnimation { viewModel.applyDetectedLanguage() }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "sparkle")
                            .font(.caption2)
                        Text(detected + "?")
                            .font(.caption)
                    }
                    .foregroundStyle(.orange)
                }
                .buttonStyle(.borderless)
                .help("Detected: \(detected). Click to apply.")
            }

            Button {
                viewModel.swapLanguages()
            } label: {
                Image(systemName: "arrow.left.arrow.right")
            }
            .buttonStyle(.borderless)

            Picker("To", selection: $viewModel.targetLanguageCode) {
                ForEach(languageService.supportedLanguages) { lang in
                    Text(lang.name).tag(lang.code)
                }
            }
            .frame(width: 200)

            Spacer()
        }
    }

    private func applySavedLanguagePair() {
        viewModel.sourceLanguageCode = settingsVM.sourceLanguageCode
        viewModel.targetLanguageCode = settingsVM.targetLanguageCode
    }

    private func persistLanguagePair() {
        settingsVM.saveLanguageDefaults(
            sourceLanguageCode: viewModel.sourceLanguageCode,
            targetLanguageCode: viewModel.targetLanguageCode,
            modelContext: modelContext
        )
    }

    @ViewBuilder
    private var resultsTabs: some View {
        Picker("Results", selection: $viewModel.selectedTab) {
            Text("Interlinear").tag(1)
            Text("Morphology").tag(2)
            Text("Grammar").tag(3)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)

        Group {
            switch viewModel.selectedTab {
            case 1:
                InterlinearView(record: viewModel.currentRecord!, viewModel: viewModel)
            case 2:
                MorphologyPanel(record: viewModel.currentRecord!)
            case 3:
                GrammarRulesPanel(record: viewModel.currentRecord!)
            default:
                EmptyView()
            }
        }
        .frame(minHeight: 150)
        .padding(.bottom, 8)
    }
}
