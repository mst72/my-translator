import XCTest
@testable import RegressionCore

final class AIRegressionParserTests: XCTestCase {
    func testExtractFirstJSONObjectHandlesBracesInsideString() {
        let input = """
        prefix {"translation":"ok","morphology":[{"notes":"{not a json boundary}"}]} suffix
        """
        let extracted = AIRegressionParser.extractFirstJSONObject(from: input)
        XCTAssertEqual(
            extracted,
            #"{"translation":"ok","morphology":[{"notes":"{not a json boundary}"}]}"#
        )
    }

    func testCleanJSONWrapperRemovesMarkdownFence() {
        let input = """
        ```json
        {"translation":"Labas","interlinear":[],"morphology":[],"grammar_rules":[]}
        ```
        """
        let cleaned = AIRegressionParser.cleanJSONWrapper(input)
        XCTAssertEqual(
            cleaned,
            #"{"translation":"Labas","interlinear":[],"morphology":[],"grammar_rules":[]}"#
        )
    }

    func testExtractJSONStringFieldDecodesEscapes() {
        let raw = #"{"translation":"Eilutė 1\nEilutė 2 \"test\""}"#
        let value = AIRegressionParser.extractJSONStringField(named: "translation", from: raw)
        XCTAssertEqual(value, "Eilutė 1\nEilutė 2 \"test\"")
    }

    func testFallbackTranslationForTruncatedJSON() {
        let truncated = #"{"translation":"Patikrinkime, ar čia veikia.","interlinear":["#
        let fallback = AIRegressionParser.fallbackTranslation(from: truncated)
        XCTAssertEqual(fallback?.translation, "Patikrinkime, ar čia veikia.")
        XCTAssertNil(fallback?.interlinear)
    }

    func testDecodeTranslationResponseValidJSON() throws {
        let raw = """
        {
          "translation": "Patikrinkime, ar čia veikia.",
          "interlinear": [{"source":"давай","translation":"let's","part_of_speech":"particle"}],
          "morphology": [{"word":"давай","lemma":"давать","part_of_speech":"verb","features":"imperative","translation":"let's","notes":""}],
          "grammar_rules": [{"title":"Imperative","explanation":"Used for suggestion","examples":"Давай проверим","related_words":"давай"}]
        }
        """
        let decoded = try AIRegressionParser.decodeTranslationResponse(from: raw)
        XCTAssertEqual(decoded.translation, "Patikrinkime, ar čia veikia.")
        XCTAssertEqual(decoded.interlinear?.count, 1)
        XCTAssertEqual(decoded.morphology?.count, 1)
        XCTAssertEqual(decoded.grammar_rules?.count, 1)
    }

    func testIsAnalysisIncompleteWhenMorphologyMissing() {
        let raw = """
        {
          "translation": "OK",
          "interlinear": [{"source":"a","translation":"b","part_of_speech":"noun"}],
          "morphology": [],
          "grammar_rules": []
        }
        """
        let decoded = try? AIRegressionParser.decodeTranslationResponse(from: raw)
        XCTAssertNotNil(decoded)
        XCTAssertTrue(
            AIRegressionParser.isAnalysisIncomplete(
                decoded!,
                includeMorphology: true,
                includeGrammar: true
            )
        )
    }

    func testIsAnalysisCompleteWhenFieldsPresent() {
        let raw = """
        {
          "translation": "OK",
          "interlinear": [{"source":"a","translation":"b","part_of_speech":"noun"}],
          "morphology": [{"word":"a","lemma":"a","part_of_speech":"noun","features":"","translation":"b","notes":""}],
          "grammar_rules": []
        }
        """
        let decoded = try? AIRegressionParser.decodeTranslationResponse(from: raw)
        XCTAssertNotNil(decoded)
        XCTAssertFalse(
            AIRegressionParser.isAnalysisIncomplete(
                decoded!,
                includeMorphology: true,
                includeGrammar: true
            )
        )
    }

    func testShouldFallbackForUnsupportedSchemaErrors() {
        XCTAssertTrue(
            AIRegressionParser.shouldFallbackForUnsupportedSchema(
                statusCode: 400,
                body: "response_format json_schema is unsupported for this model"
            )
        )
        XCTAssertTrue(
            AIRegressionParser.shouldFallbackForUnsupportedSchema(
                statusCode: 422,
                body: "invalid output_format for structured outputs beta"
            )
        )
        XCTAssertFalse(
            AIRegressionParser.shouldFallbackForUnsupportedSchema(
                statusCode: 500,
                body: "internal server error"
            )
        )
    }
}
