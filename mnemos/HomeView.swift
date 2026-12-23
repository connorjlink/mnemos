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
    let deck: StudyDeck

    @AppStorage("speech.frontLanguage") private var frontSpeechLanguage = ""
    @AppStorage("speech.backLanguage") private var backSpeechLanguage = ""
    @State private var currentIndex = 0
    @State private var isAnswerVisible = false
    @State private var speechPlayer = CardSpeechPlayer()
    @State private var speechErrorMessage = ""
    @State private var isShowingSpeechError = false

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
            if currentCard != nil {
                speakCurrentSide()
            }
        }
        .onDisappear {
            speechPlayer.shutdown()
        }
        .alert("Unable to Play Speech", isPresented: $isShowingSpeechError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(speechErrorMessage)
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
        speakCurrentSide()
    }

    private func advanceToNextCard() {
        guard currentIndex + 1 < deck.cards.count else {
            currentIndex = deck.cards.count
            speechPlayer.finishSession()
            return
        }

        currentIndex += 1
        isAnswerVisible = false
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

        speakCurrentSide()
    }

    private func speakCurrentSide() {
        guard let card = currentCard else { return }
        let sideTitle = isAnswerVisible ? "Back" : "Front"
        let text = isAnswerVisible ? card.back : card.front
        let storedLanguage = isAnswerVisible ? backSpeechLanguage : frontSpeechLanguage
        let languageIdentifier = SpeechLanguageOptions.selectedIdentifier(
            storedIdentifier: storedLanguage,
            from: SpeechLanguageOptions.installed
        )

        do {
            try speechPlayer.speak(
                text: text,
                languageIdentifier: languageIdentifier,
                title: "Card \(currentIndex + 1) · \(sideTitle)",
                artist: deck.name
            )
            updateTrackNavigationAvailability()
        } catch {
            speechErrorMessage = error.localizedDescription
            isShowingSpeechError = true
        }
    }

    private func updateTrackNavigationAvailability() {
        speechPlayer.updateNavigationAvailability(
            canGoPrevious: isAnswerVisible || currentIndex > 0,
            canGoNext: !isAnswerVisible || currentIndex + 1 < deck.cards.count
        )
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [StudyDeck.self, StudyCard.self], inMemory: true)
}
