import Foundation
import SwiftData

@Model
final class DiscussionMessage {
    var role: String
    var content: String
    var createdAt: Date

    var translationRecord: TranslationRecord?

    init(role: String, content: String) {
        self.role = role
        self.content = content
        self.createdAt = Date()
    }

    var isUser: Bool { role == "user" }
    var isAssistant: Bool { role == "assistant" }
}
