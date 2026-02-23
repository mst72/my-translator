import Foundation

enum StructuredOutputStrategy: String, Codable {
    case jsonSchema
    case jsonObject
    case promptOnly
}

struct AIProviderCapabilities: Codable, Sendable {
    let primaryStructuredOutput: StructuredOutputStrategy
    let fallbackStructuredOutput: StructuredOutputStrategy?
    let requiresStructuredOutputBetaHeader: Bool

    var structuredOutputStrategies: [StructuredOutputStrategy] {
        var strategies = [primaryStructuredOutput]
        if let fallbackStructuredOutput {
            strategies.append(fallbackStructuredOutput)
        }
        return strategies
    }
}

enum AIProvider: String, CaseIterable, Codable {
    case dial = "DIAL"
    case openAI = "OpenAI"
    case gemini = "Gemini"
    case ollama = "Ollama"
    case anthropic = "Anthropic"

    var displayName: String { rawValue }

    var defaultEndpoint: String {
        switch self {
        case .dial:       return ""
        case .openAI:     return "https://api.openai.com/v1"
        case .gemini:     return "https://generativelanguage.googleapis.com/v1beta/openai"
        case .ollama:     return "http://localhost:11434/v1"
        case .anthropic:  return "https://api.anthropic.com/v1"
        }
    }

    var defaultModel: String {
        switch self {
        case .dial:       return ""
        case .openAI:     return "gpt-4o"
        case .gemini:     return "gemini-2.5-flash"
        case .ollama:     return "llama3.2"
        case .anthropic:  return "claude-opus-4-6"
        }
    }

    var capabilities: AIProviderCapabilities {
        switch self {
        case .openAI:
            return AIProviderCapabilities(
                primaryStructuredOutput: .jsonSchema,
                fallbackStructuredOutput: .jsonObject,
                requiresStructuredOutputBetaHeader: false
            )
        case .gemini:
            return AIProviderCapabilities(
                primaryStructuredOutput: .jsonSchema,
                fallbackStructuredOutput: .jsonObject,
                requiresStructuredOutputBetaHeader: false
            )
        case .ollama:
            return AIProviderCapabilities(
                primaryStructuredOutput: .jsonSchema,
                fallbackStructuredOutput: .jsonObject,
                requiresStructuredOutputBetaHeader: false
            )
        case .dial:
            return AIProviderCapabilities(
                primaryStructuredOutput: .jsonSchema,
                fallbackStructuredOutput: .jsonObject,
                requiresStructuredOutputBetaHeader: false
            )
        case .anthropic:
            return AIProviderCapabilities(
                primaryStructuredOutput: .jsonSchema,
                fallbackStructuredOutput: .promptOnly,
                requiresStructuredOutputBetaHeader: true
            )
        }
    }

    /// Detect provider from endpoint URL for backward compatibility with existing saved settings.
    static func detect(from endpoint: String) -> AIProvider {
        if endpoint.contains("api.openai.com") { return .openAI }
        if endpoint.contains("googleapis.com") { return .gemini }
        if endpoint.contains("anthropic.com") { return .anthropic }
        if endpoint.contains("localhost") || endpoint.contains("127.0.0.1") { return .ollama }
        return .dial
    }
}
