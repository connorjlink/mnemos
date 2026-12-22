//
//  StudyModels.swift
//  mnemos
//

import Foundation
import SwiftData

enum StudyCardCategory: String {
    case new
    case learning
    case review
}

@Model
final class StudyCard {
    @Attribute(.unique) var id: UUID
    var front: String
    var back: String
    var category: String
    var deck: StudyDeck?

    init(
        id: UUID = UUID(),
        front: String,
        back: String,
        category: StudyCardCategory
    ) {
        self.id = id
        self.front = front
        self.back = back
        self.category = category.rawValue
    }
}

@Model
final class StudyDeck {
    @Attribute(.unique) var id: UUID
    var name: String
    @Relationship(deleteRule: .cascade, inverse: \StudyCard.deck)
    var cards: [StudyCard] = []

    init(id: UUID = UUID(), name: String, cards: [StudyCard] = []) {
        self.id = id
        self.name = name
        self.cards = cards
    }

    var newCardCount: Int {
        cards.filter { $0.category == StudyCardCategory.new.rawValue }.count
    }

    var learningCardCount: Int {
        cards.filter { $0.category == StudyCardCategory.learning.rawValue }.count
    }

    var reviewCardCount: Int {
        cards.filter { $0.category == StudyCardCategory.review.rawValue }.count
    }
}

enum DeckStore {
    @MainActor
    static func seedExamplesIfNeeded(in context: ModelContext) throws {
        var descriptor = FetchDescriptor<StudyDeck>()
        descriptor.fetchLimit = 1
        guard try context.fetch(descriptor).isEmpty else { return }

        let exampleDecks = [
            StudyDeck(
                name: "Spanish Basics",
                cards: [
                    StudyCard(front: "hola", back: "hello", category: .new),
                    StudyCard(front: "manzana", back: "apple", category: .new),
                    StudyCard(front: "¿Cómo estás?", back: "How are you?", category: .learning),
                    StudyCard(front: "gato", back: "cat", category: .review),
                    StudyCard(front: "gracias", back: "thank you", category: .review)
                ]
            ),
            StudyDeck(
                name: "Japanese Essentials",
                cards: [
                    StudyCard(front: "水 (みず)", back: "water", category: .new),
                    StudyCard(front: "犬 (いぬ)", back: "dog", category: .new),
                    StudyCard(front: "猫 (ねこ)", back: "cat", category: .learning),
                    StudyCard(front: "ありがとう", back: "thank you", category: .review),
                    StudyCard(front: "本 (ほん)", back: "book", category: .review)
                ]
            ),
            StudyDeck(
                name: "Biology",
                cards: [
                    StudyCard(front: "What is the powerhouse of the cell?", back: "The mitochondrion", category: .new),
                    StudyCard(front: "What is photosynthesis?", back: "The process by which plants convert light energy into chemical energy", category: .learning),
                    StudyCard(front: "What is osmosis?", back: "The movement of water across a selectively permeable membrane", category: .review),
                    StudyCard(front: "What molecule carries genetic information?", back: "DNA", category: .review)
                ]
            )
        ]

        for deck in exampleDecks {
            context.insert(deck)
            for card in deck.cards {
                context.insert(card)
            }
        }
        try context.save()
    }
}
