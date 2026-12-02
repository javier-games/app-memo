//
//  PracticeSession.swift
//  Memo
//

import Foundation

/// The state of one run through a deck.
///
/// A value type held as view state: a practice run is transient and must never
/// touch the stored deck. It owns the queue, the tally and the notion of being
/// finished — previously all three were implicit, which is why marking a card
/// correct, wrong or skipped did exactly the same thing and why reaching the
/// end left the screen blank.
struct PracticeSession {

    enum Outcome: Identifiable {
        case correct, incorrect, skipped

        var id: Self { self }
    }

    /// One thing that happened in the run: a card, and what was done with it.
    struct Entry {
        let card: Card
        let outcome: Outcome
    }

    /// A card as the results list it: once, however often it came up.
    struct ReviewedCard: Identifiable {
        let card: Card

        /// How many times this happened to it. Only a skip can repeat.
        let times: Int

        var id: UUID { card.uuid }
    }

    /// The working queue. Skipping reorders this; it never removes anything, so
    /// ``totalCount`` is stable for the whole run.
    private(set) var cards: [Card]

    /// Index of the card on screen. Everything before it has been resolved.
    private(set) var currentIndex: Int = 0

    private(set) var correctCount: Int = 0
    private(set) var incorrectCount: Int = 0

    /// How many times the user skipped during this run.
    ///
    /// Counts skip *actions*, not cards: a skipped card comes back, so the same
    /// card can be deferred more than once and will still end up counted as
    /// correct or wrong. ``correctCount`` plus ``incorrectCount`` always equals
    /// ``totalCount`` at the end; this is separate from that.
    private(set) var skippedCount: Int = 0

    /// Everything that happened, in the order it happened. The tallies above
    /// say how the run went; this says which card each one was, and lets the
    /// results be played back.
    private(set) var log: [Entry] = []

    /// Whether the run was left before every card was answered.
    private(set) var wasEndedEarly = false

    init(cards: [Card]) {
        self.cards = cards
    }

    var outcomes: [Outcome] { log.map(\.outcome) }

    /// The cards that met `outcome`, in the order they first did.
    func reviewedCards(_ outcome: Outcome) -> [ReviewedCard] {
        var order: [UUID] = []
        var found: [UUID: (card: Card, times: Int)] = [:]

        for entry in log where entry.outcome == outcome {
            let id = entry.card.uuid
            if found[id] == nil { order.append(id) }
            found[id] = (entry.card, (found[id]?.times ?? 0) + 1)
        }

        return order.compactMap { id in
            found[id].map { ReviewedCard(card: $0.card, times: $0.times) }
        }
    }

    var totalCount: Int { cards.count }

    /// Cards settled one way or the other. Skipping does not settle a card.
    var resolvedCount: Int { correctCount + incorrectCount }

    var remainingCount: Int { totalCount - resolvedCount }

    /// A run ends when every card has been answered, not when the queue is
    /// exhausted — skipped cards are still owed an answer.
    /// Leaving early ends it too.
    var isFinished: Bool { wasEndedEarly || resolvedCount >= totalCount }

    var currentCard: Card? {
        cards.indices.contains(currentIndex) ? cards[currentIndex] : nil
    }

    /// Fraction of the deck answered, 0...1.
    ///
    /// Driven by cards resolved, so skipping deliberately does not move it: the
    /// card has been deferred, not dealt with. An empty session is complete.
    var progress: Double {
        guard totalCount > 0 else { return 1 }
        return Double(resolvedCount) / Double(totalCount)
    }

    /// Skipping is only meaningful while another unanswered card exists to move
    /// to; with one card left, sending it to the back would just redeal it.
    var canSkip: Bool { !isFinished && remainingCount > 1 }

    /// Records an outcome for the current card.
    mutating func record(_ outcome: Outcome) {
        guard !isFinished else { return }

        // Noted before anything moves, while this is still the card on screen.
        let entry = currentCard.map { Entry(card: $0, outcome: outcome) }

        switch outcome {
        case .correct:
            correctCount += 1
            currentIndex += 1

        case .incorrect:
            incorrectCount += 1
            currentIndex += 1

        case .skipped:
            guard canSkip else { return }
            skippedCount += 1
            moveCurrentCardToBack()
        }

        if let entry { log.append(entry) }
    }

    /// Ends the run where it stands. Every card not yet answered, the one on
    /// screen included, goes down as skipped: it was put off, not got wrong.
    mutating func endEarly() {
        guard !isFinished else { return }

        let unanswered = cards[currentIndex...]
        log += unanswered.map { Entry(card: $0, outcome: .skipped) }
        skippedCount += unanswered.count
        currentIndex = cards.count
        wasEndedEarly = true
    }

    /// Sends the current card to the end of the queue, leaving `currentIndex`
    /// put so the next card slides into its place.
    private mutating func moveCurrentCardToBack() {
        guard cards.indices.contains(currentIndex) else { return }
        cards.append(cards.remove(at: currentIndex))
    }

    /// Starts a fresh run over `cards`.
    ///
    /// Takes the new list rather than reshuffling its own: which cards a run
    /// deals, and in what order, is decided by ``PracticePlanner`` from the
    /// current settings, not by the session.
    mutating func restart(with cards: [Card]) {
        self.cards = cards
        currentIndex = 0
        correctCount = 0
        incorrectCount = 0
        skippedCount = 0
        log = []
        wasEndedEarly = false
    }
}
