//
//  CardPracticeProgress.swift
//  Memo
//

import Foundation

/// A card's standing against its practice target.
///
/// A resolved snapshot rather than something read off the card directly: the
/// target may come from the card or from the app-wide setting, and "tracking is
/// off" is a real state that several places need to agree on.
struct CardPracticeProgress: Equatable {

    /// Consecutive correct answers so far.
    let completed: Int

    /// Correct answers needed. Zero means progress is not tracked at all.
    let target: Int

    /// Whether this card records progress. A target of zero turns it off.
    var isTracked: Bool { target > 0 }

    var isFulfilled: Bool { isTracked && completed >= target }

    /// 0...1, or zero when untracked so callers need no special case.
    var fraction: Double {
        guard isTracked else { return 0 }
        return min(1, Double(completed) / Double(target))
    }

    /// "3 / 10", or nil when untracked.
    var shortDescription: String? {
        isTracked ? "\(min(completed, target))/\(target)" : nil
    }
}

/// Applies practice outcomes to a card's stored progress.
///
/// Separate from ``PracticeSession``, which owns only the transient run: this
/// writes to the card and therefore to the store.
enum CardPracticeProgressRecorder {

    /// Records an outcome against `card`.
    ///
    /// Correct advances by one, wrong does what `penalty` says, and skipping
    /// changes nothing — a deferred card has not been answered. A target of
    /// zero is left entirely alone, so turning tracking off does not quietly
    /// wipe progress the user may want back.
    ///
    /// Any Review Schedule checkpoint already passed is applied first, so the
    /// answer counts for the period it falls in. A card that reaches its
    /// target for the first time starts its Review Schedule.
    static func record(
        _ outcome: PracticeSession.Outcome,
        on card: Card,
        target: Int,
        penalty: PracticeErrorPenalty,
        schedule: ReviewScheduleSettings? = nil,
        now: Date = Date()
    ) {
        guard outcome != .skipped else { return }

        if let schedule { ReviewScheduler.update(card, schedule: schedule, now: now) }
        card.lastAnsweredAt = now

        guard target > 0 else { return }

        switch outcome {
        case .correct:
            card.practiceProgress = min(card.practiceProgress + 1, target)
        case .incorrect:
            switch penalty {
            case .none:     break
            case .decrease: card.practiceProgress = max(0, card.practiceProgress - 1)
            case .reset:    card.practiceProgress = 0
            }
        case .skipped:
            break
        }

        ReviewScheduler.noteProgress(of: card, target: target, now: now)
    }

    /// Takes `card` straight to the target: the user is saying they know it,
    /// without answering it that many times. A target of zero is left alone,
    /// as it is for any other outcome.
    static func complete(
        _ card: Card,
        target: Int,
        schedule: ReviewScheduleSettings? = nil,
        now: Date = Date()
    ) {
        if let schedule { ReviewScheduler.update(card, schedule: schedule, now: now) }
        card.lastAnsweredAt = now

        guard target > 0 else { return }
        card.practiceProgress = target
        ReviewScheduler.noteProgress(of: card, target: target, now: now)
    }
}

/// What one practice run changed on its cards, kept so the run can be taken
/// back from the results screen.
///
/// Holds each card as it was before the run first changed it. Only what
/// answering writes is kept: bookmarks and edits made during the run are the
/// user's own doing and stay.
struct PracticeUndo {

    private struct Saved {
        let card: Card
        let practiceProgress: Int
        let lastAnsweredAt: Date?
        let isReviewScheduleEnabled: Bool
        let learnedAt: Date?
        let reviewCheckedAt: Date?
    }

    private var saved: [ObjectIdentifier: Saved] = [:]

    /// Whether the run has changed anything that could be taken back.
    var isEmpty: Bool { saved.isEmpty }

    /// Call before the run changes `card`. Only the first call for a card
    /// counts, so a card answered twice goes back to how it started.
    mutating func save(_ card: Card) {
        let key = ObjectIdentifier(card)
        guard saved[key] == nil else { return }

        saved[key] = Saved(
            card: card,
            practiceProgress: card.practiceProgress,
            lastAnsweredAt: card.lastAnsweredAt,
            isReviewScheduleEnabled: card.isReviewScheduleEnabled,
            learnedAt: card.learnedAt,
            reviewCheckedAt: card.reviewCheckedAt
        )
    }

    /// Puts every card back as it was, and forgets them.
    mutating func restore() {
        for state in saved.values {
            let card = state.card
            card.practiceProgress = state.practiceProgress
            card.lastAnsweredAt = state.lastAnsweredAt
            card.isReviewScheduleEnabled = state.isReviewScheduleEnabled
            card.learnedAt = state.learnedAt
            card.reviewCheckedAt = state.reviewCheckedAt
        }
        saved = [:]
    }
}
