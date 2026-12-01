//
//  PracticeView.swift
//  Memo
//
//  Created by Francisco Javier García Gutiérrez on 2024/01/25.
//

import SwiftUI
import SwiftData

struct PracticeView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AudioPlayer.self) private var player
    @Environment(PracticeSettingsStore.self) private var store

    /// Where the run's cards come from: one deck, or several.
    let source: PracticeSource

    /// Captured when the run starts, so changing options mid-run cannot
    /// reshape a session already in progress.
    let settings: PracticeSettings

    @State private var session: PracticeSession

    @State private var flip = false
    @State private var offset: CGSize = .zero
    @State private var interactivity: CardInteractivity = [.flipTap, .flipDrag]

    @State private var hasBeenFlipped = false
    @State private var isRevealed = false
    @State private var cardScale: CGFloat = 0
    @State private var showHint = false
    @State private var editingCard: Card?

    /// Set while one card makes way for the next, so the outgoing card turning
    /// back over does not play its audio on the way out.
    @State private var isChangingCard = false

    /// Whether the card in front of you has finished arriving. Every way of
    /// answering, skipping or flipping waits for it, so a quick second tap
    /// cannot land on the next card while it is still on its way in.
    @State private var isCardSettled = false

    /// The run's recordings, read ahead in the background when it starts so
    /// that playing one never waits on the disk.
    @State private var audioCache: [UUID: Data] = [:]

    /// The cards as they were before this run answered them, for Discard.
    @State private var undo = PracticeUndo()

    @State private var isConfirmingEnd = false

    init(deck: Deck, settings: PracticeSettings) {
        self.init(source: .deck(deck), settings: settings)
    }

    init(source: PracticeSource, settings: PracticeSettings) {
        self.source = source
        self.settings = settings
        // Seeded through `State(initialValue:)` rather than by assigning the
        // wrapped value, which would re-plan on every view re-init while
        // SwiftUI kept only the first result.
        _session = State(initialValue: PracticeSession(cards: source.cards(settings: settings)))
    }

    /// Which way round the current card is, per the inverse setting.
    private var faces: CardFaces? {
        session.currentCard.map { CardFaces(card: $0, inverted: settings.isInverted) }
    }

    var body: some View {
        Group {
            if session.isFinished {
                PracticeResultsView(
                    session: session,
                    practiceTarget: settings.resolvedPracticeTarget,
                    onPracticeAgain: practiceAgain,
                    onDone: { dismiss() },
                    onDiscard: undo.isEmpty ? nil : discardRun
                )
            } else {
                practiceContent
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        // Leaving mid-run goes through End, which asks first. Hiding the back
        // button also turns off the edge swipe that would skip the question.
        .navigationBarBackButtonHidden(!session.isFinished)
        .alert("End Practice?", isPresented: $isConfirmingEnd) {
            Button("Keep Practising", role: .cancel) {}
            Button("End Practice", role: .destructive, action: endEarly)
        } message: {
            Text("The cards you haven't answered will count as skipped.")
        }
        .onDisappear { player.stop() }
        .task(id: session.cards.map(\.uuid)) { await preloadAudio() }
    }

    // MARK: - Practising

    private var practiceContent: some View {

        VStack(spacing: 0) {
            Spacer()

            CardView(
                flip: $flip,
                frontView: frontView,
                backView: backView,
                interactivity: $interactivity,
                offset: $offset,
                scale: $cardScale,
                flipAngle: 180,
                onFlip: onFlip,
                onRelease: onRelease
            )
            .onAppear(perform: showCard)
            .allowsHitTesting(isCardSettled)

            currentCardProgress
                .padding(.top, 20)

            // Under the card rather than in the navigation bar: it acts on the
            // card in front of you, and up there it sat next to Edit, away
            // from everything else you do with a card.
            HStack(spacing: 12) {
                Button {
                    session.currentCard?.isBookmarked.toggle()
                } label: {
                    Label(
                        isCurrentCardBookmarked ? "Bookmarked" : "Bookmark",
                        systemImage: isCurrentCardBookmarked ? "bookmark.fill" : "bookmark"
                    )
                }
                .tint(isCurrentCardBookmarked ? .orange : nil)
                .disabled(session.currentCard == nil)

                if hasHintForVisibleFace {
                    Button {
                        showHint.toggle()
                    } label: {
                        Label("Show hint", systemImage: "questionmark.circle")
                    }
                }

                if let audio = visibleHintAudio {
                    CardAudioButton(
                        id: audio.uuid.uuidString,
                        data: { sound(of: audio) },
                        size: 22,
                        label: "Hint"
                    )
                }
            }
            .buttonStyle(.bordered)
            .padding(.top, 16)

            Spacer()

            HStack(spacing: 14) {
                CircleButtonView(
                    iconName: "forward.fill",
                    label: "Skip card",
                    buttonColor: .accentColor,
                    isEnabled: session.canSkip && isCardSettled,
                    action: { skipCard() }
                )

                // Holding either button offers the answers the deck's options
                // do not give by default, so one card can be treated
                // differently without leaving the run to change a setting.
                CircleButtonView(
                    iconName: "xmark",
                    label: "Mark incorrect",
                    buttonColor: .red,
                    isEnabled: hasBeenFlipped && isCardSettled,
                    held: incorrectAlternatives,
                    heldNote: incorrectNote,
                    action: { finishCard(.incorrect) }
                )

                CircleButtonView(
                    iconName: "checkmark",
                    label: "Mark correct",
                    buttonColor: .green,
                    isEnabled: hasBeenFlipped && isCardSettled,
                    held: correctAlternatives,
                    heldNote: correctNote,
                    action: { finishCard(.correct) }
                )

                CircleButtonView(
                    iconName: "arrow.2.squarepath",
                    label: "Flip card",
                    buttonColor: .accentColor,
                    isEnabled: isCardSettled,
                    action: { flip.toggle() }
                )
            }
            .padding(.bottom, 32)
        }
        .sheet(item: $editingCard) { card in
            CardEditorView(
                title: "Edit Card",
                saveTitle: "Save",
                practiceTarget: settings.resolvedPracticeTarget,
                draft: CardDraft(card: card)
            ) { draft in
                draft.apply(to: card)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    isConfirmingEnd = true
                } label: {
                    Label("End Practice", systemImage: "xmark")
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editingCard = session.currentCard
                } label: {
                    Label("Edit Card", systemImage: "square.and.pencil")
                }
                .disabled(session.currentCard == nil)
            }

            ToolbarItem(placement: .principal) {
                // Given an explicit width: a linear ProgressView in the
                // navigation bar's principal slot otherwise collapses to
                // almost nothing, which is why it read as "not working".
                VStack(spacing: 2) {
                    ProgressView(value: session.progress)
                        .progressViewStyle(.linear)
                        .frame(width: 150)

                    Text("\(session.resolvedCount) / \(session.totalCount)")
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Card \(session.resolvedCount + 1) of \(session.totalCount)")
            }

        }
    }

    /// The face revealed by flipping: the answer.
    private var frontView: some View {
        cardFace(text: faces?.answerText ?? "", hint: faces?.answerHint ?? "", slot: faces?.answerSlot)
    }

    /// The face shown first: the prompt.
    private var backView: some View {
        cardFace(text: faces?.promptText ?? "", hint: faces?.promptHint ?? "", slot: faces?.promptSlot)
    }

    private func cardFace(text: String, hint: String, slot: AudioSlot?) -> some View {
        VStack(spacing: 10) {
            Text(text)
                // Roughly twice the body text this used to use. Short entries —
                // a word, a character — get the whole size; long ones shrink to
                // fit rather than spilling out of a card this size.
                .font(.largeTitle)
                .bold()
                .multilineTextAlignment(.center)
                // Imported material runs long — a term over its reading, a
                // translation over its gloss — so shrink rather than truncate.
                .minimumScaleFactor(0.4)

            if showHint, !hint.isEmpty {
                // Scaled up too, but less: a hint is secondary to the card.
                Text(hint)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
            }
        }
        // Inset before the fixed frame, so the text is laid out in the card
        // minus this margin and never runs into its edges.
        .padding(Self.cardTextInset)
        .frame(width: Self.cardSize.width, height: Self.cardSize.height)
        // The colour of the deck the card belongs to, which in a run drawn
        // from several decks changes from card to card.
        .background(session.currentCard?.deck?.color ?? .white)
        .foregroundStyle(session.currentCard?.deck?.contrastingTextColor ?? .black)
        // Stops this side's audio, or plays it again.
        .overlay(alignment: .topTrailing) {
            if let audio = currentAudio(slot) {
                CardAudioButton(
                    id: audio.uuid.uuidString,
                    data: { sound(of: audio) },
                    style: .onCard,
                    size: 32
                )
                .buttonStyle(.plain)
                .padding(8)
            }
        }
    }

    // MARK: - Audio

    /// Reads every recording the run's cards have, off the main thread.
    private func preloadAudio() async {
        let wanted = session.cards
            .flatMap { $0.audios ?? [] }
            .filter { !$0.isDeleted && audioCache[$0.uuid] == nil }
            .map(\.persistentModelID)
        guard !wanted.isEmpty else { return }

        let preloader = AudioPreloader(modelContainer: modelContext.container)
        let loaded = await preloader.load(wanted)
        audioCache.merge(loaded) { current, _ in current }

        // The first card was shown before its recording could be read; it
        // plays now, unless something else already is.
        if player.playingID == nil {
            playVisibleSide()
        }
    }

    /// A recording's sound: from the cache when it has been read ahead, from
    /// the store otherwise.
    private func sound(of audio: CardAudio) -> Data? {
        audioCache[audio.uuid] ?? audio.data
    }

    private func currentAudio(_ slot: AudioSlot?) -> CardAudio? {
        guard let slot else { return nil }
        return session.currentCard?.audio(for: slot)
    }

    /// The recorded hint for whichever side is facing the user.
    private var visibleHintAudio: CardAudio? {
        guard let faces else { return nil }
        return currentAudio(isRevealed ? faces.answerHintSlot : faces.promptHintSlot)
    }

    /// Plays the audio of the side now facing the user, if the playback
    /// setting says it should play by itself. Either way, whatever was
    /// playing stops: a side being shown ends the last side's audio and any
    /// hint.
    private func playVisibleSide() {
        player.stop()

        guard !isChangingCard,
              let faces,
              store.settings.audioPlayback.playsAutomatically(headphonesConnected: AudioRoute.hasHeadphones),
              let audio = currentAudio(isRevealed ? faces.answerSlot : faces.promptSlot),
              // Only what has been read ahead: a side shown before its
              // recording has loaded stays quiet rather than stall the flip.
              // Its button still plays it.
              let data = audioCache[audio.uuid]
        else { return }

        player.play(data, id: audio.uuid.uuidString, trigger: .automatic)
    }

    /// Bookmarking here changes later runs, not this one: the cards of a run
    /// are settled when it starts.
    private var isCurrentCardBookmarked: Bool {
        session.currentCard?.isBookmarked ?? false
    }

    // MARK: - Card metrics

    /// Matches ``CardView``'s own frame.
    private static let cardSize = CGSize(width: 200, height: 300)

    /// Keeps the text off the card's edges.
    private static let cardTextInset: CGFloat = 16

    /// Whether the side currently facing the user carries a hint.
    private var hasHintForVisibleFace: Bool {
        guard let faces else { return false }
        return isRevealed ? faces.hasAnswerHint : faces.hasPromptHint
    }

    // MARK: - Held answers

    /// With tracking off there is no progress for any of these to change.
    private var tracksProgress: Bool { settings.resolvedPracticeTarget > 0 }

    private var currentProgress: Int {
        max(0, session.currentCard?.practiceProgress ?? 0)
    }

    /// How far the card in front of you is towards its target, such as
    /// "3/10", green with a tick once it is learned. Nothing when progress is
    /// off.
    @ViewBuilder
    private var currentCardProgress: some View {
        if let card = session.currentCard,
           let description = settings.progress(for: card).shortDescription {
            let isLearned = settings.progress(for: card).isFulfilled

            Label {
                Text(description)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            } icon: {
                Image(systemName: isLearned ? "checkmark.circle.fill" : "chart.bar.fill")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isLearned ? Color.green : Color.secondary)
            .animation(.default, value: description)
            .accessibilityLabel(
                isLearned
                    ? String(localized: "Learned, \(description)")
                    : String(localized: "Progress \(description)")
            )
        }
    }

    /// Said in place of options that would change nothing, so holding a
    /// button always answers with something and never looks broken.
    private var trackingOffNote: String {
        switch source {
        case .deck:
            String(localized: "Progress is off for this deck: its practice target is 0.")
        case .decks:
            String(localized: "Progress is off for Quick Practice: its practice target is 0.")
        }
    }

    private var correctNote: String? {
        guard tracksProgress else { return trackingOffNote }

        return currentProgress >= settings.resolvedPracticeTarget
            ? String(localized: "This card has already reached the target.")
            : nil
    }

    private var correctAlternatives: [CircleButtonView.HeldAction] {
        guard correctNote == nil else { return [] }

        return [
            CircleButtonView.HeldAction(
                title: String(localized: "Mark as Learned"),
                systemImage: "checkmark.seal"
            ) {
                finishCard(.correct, completing: true)
            }
        ]
    }

    /// At zero every wrong-answer behaviour comes to the same thing.
    private var incorrectNote: String? {
        guard tracksProgress else { return trackingOffNote }

        return currentProgress == 0
            ? String(localized: "This card's progress is already zero.")
            : nil
    }

    private var incorrectAlternatives: [CircleButtonView.HeldAction] {
        guard incorrectNote == nil else { return [] }

        return settings.errorPenalty.alternatives.map { penalty in
            CircleButtonView.HeldAction(title: penalty.title, systemImage: penalty.systemImage) {
                finishCard(.incorrect, penalty: penalty)
            }
        }
    }

    // MARK: - Flow

    /// Records an outcome for the current card, then either deals the next one
    /// or lets the session fall through to the results screen.
    ///
    /// - Parameters:
    ///   - penalty: What a wrong answer does this once, in place of the
    ///     deck's own option.
    ///   - completing: Takes a correct answer straight to the target.
    private func finishCard(
        _ outcome: PracticeSession.Outcome,
        penalty: PracticeErrorPenalty? = nil,
        completing: Bool = false
    ) {
        // Disabling the buttons takes effect on the next frame; this does not.
        guard isCardSettled else { return }

        // Recorded before the session advances, while the answered card is
        // still the current one.
        if let card = session.currentCard {
            undo.save(card)
            if completing {
                CardPracticeProgressRecorder.complete(
                    card,
                    target: settings.resolvedPracticeTarget,
                    schedule: store.reviewSchedule
                )
            } else {
                CardPracticeProgressRecorder.record(
                    outcome,
                    on: card,
                    target: settings.resolvedPracticeTarget,
                    penalty: penalty ?? settings.errorPenalty,
                    schedule: store.reviewSchedule
                )
            }
        }

        hideCard {
            session.record(outcome)
            if !session.isFinished { prepareNextCard() }
        }
    }

    /// Sends the current card to the back of the deck and deals the next one.
    ///
    /// Distinct from answering: the card is deferred, not settled, so it does
    /// not move the progress bar and the session cannot end on a skip.
    private func skipCard() {
        guard session.canSkip, isCardSettled else { return }

        hideCard {
            session.record(.skipped)
            // The run may have been ended while the card was on its way out.
            if !session.isFinished { prepareNextCard() }
        }
    }

    private func prepareNextCard() {
        offset = .zero
        hasBeenFlipped = false
        showHint = false
        interactivity.insert(.flipTap)
        interactivity.insert(.flipDrag)
        showCard()
    }

    /// Leaves the run for its results, the cards not yet answered counted as
    /// skipped.
    private func endEarly() {
        player.stop()
        isCardSettled = false
        session.endEarly()
    }

    /// Takes back everything this run did to its cards, then leaves.
    private func discardRun() {
        undo.restore()
        dismiss()
    }

    private func practiceAgain() {
        undo = PracticeUndo()
        session.restart(with: source.cards(settings: settings))
        offset = .zero
        hasBeenFlipped = false
        isRevealed = false
        showHint = false
        interactivity = [.flipTap, .flipDrag]
        showCard()
    }

    private func onFlip(isRevealed: Bool) {
        let isNewSide = self.isRevealed != isRevealed
        self.isRevealed = isRevealed

        if isNewSide { playVisibleSide() }

        if isRevealed {
            interactivity.remove(.flipDrag)
            interactivity.insert(.horizontalDrag)
            hasBeenFlipped = true
        } else {
            interactivity.remove(.horizontalDrag)
            interactivity.insert(.flipDrag)
        }
    }

    private func onRelease(isRevealed: Bool) {
        guard isRevealed else { return }

        if offset.width > 100 {
            finishCard(.correct)
        } else if offset.width < -100 {
            finishCard(.incorrect)
        } else {
            withAnimation { offset = .zero }
        }
    }

    // MARK: - Card animation

    private func showCard() {
        isChangingCard = false
        playVisibleSide()

        withAnimation(.spring(response: 0.5, dampingFraction: 0.6), completionCriteria: .logicallyComplete) {
            cardScale = 1
        } completion: {
            // Only if no other change began meanwhile.
            if !isChangingCard { isCardSettled = true }
        }
    }

    private func hideCard(completion: @escaping () -> Void) {
        isCardSettled = false
        isChangingCard = true
        player.stop()

        if isRevealed { flip = true }

        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
            cardScale = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: completion)
    }
}

