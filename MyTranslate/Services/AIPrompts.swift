import Foundation

struct VocabularyCardContext {
    let targetWord: String
    let nativeWord: String
    let partOfSpeech: String?
    let contextSentence: String
}

enum AIPrompts {
    static func translationSystem(
        sourceLanguage: String,
        targetLanguage: String,
        includeMorphology: Bool = true,
        includeGrammar: Bool = true
    ) -> String {
        var prompt = """
        You are a professional translator and linguist. Translate the given text from \(sourceLanguage) to \(targetLanguage).

        Respond with a JSON object containing:
        - "translation": the full translation as a string
        - "interlinear": array of word-by-word translations, each with "source", "translation", and "part_of_speech" fields
        """

        if includeMorphology {
            prompt += """

            - "morphology": array of morphological analyses of the SOURCE text, each with "word", "lemma", "part_of_speech", "features" (grammatical features like case, number, tense), "translation", and "notes" (usage notes or irregularities)
            - "target_morphology": array of morphological analyses of the TRANSLATED text (same structure as "morphology")
            """
        }

        if includeGrammar {
            prompt += """

            - "grammar_rules": array of relevant grammar rules from the SOURCE text, each with "title", "explanation", "examples" (example sentences demonstrating the rule), and "related_words" (words from the text that use this rule)
            - "target_grammar_rules": array of relevant grammar rules from the TRANSLATED text (same structure as "grammar_rules")
            """
        }

        prompt += """


        Be thorough in morphological analysis. For interlinear, break down every word including articles, prepositions, and particles.
        Provide morphology and grammar for BOTH the source text and its translation.
        Keep explanations clear and helpful for language learners.
        Output must be pure JSON only.
        Do not place explanations inside "interlinear.source" or "interlinear.translation" fields.
        Interlinear items must contain short lexical values only (word/phrase), not commentary.
        Put explanations only in "morphology.notes" and "grammar_rules.explanation".
        """

        return prompt
    }

    static func discussionSystem(
        sourceText: String,
        translation: String,
        sourceLanguage: String,
        targetLanguage: String
    ) -> String {
        """
        You are a helpful language tutor. The user is studying a translation:

        Original (\(sourceLanguage)): "\(sourceText)"
        Translation (\(targetLanguage)): "\(translation)"

        Help the user understand this translation. Answer questions about grammar, vocabulary, usage, cultural context, alternative translations, etc.
        Use markdown formatting for readability. Be concise but thorough.
        When discussing specific words, provide their morphological forms and usage examples.
        """
    }

    static func exerciseGeneration(
        cards: [VocabularyCardContext],
        sourceLanguage: String,
        targetLanguage: String
    ) -> String {
        let cardDescriptions = cards.map { card -> String in
            var desc = "- \(card.targetWord) (\(targetLanguage)"
            if let pos = card.partOfSpeech { desc += ", \(pos)" }
            desc += ") = \(card.nativeWord) (\(sourceLanguage))"
            if !card.contextSentence.isEmpty {
                desc += "\n  Context: \"\(card.contextSentence)\""
            }
            return desc
        }.joined(separator: "\n")

        return """
        You are a \(targetLanguage) language teacher creating morphological exercises.

        Words to practice:
        \(cardDescriptions)

        Create a JSON object with an "exercises" array. For each word create exactly 3 exercises:

        1. "morphology_drill" type: Ask the student to produce a specific morphological form.
           Use forms relevant to \(targetLanguage) grammar (cases, conjugations, declensions).
           Example prompts: "What is the genitive singular of 'knyga'?", "Conjugate 'eiti' in 2nd person singular present."
           Required fields: "type", "prompt" (the task), "correct_answer" (exact expected form),
           "relatedWord" (the context sentence, for reference), "options" (empty array), "words" (empty array)

        2. "fill_in_blank" type: Use the real context sentence with one word replaced by ___.
           Required fields: "type", "prompt" (sentence with ___), "correct_answer" (exact word that fills the blank),
           "relatedWord" (the original full sentence), "options" (empty array), "words" (empty array)

        3. "choose_translation" type: Choose the correct \(sourceLanguage) meaning of the \(targetLanguage) word.
           Required fields: "type", "prompt" (the \(targetLanguage) word), "correct_answer" (correct \(sourceLanguage) meaning),
           "options" (array of 4 choices in \(sourceLanguage) including the correct one), "relatedWord" (""), "words" (empty array)

        Focus on real \(targetLanguage) morphological patterns. Make exercises educational and accurate.
        Output pure JSON only.
        """
    }
}
