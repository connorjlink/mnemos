import AppIntents
import ActivityKit
import SwiftUI
import WidgetKit

@main
struct StudyCardLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyCardActivityAttributes.self) { context in
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label(context.attributes.deckName, systemImage: "rectangle.stack")
                        .font(.headline)
                    Spacer()
                    if context.state.isSessionComplete {
                        Text("Complete")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Card \(context.state.cardIndex + 1) of \(context.state.totalCards)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(activityText(for: context.state))
                    .font(.title3)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if context.state.isAnswerVisible,
                   !context.state.isSessionComplete,
                   context.state.submittedActionID == nil {
                    reviewButtons(
                        sessionID: context.attributes.sessionID.uuidString,
                        cardID: context.state.cardID.uuidString
                    )
                }
            }
            .padding()
            .activityBackgroundTint(Color.gray.opacity(0.2))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    Text(activityText(for: context.state))
                        .lineLimit(2)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if context.state.isAnswerVisible,
                       !context.state.isSessionComplete,
                       context.state.submittedActionID == nil {
                        reviewButtons(
                            sessionID: context.attributes.sessionID.uuidString,
                            cardID: context.state.cardID.uuidString
                        )
                    }
                }
            } compactLeading: {
                Image(systemName: "rectangle.stack")
            } compactTrailing: {
                if context.state.isSessionComplete {
                    Image(systemName: "checkmark")
                } else {
                    Text("\(context.state.cardIndex + 1)")
                }
            } minimal: {
                Image(systemName: "rectangle.stack")
            }
        }
    }

    private func activityText(for state: StudyCardActivityAttributes.ContentState) -> String {
        if state.isSessionComplete {
            return "Deck complete"
        }
        return state.isAnswerVisible ? state.backText : state.frontText
    }

    private func reviewButtons(sessionID: String, cardID: String) -> some View {
        HStack(spacing: 8) {
            reviewButton("Again", sessionID: sessionID, cardID: cardID)
            reviewButton("Hard", sessionID: sessionID, cardID: cardID)
            reviewButton("Good", sessionID: sessionID, cardID: cardID)
            reviewButton("Easy", sessionID: sessionID, cardID: cardID)
        }
        .buttonStyle(.bordered)
    }

    private func reviewButton(_ rating: String, sessionID: String, cardID: String) -> some View {
        Button(
            intent: SubmitCardReviewIntent(
                sessionID: sessionID,
                cardID: cardID,
                rating: rating
            )
        ) {
            Text(rating)
                .frame(maxWidth: .infinity)
        }
    }
}

struct SubmitCardReviewIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Submit Card Review"

    @Parameter(title: "Study Session ID")
    var sessionID: String

    @Parameter(title: "Card ID")
    var cardID: String

    @Parameter(title: "Rating")
    var rating: String

    init() {
        sessionID = ""
        cardID = ""
        rating = ""
    }

    init(sessionID: String, cardID: String, rating: String) {
        self.sessionID = sessionID
        self.cardID = cardID
        self.rating = rating
    }

    func perform() async throws -> some IntentResult {
        guard let sessionID = UUID(uuidString: sessionID),
              let cardID = UUID(uuidString: cardID),
              let activity = Activity<StudyCardActivityAttributes>.activities.first(where: {
                  $0.attributes.sessionID == sessionID && $0.content.state.cardID == cardID
              }) else {
            return .result()
        }

        let currentState = activity.content.state
        guard currentState.isAnswerVisible,
              !currentState.isSessionComplete,
              currentState.submittedActionID == nil else {
            return .result()
        }

        let submittedState = StudyCardActivityAttributes.ContentState(
            cardID: currentState.cardID,
            cardIndex: currentState.cardIndex,
            totalCards: currentState.totalCards,
            frontText: currentState.frontText,
            backText: currentState.backText,
            isAnswerVisible: currentState.isAnswerVisible,
            isSessionComplete: currentState.isSessionComplete,
            submittedActionID: UUID(),
            rating: rating
        )
        let content = ActivityContent(state: submittedState, staleDate: nil)
        await activity.update(content)
        return .result()
    }
}
