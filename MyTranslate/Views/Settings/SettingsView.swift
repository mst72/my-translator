import SwiftUI
import SwiftData

struct SettingsView: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(\.modelContext) private var modelContext

    private let languageService = LanguageService.shared

    var body: some View {
        Form {
            Section("AI Provider") {
                Picker("Provider", selection: $viewModel.provider) {
                    ForEach(AIProvider.allCases, id: \.self) { p in
                        Text(p.displayName).tag(p)
                    }
                }
                .onChange(of: viewModel.provider) {
                    viewModel.applyProviderDefaults()
                }

                SecureField("API Key", text: $viewModel.apiKey)
                TextField("Endpoint", text: $viewModel.endpoint)
                TextField("Model", text: $viewModel.model)

                HStack {
                    Button("Test Connection") {
                        Task { await viewModel.testConnection() }
                    }
                    .disabled((viewModel.apiKey.isEmpty && viewModel.provider != .ollama) || viewModel.isTesting)

                    if viewModel.isTesting {
                        ProgressView()
                            .controlSize(.small)
                    }

                    if let result = viewModel.testResult {
                        Text(result)
                            .font(.caption)
                            .foregroundStyle(result.hasPrefix("Connected") ? .green : .red)
                    }
                }
            }

            Section("Languages") {
                Picker("Default Source Language", selection: $viewModel.sourceLanguageCode) {
                    ForEach(languageService.supportedLanguages) { lang in
                        Text(lang.name).tag(lang.code)
                    }
                }
                Picker("Default Target Language", selection: $viewModel.targetLanguageCode) {
                    ForEach(languageService.supportedLanguages) { lang in
                        Text(lang.name).tag(lang.code)
                    }
                }
            }

            Section("Text-to-Speech") {
                Toggle("Enable TTS", isOn: $viewModel.ttsEnabled)
                Slider(value: $viewModel.ttsRate, in: 0.1...1.0, step: 0.1) {
                    Text("Speech Rate: \(viewModel.ttsRate, specifier: "%.1f")")
                }
                Button("Test TTS") {
                    TTSService.shared.speak(text: "Hello, this is a test.", languageCode: "en", rate: viewModel.ttsRate)
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Save Settings") {
                        viewModel.saveSettings(modelContext: modelContext)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(maxWidth: 600)
        .onAppear {
            viewModel.loadSettings(modelContext: modelContext)
        }
    }
}
