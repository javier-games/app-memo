//
//  DecksSettingsView.swift
//  Memo
//

import SwiftUI
import SwiftData

/// The settings that apply to every deck.
///
/// Practice options are not here: each deck has its own, set from its
/// Practice Options panel. What is here is the one choice a deck cannot make
/// for itself, and the export that takes every deck at once.
struct DecksSettingsView: View {

    @Environment(PracticeSettingsStore.self) private var store

    @Query(sort: [SortDescriptor(\Deck.sortIndex), SortDescriptor(\Deck.createdAt)])
    private var decks: [Deck]

    var body: some View {

        @Bindable var store = store

        Form {
            Section {
                Picker("Use This Mode", selection: $store.settings.bookmarkFallbackMode) {
                    ForEach(PracticeMode.fallbacks) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
            } header: {
                Text("When a Mode Has No Cards")
            } footer: {
                Text("For Bookmarked and Review: a deck with no bookmarked cards, or no cards to review, is practised in this mode instead.")
            }

            Section {
                ShareLink(
                    item: ExportedDeckPackage(
                        decks: decks,
                        name: backupName,
                        includingPractice: true
                    ),
                    preview: SharePreview(backupName)
                ) {
                    Label("Back Up Everything", systemImage: "externaldrive")
                }
                .disabled(decks.isEmpty)
            } header: {
                Text("Backup")
            } footer: {
                Text("A zip with every deck, its recordings and your practice: progress, bookmarks, Review Schedule and each deck's practice options. Keep it somewhere safe; importing it into an empty library brings everything back.")
            }

            Section {
                ShareLink(
                    item: allDecksExport,
                    preview: SharePreview(DeckExporter.libraryFileName)
                ) {
                    Label("Export All Decks", systemImage: "square.and.arrow.up")
                }
                .disabled(decks.isEmpty)

                if decks.contains(where: \.hasAudio) {
                    ShareLink(
                        item: ExportedDeckPackage(decks: decks, name: "Memo Decks"),
                        preview: SharePreview("Memo Decks")
                    ) {
                        Label("Export All with Audio", systemImage: "doc.zipper")
                    }
                }
            } header: {
                Text("Export")
            } footer: {
                Text("One JSON file holding every deck, or a zip with the recordings too. Importing it, here or on another device, updates the decks it came from and adds the ones that are missing.")
            }
        }
        .navigationTitle("Decks")
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension DecksSettingsView {

    /// Encoding a handful of strings cannot realistically fail, and a share
    /// sheet is no place to raise it if it somehow did.
    /// Dated, so backups made on different days do not overwrite each other.
    private var backupName: String {
        "Memo Backup \(Date.now.formatted(.iso8601.year().month().day()))"
    }

    private var allDecksExport: ExportedDeckJSON {
        ExportedDeckJSON(
            data: (try? DeckExporter.jsonData(for: decks)) ?? Data(),
            fileName: DeckExporter.libraryFileName
        )
    }
}

#Preview {
    NavigationStack {
        DecksSettingsView()
    }
    .modelContainer(PreviewData.container())
    .environment(PracticeSettingsStore(
        defaults: UserDefaults(suiteName: "preview.practice.settings")!
    ))
}
