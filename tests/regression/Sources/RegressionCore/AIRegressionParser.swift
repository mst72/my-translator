import Foundation

public struct RegressionTranslationResponse: Decodable, Sendable {
    public let translation: String
    public let interlinear: [InterlinearItem]?
    public let morphology: [MorphologyItem]?
    public let grammar_rules: [GrammarRuleItem]?

    public struct InterlinearItem: Decodable, Sendable {
        public let source: String?
        public let translation: String?
        public let part_of_speech: String?
    }

    public struct MorphologyItem: Decodable, Sendable {
        public let word: String?
        public let lemma: String?
        public let part_of_speech: String?
        public let features: String?
        public let translation: String?
        public let notes: String?
    }

    public struct GrammarRuleItem: Decodable, Sendable {
        public let title: String?
        public let explanation: String?
        public let examples: String?
        public let related_words: String?
    }
}

public enum AIRegressionParser {
    public static func cleanJSONWrapper(_ content: String) -> String {
        var cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```json") {
            cleaned = String(cleaned.dropFirst(7))
        } else if cleaned.hasPrefix("```") {
            cleaned = String(cleaned.dropFirst(3))
        }
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        if let object = extractFirstJSONObject(from: cleaned) {
            return object
        }
        return cleaned
    }

    public static func extractFirstJSONObject(from text: String) -> String? {
        guard let start = text.firstIndex(of: "{") else { return nil }

        var depth = 0
        var insideString = false
        var escaped = false
        var index = start

        while index < text.endIndex {
            let char = text[index]

            if insideString {
                if escaped {
                    escaped = false
                } else if char == "\\" {
                    escaped = true
                } else if char == "\"" {
                    insideString = false
                }
            } else {
                if char == "\"" {
                    insideString = true
                } else if char == "{" {
                    depth += 1
                } else if char == "}" {
                    depth -= 1
                    if depth == 0 {
                        return String(text[start...index])
                    }
                }
            }

            index = text.index(after: index)
        }

        return nil
    }

    public static func extractJSONStringField(named field: String, from text: String) -> String? {
        let escapedField = NSRegularExpression.escapedPattern(for: field)
        let pattern = "\"\(escapedField)\"\\s*:\\s*\"((?:\\\\.|[^\"\\\\])*)\""

        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              match.numberOfRanges > 1,
              let valueRange = Range(match.range(at: 1), in: text) else {
            return nil
        }

        let rawValue = String(text[valueRange])
        let wrapped = "\"\(rawValue)\""
        if let wrappedData = wrapped.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(String.self, from: wrappedData) {
            return decoded
        }

        return rawValue
            .replacingOccurrences(of: "\\\"", with: "\"")
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\t", with: "\t")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    public static func fallbackTranslation(from rawResponse: String) -> RegressionTranslationResponse? {
        guard let translation = extractJSONStringField(named: "translation", from: rawResponse),
              !translation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        return RegressionTranslationResponse(
            translation: translation,
            interlinear: nil,
            morphology: nil,
            grammar_rules: nil
        )
    }

    public static func decodeTranslationResponse(from rawResponse: String) throws -> RegressionTranslationResponse {
        let cleaned = cleanJSONWrapper(rawResponse)
        guard let data = cleaned.data(using: .utf8) else {
            throw NSError(domain: "RegressionParser", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid UTF-8"])
        }
        return try JSONDecoder().decode(RegressionTranslationResponse.self, from: data)
    }

    public static func isAnalysisIncomplete(
        _ response: RegressionTranslationResponse,
        includeMorphology: Bool,
        includeGrammar: Bool
    ) -> Bool {
        if response.interlinear?.isEmpty != false { return true }
        if includeMorphology, response.morphology?.isEmpty != false { return true }
        if includeGrammar, response.grammar_rules == nil { return true }
        return false
    }

    public static func shouldFallbackForUnsupportedSchema(statusCode: Int, body: String) -> Bool {
        guard statusCode == 400 || statusCode == 422 else { return false }
        let normalizedBody = body.lowercased()
        return normalizedBody.contains("response_format")
            || normalizedBody.contains("json_schema")
            || normalizedBody.contains("schema")
            || normalizedBody.contains("unsupported")
            || normalizedBody.contains("output_format")
            || normalizedBody.contains("structured")
            || normalizedBody.contains("beta")
    }
}
