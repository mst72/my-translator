import Foundation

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

            - "morphology": array of morphological analyses, each with "word", "lemma", "part_of_speech", "features" (grammatical features like case, number, tense), "translation", and "notes" (usage notes or irregularities)
            """
        }

        if includeGrammar {
            prompt += """

            - "grammar_rules": array of relevant grammar rules encountered, each with "title", "explanation", "examples" (example sentences demonstrating the rule), and "related_words" (words from the text that use this rule)
            """
        }

        prompt += """


        Be thorough in morphological analysis. For interlinear, break down every word including articles, prepositions, and particles.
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
        words: [String],
        sourceLanguage: String,
        targetLanguage: String
    ) -> String {
        """
        Generate language learning exercises for the following words: \(words.joined(separator: ", ")).
        Languages: \(sourceLanguage) → \(targetLanguage).

        Create a JSON object with an "exercises" array containing exactly 3 exercises:

        1. "fill_in_blank" type: A sentence with a blank (marked as ___) where the student fills in the correct word.
           Required fields: "type", "prompt" (the sentence with ___), "correct_answer", "options" (empty array), "words" (empty array)

        2. "choose_translation" type: Choose the correct translation from 4 options.
           Required fields: "type", "prompt" (the word to translate), "correct_answer", "options" (array of 4 choices including the correct one), "words" (empty array)

        3. "compose_sentence" type: Arrange words to form a correct sentence.
           Required fields: "type", "prompt" (instruction/target meaning), "correct_answer" (the correct sentence), "words" (shuffled array of words to arrange), "options" (empty array)

        Make exercises natural and educational. Use common sentence patterns.
        """
    }
}
