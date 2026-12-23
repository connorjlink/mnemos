import Foundation

#if os(iOS)
import ActivityKit

nonisolated struct StudyCardActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var cardID: UUID
        var cardIndex: Int
        var totalCards: Int
        var frontText: String
        var backText: String
        var isAnswerVisible: Bool
        var isSessionComplete: Bool
        var submittedActionID: UUID?
        var rating: String?
    }

    var sessionID: UUID
    var deckName: String
}
#endif
