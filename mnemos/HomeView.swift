//
//  HomeView.swift
//  mnemos
//
//  Created by Connor Link on 12/13/26.
//

import SwiftUI
import SwiftData
import AVFoundation
import MediaPlayer
#if os(iOS)
import ActivityKit
import UIKit
#endif

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \StudyDeck.name) private var decks: [StudyDeck]
    @State private var isLoadingDecks = true
    @State private var isShowingStoreError = false
    @State private var storeErrorMessage = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                PageContent {
                    PageHeaderCard(
                        icon: "rectangle.stack.fill",
                        title: "Ready to study?",
                        subtitle: "Choose a deck to review your cards."
                    )

                    if isLoadingDecks {
                        ProgressView("Loading decks...")
                            .frame(maxWidth: .infinity, minHeight: 220)
                    } else if decks.isEmpty {
                        ContentUnavailableView(
                            "No Decks Available",
                            systemImage: "rectangle.stack",
                            description: Text("Decks will appear here once they are added to your collection.")
                        )
                        .frame(maxWidth: .infinity, minHeight: 220)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Your Decks")
                                    .font(.headline)

                                Spacer()

                                Text("\(decks.count)")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }

                            LazyVStack(spacing: 10) {
                                ForEach(decks) { deck in
                                    NavigationLink {
                                        StudySessionView(deck: deck)
                                    } label: {
                                        DeckRow(deck: deck)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Home")
            .task {
                defer { isLoadingDecks = false }
                do {
                    try DeckStore.seedExamplesIfNeeded(in: modelContext)
                } catch {
                    storeErrorMessage = error.localizedDescription
                    isShowingStoreError = true
                }
            }
            .alert("Unable to Load Example Decks", isPresented: $isShowingStoreError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(storeErrorMessage)
            }
        }
    }

}

private struct DeckRow: View {
    let deck: StudyDeck

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text(deck.name)
                    .font(.headline)
                    .foregroundStyle(.primary)

                HStack(spacing: 20) {
                    CardCount(title: "New", count: deck.newCardCount, color: .blue)
                    CardCount(title: "Learning", count: deck.learningCardCount, color: .red)
                    CardCount(title: "Review", count: deck.reviewCardCount, color: .green)
                }
            }

            Spacer(minLength: 8)

            Image(systemName: "arrow.right.circle.fill")
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.quaternary, lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct CardCount: View {
    let title: String
    let count: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(count)")
                .font(.callout.monospacedDigit().weight(.semibold))
                .foregroundStyle(color)

            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

private struct StudySessionView: View {
    @Environment(\.scenePhase) private var scenePhase
    let deck: StudyDeck

    @AppStorage("speech.frontLanguage") private var frontSpeechLanguage = ""
    @AppStorage("speech.backLanguage") private var backSpeechLanguage = ""
    @State private var studySessionID = UUID()
    @State private var currentIndex = 0
    @State private var isAnswerVisible = false
    @State private var speechPlayer = CardSpeechPlayer()
    @State private var speechTask: Task<Void, Never>?
    @State private var studyErrorTitle = "Unable to Play Speech"
    @State private var studyErrorMessage = ""
    @State private var isShowingStudyError = false
    #if os(iOS)
    @State private var liveActivity: Activity<StudyCardActivityAttributes>?
    @State private var liveActivityUpdatesTask: Task<Void, Never>?
    @State private var handledActivityActionID: UUID?
    #endif

    private var currentCard: StudyCard? {
        guard deck.cards.indices.contains(currentIndex) else { return nil }
        return deck.cards[currentIndex]
    }

    var body: some View {
        Group {
            if deck.cards.isEmpty {
                ContentUnavailableView(
                    "This Deck Is Empty",
                    systemImage: "rectangle.stack",
                    description: Text("Add cards to this deck to start studying.")
                )
            } else if let currentCard {
                studyCardView(currentCard)
            } else {
                completedView
            }
        }
        .navigationTitle(deck.name)
        .onAppear {
            installRemoteCommands()
            startLiveActivityForCurrentSessionIfNeeded()
            if currentCard != nil {
                speakCurrentSide()
            }
        }
        .onDisappear {
            speechTask?.cancel()
            speechTask = nil
            endLiveActivity()
            speechPlayer.shutdown()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                reconcileLiveActivityAction()
                #if os(iOS)
                startLiveActivityForCurrentSessionIfNeeded()
                #endif
            }
        }
        #if os(iOS)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            startLiveActivityForCurrentSessionIfNeeded()
        }
        #endif
        .alert(studyErrorTitle, isPresented: $isShowingStudyError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(studyErrorMessage)
        }
    }

    private func studyCardView(_ card: StudyCard) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Text("Card \(currentIndex + 1) of \(deck.cards.count)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ProgressView(value: Double(currentIndex), total: Double(deck.cards.count))
            }

            Spacer(minLength: 0)

            VStack(spacing: 20) {
                Text("FRONT")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(card.front)
                    .font(.title2)
                    .multilineTextAlignment(.center)

                if isAnswerVisible {
                    Divider()
                    Text("BACK")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(card.back)
                        .font(.title3)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(32)
            .frame(maxWidth: .infinity, minHeight: 240)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16))

            Spacer(minLength: 0)

            Button(isAnswerVisible ? "Next Card" : "Show Answer") {
                if isAnswerVisible {
                    advanceToNextCard()
                } else {
                    showAnswer()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(24)
        .frame(maxWidth: PageLayout.contentMaxWidth)
        .frame(maxWidth: .infinity)
    }

    private var completedView: some View {
        ContentUnavailableView {
            Label("Deck Complete", systemImage: "checkmark.circle")
        } description: {
            Text("You studied all \(deck.cards.count) cards in \(deck.name).")
        } actions: {
            Button("Study Again") {
                currentIndex = 0
                isAnswerVisible = false
                updateLiveActivity()
                speakCurrentSide()
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func installRemoteCommands() {
        speechPlayer.installRemoteCommands(
            onPrevious: navigateToPreviousSide,
            onNext: navigateToNextSide,
            onReplay: speakCurrentSide
        )
        updateTrackNavigationAvailability()
    }

    private func showAnswer() {
        guard !isAnswerVisible else { return }
        isAnswerVisible = true
        updateLiveActivity()
        speakCurrentSide()
    }

    private func advanceToNextCard() {
        speechTask?.cancel()
        speechTask = nil
        guard currentIndex + 1 < deck.cards.count else {
            currentIndex = deck.cards.count
            isAnswerVisible = false
            updateLiveActivity()
            speechPlayer.finishSession()
            return
        }

        currentIndex += 1
        isAnswerVisible = false
        updateLiveActivity()
        speakCurrentSide()
    }

    private func navigateToPreviousSide() {
        if isAnswerVisible {
            isAnswerVisible = false
        } else if currentIndex > 0 {
            currentIndex -= 1
            isAnswerVisible = true
        } else {
            return
        }

        updateLiveActivity()
        speakCurrentSide()
    }

    private func navigateToNextSide() {
        if !isAnswerVisible {
            isAnswerVisible = true
        } else if currentIndex + 1 < deck.cards.count {
            currentIndex += 1
            isAnswerVisible = false
        } else {
            return
        }

        updateLiveActivity()
        speakCurrentSide()
    }

    private func speakCurrentSide() {
        guard let card = currentCard else { return }
        let sideTitle = isAnswerVisible ? "Back" : "Front"
        let text = isAnswerVisible ? card.back : card.front
        let storedLanguage = isAnswerVisible ? backSpeechLanguage : frontSpeechLanguage
        let cardNumber = currentIndex + 1
        let languageIdentifier = SpeechLanguageOptions.selectedIdentifier(
            storedIdentifier: storedLanguage,
            from: SpeechLanguageOptions.installed
        )

        speechTask?.cancel()
        speechTask = Task { @MainActor in
            do {
                try Task.checkCancellation()
                try await speechPlayer.speak(
                    text: text,
                    languageIdentifier: languageIdentifier,
                    title: "Card \(cardNumber) · \(sideTitle)",
                    artist: deck.name
                )
                guard !Task.isCancelled else { return }
                updateTrackNavigationAvailability()
            } catch {
                guard !Task.isCancelled else { return }
                studyErrorTitle = "Unable to Play Speech"
                studyErrorMessage = error.localizedDescription
                isShowingStudyError = true
            }
        }
    }

    private func updateTrackNavigationAvailability() {
        speechPlayer.updateNavigationAvailability(
            canGoPrevious: isAnswerVisible || currentIndex > 0,
            canGoNext: !isAnswerVisible || currentIndex + 1 < deck.cards.count
        )
    }

    private func startLiveActivityForCurrentSessionIfNeeded() {
        #if os(iOS)
        guard currentCard != nil,
              scenePhase == .active,
              UIApplication.shared.applicationState == .active,
              liveActivity == nil else {
            return
        }

        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            studyErrorTitle = "Live Activities Disabled"
            studyErrorMessage = """
                Enable Live Activities for Mnemos in Settings to see your study session on the Lock Screen.
                """
            isShowingStudyError = true
            return
        }

        handledActivityActionID = nil
        let attributes = StudyCardActivityAttributes(
            sessionID: studySessionID,
            deckName: deck.name
        )
        guard let state = liveActivityContentState() else { return }
        let content = ActivityContent(state: state, staleDate: nil)

        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            liveActivity = activity
            observeLiveActivity(activity)
        } catch {
            guard UIApplication.shared.applicationState == .active else { return }
            studyErrorTitle = "Unable to Start Live Activity"
            studyErrorMessage = error.localizedDescription
            isShowingStudyError = true
        }
        #endif
    }

    #if os(iOS)
    private func liveActivityContentState() -> StudyCardActivityAttributes.ContentState? {
        if let currentCard {
            return StudyCardActivityAttributes.ContentState(
                cardID: currentCard.id,
                cardIndex: currentIndex,
                totalCards: deck.cards.count,
                frontText: currentCard.front,
                backText: currentCard.back,
                isAnswerVisible: isAnswerVisible,
                isSessionComplete: false,
                submittedActionID: nil,
                rating: nil
            )
        }

        guard let lastCard = deck.cards.last else { return nil }
        return StudyCardActivityAttributes.ContentState(
            cardID: lastCard.id,
            cardIndex: currentIndex,
            totalCards: deck.cards.count,
            frontText: "",
            backText: "",
            isAnswerVisible: false,
            isSessionComplete: true,
            submittedActionID: nil,
            rating: nil
        )
    }

    private func updateLiveActivity() {
        guard let liveActivity,
              let state = liveActivityContentState() else {
            return
        }

        let content = ActivityContent(state: state, staleDate: nil)
        Task {
            await liveActivity.update(content)
        }
    }
    #endif

    private func endLiveActivity() {
        #if os(iOS)
        liveActivityUpdatesTask?.cancel()
        liveActivityUpdatesTask = nil
        guard let liveActivity else { return }
        self.liveActivity = nil
        Task {
            await liveActivity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }

    private func observeLiveActivity(_ activity: Activity<StudyCardActivityAttributes>) {
        liveActivityUpdatesTask?.cancel()
        liveActivityUpdatesTask = Task { @MainActor in
            for await content in activity.contentUpdates {
                guard !Task.isCancelled else { return }
                handleLiveActivityAction(content.state, from: activity)
            }
        }
    }

    private func reconcileLiveActivityAction() {
        #if os(iOS)
        guard let liveActivity else { return }
        handleLiveActivityAction(liveActivity.content.state, from: liveActivity)
        #endif
    }

    #if os(iOS)
    private func handleLiveActivityAction(
        _ state: StudyCardActivityAttributes.ContentState,
        from activity: Activity<StudyCardActivityAttributes>
    ) {
        guard let actionID = state.submittedActionID,
              actionID != handledActivityActionID,
              activity.attributes.sessionID == studySessionID,
              !state.isSessionComplete,
              currentCard?.id == state.cardID,
              isAnswerVisible else {
            return
        }

        handledActivityActionID = actionID
        advanceToNextCard()
    }
    #endif
}

#Preview {
    HomeView()
        .modelContainer(for: [StudyDeck.self, StudyCard.self], inMemory: true)
}
