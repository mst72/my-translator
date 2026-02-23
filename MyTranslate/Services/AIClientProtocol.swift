import Foundation

enum StructuredOutputKind: Sendable {
    case translationResponse
    case exerciseSetResponse

    var schemaName: String {
        switch self {
        case .translationResponse:
            return "translation_response"
        case .exerciseSetResponse:
            return "exercise_set_response"
        }
    }

    var schema: JSONValue {
        switch self {
        case .translationResponse:
            return Self.translationResponseSchema
        case .exerciseSetResponse:
            return Self.exerciseSetResponseSchema
        }
    }

    var strictJSONInstruction: String {
        "IMPORTANT: Return only one complete valid JSON object that exactly matches the required schema."
    }
}

enum JSONValue: Codable, Sendable {
    case object([String: JSONValue])
    case array([JSONValue])
    case string(String)
    case number(Double)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if container.decodeNil() {
            self = .null
        } else if let object = try? container.decode([String: JSONValue].self) {
            self = .object(object)
        } else if let array = try? container.decode([JSONValue].self) {
            self = .array(array)
        } else if let string = try? container.decode(String.self) {
            self = .string(string)
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if let number = try? container.decode(Double.self) {
            self = .number(number)
        } else {
            throw DecodingError.typeMismatch(
                JSONValue.self,
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Unsupported JSON value")
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .object(let object):
            try container.encode(object)
        case .array(let array):
            try container.encode(array)
        case .string(let string):
            try container.encode(string)
        case .number(let number):
            try container.encode(number)
        case .bool(let bool):
            try container.encode(bool)
        case .null:
            try container.encodeNil()
        }
    }
}

private extension StructuredOutputKind {
    static var translationResponseSchema: JSONValue {
        .object([
            "type": .string("object"),
            "properties": .object([
                "translation": stringSchema,
                "interlinear": .object([
                    "type": .string("array"),
                    "minItems": .number(1),
                    "items": interlinearItemSchema
                ]),
                "morphology": .object([
                    "type": .string("array"),
                    "minItems": .number(1),
                    "items": morphologyItemSchema
                ]),
                "grammar_rules": .object([
                    "type": .string("array"),
                    "minItems": .number(0),
                    "items": grammarRuleItemSchema
                ])
            ]),
            "required": .array([
                .string("translation"),
                .string("interlinear"),
                .string("morphology"),
                .string("grammar_rules")
            ]),
            "additionalProperties": .bool(false)
        ])
    }

    static var exerciseSetResponseSchema: JSONValue {
        .object([
            "type": .string("object"),
            "properties": .object([
                "exercises": .object([
                    "type": .string("array"),
                    "minItems": .number(3),
                    "maxItems": .number(3),
                    "items": exerciseItemSchema
                ])
            ]),
            "required": .array([.string("exercises")]),
            "additionalProperties": .bool(false)
        ])
    }

    static var interlinearItemSchema: JSONValue {
        .object([
            "type": .string("object"),
            "properties": .object([
                "source": stringSchema,
                "translation": stringSchema,
                "part_of_speech": stringSchema
            ]),
            "required": .array([
                .string("source"),
                .string("translation"),
                .string("part_of_speech")
            ]),
            "additionalProperties": .bool(false)
        ])
    }

    static var morphologyItemSchema: JSONValue {
        .object([
            "type": .string("object"),
            "properties": .object([
                "word": stringSchema,
                "lemma": stringSchema,
                "part_of_speech": stringSchema,
                "features": stringSchema,
                "translation": stringSchema,
                "notes": stringSchema
            ]),
            "required": .array([
                .string("word"),
                .string("lemma"),
                .string("part_of_speech"),
                .string("features"),
                .string("translation"),
                .string("notes")
            ]),
            "additionalProperties": .bool(false)
        ])
    }

    static var grammarRuleItemSchema: JSONValue {
        .object([
            "type": .string("object"),
            "properties": .object([
                "title": stringSchema,
                "explanation": stringSchema,
                "examples": stringSchema,
                "related_words": stringSchema
            ]),
            "required": .array([
                .string("title"),
                .string("explanation"),
                .string("examples"),
                .string("related_words")
            ]),
            "additionalProperties": .bool(false)
        ])
    }

    static var exerciseItemSchema: JSONValue {
        .object([
            "type": .string("object"),
            "properties": .object([
                "type": .object([
                    "type": .string("string"),
                    "enum": .array([
                        .string("fill_in_blank"),
                        .string("choose_translation"),
                        .string("compose_sentence")
                    ])
                ]),
                "prompt": stringSchema,
                "correct_answer": stringSchema,
                "options": stringArraySchema,
                "words": stringArraySchema
            ]),
            "required": .array([
                .string("type"),
                .string("prompt"),
                .string("correct_answer"),
                .string("options"),
                .string("words")
            ]),
            "additionalProperties": .bool(false)
        ])
    }

    static var stringSchema: JSONValue {
        .object(["type": .string("string")])
    }

    static var stringArraySchema: JSONValue {
        .object([
            "type": .string("array"),
            "items": .object(["type": .string("string")])
        ])
    }
}

/// Common interface for all AI provider clients.
/// Both implementations are actors (Sendable) so this protocol is safe to use
/// as `any AIClientProtocol` across actor boundaries.
protocol AIClientProtocol: Sendable {
    func chatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double,
        maxTokens: Int,
        jsonMode: Bool,
        structuredOutput: StructuredOutputKind?
    ) async throws -> String

    nonisolated func streamChatCompletion(
        endpoint: String,
        apiKey: String,
        model: String,
        messages: [ChatMessage],
        temperature: Double,
        maxTokens: Int
    ) -> AsyncThrowingStream<String, Error>
}