/// A round, tinted action button.
///
/// These live in the content area rather than in a toolbar. The colours carry
/// meaning here — green is correct, red is wrong — and iOS 26 groups adjacent
/// toolbar buttons into a single glass container, which merges them into one
/// pill and flattens their tints. Keeping them out of the bar preserves the
/// semantics and avoids custom shapes sitting on top of the bar's material.
struct CircleButtonView: View {

    /// Something else the button can do, offered when it is held.
    struct HeldAction: Identifiable {
        let id = UUID()
        let title: String
        let systemImage: String
        let action: () -> Void

        init(title: String, systemImage: String, action: @escaping () -> Void) {
            self.title = title
            self.systemImage = systemImage
            self.action = action
        }
    }

    let iconName: String
    let label: LocalizedStringKey
    let buttonColor: Color
    let isEnabled: Bool

    /// Shown in a menu that grows out of the button when it is held. A tap
    /// still does the button's own action.
    var held: [HeldAction] = []

    /// Shown in that menu when there is nothing to offer, to say why.
    var heldNote: String?

    let action: () -> Void

    var body: some View {
        Group {
            if held.isEmpty, heldNote == nil {
                Button(action: action) { face }
            } else {
                Menu {
                    if let heldNote {
                        // Plain text in a menu is shown as a line that cannot
                        // be chosen.
                        Text(heldNote)
                    }

                    ForEach(held) { item in
                        Button(action: item.action) {
                            Label(item.title, systemImage: item.systemImage)
                        }
                    }
                } label: {
                    face
                } primaryAction: {
                    action()
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        // These controls are icon-only, so they carry no implicit label.
        .accessibilityLabel(label)
    }

    private var face: some View {
        Image(systemName: iconName)
            .font(.title3)
            .foregroundStyle(.white)
            .frame(width: 60, height: 60)
            .background(isEnabled ? buttonColor : Color.gray.opacity(0.5))
            .clipShape(Circle())
    }
}

#Preview {
    let container = PreviewData.container()
    return NavigationStack {
        PracticeView(deck: PreviewData.sampleDeck(in: container), settings: .default)
    }
    .modelContainer(container)
    .environment(AudioPlayer())
    .environment(PracticeSettingsStore(
        defaults: UserDefaults(suiteName: "preview.practice.settings")!
    ))
}
