//
//  WordCardSheet.swift
//  DictionaryApp
//
//  The card that rises from the bottom when a word is tapped: the word with
//  coloured pinyin and a voice button, a short translation from the
//  dictionary, and three actions (favourite, open the article, copy).
//  Nothing happens until the word is tapped, and the tap never leaves the screen.
//

import SwiftUI
import UIKit

struct SelectedWord: Identifiable {
    let id = UUID()
    let text: String
    /// Pinyin from the cut, used until the dictionary entry brings its own.
    let pinyin: String
}

struct WordCardSheet: View {
    let word: SelectedWord

    private enum LoadState {
        case loading
        case found(Entry)
        case notFound
        case failed(String)
    }

    @State private var state: LoadState = .loading
    @State private var copied = false
    @ObservedObject private var favorites = FavoritesStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    Rectangle().fill(Ink.lineSoft).frame(height: 1)
                    details
                    actions
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Ink.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Закрыть") { dismiss() }
                        .foregroundStyle(Ink.ink)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .task { await load() }
    }

    // MARK: Parts

    private var entry: Entry? {
        if case let .found(entry) = state { return entry }
        return nil
    }

    private var pinyinText: String {
        let fromEntry = entry?.displayPinyin?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return fromEntry.isEmpty ? word.pinyin : fromEntry
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(word.text)
                    .font(InkFont.chinese(44))
                    .foregroundStyle(Ink.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if !pinyinText.isEmpty {
                    PinyinText(pinyinText)
                        .font(InkFont.serif(20, .medium, italic: true, relativeTo: .title3))
                        .foregroundStyle(Ink.muted)
                }
            }
            Spacer(minLength: 8)
            if let speakable = SpeechService.speakableWord(word.text) {
                SpeakButton(text: speakable, width: 48)
            }
        }
    }

    @ViewBuilder
    private var details: some View {
        switch state {
        case .loading:
            HStack(spacing: 10) {
                ProgressView()
                Text("Ищу в словаре…")
                    .font(InkFont.serif(15, italic: true, relativeTo: .subheadline))
                    .foregroundStyle(Ink.muted)
            }
        case let .found(entry):
            VStack(alignment: .leading, spacing: 6) {
                if let pos = entry.pos, !pos.isEmpty {
                    Text(pos)
                        .font(InkFont.serif(13, italic: true, relativeTo: .footnote))
                        .foregroundStyle(Ink.muted)
                }
                Text(InkFont.mixed(translation(of: entry), size: 17, relativeTo: .body))
                    .foregroundStyle(Ink.inkSecondary)
                    .lineLimit(10)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .notFound:
            Text("Отдельной статьи для этого слова в словаре нет. Его можно прослушать и скопировать, а целую фразу — перевести во вкладке ИИ.")
                .font(InkFont.serif(15, relativeTo: .subheadline))
                .foregroundStyle(Ink.muted)
                .fixedSize(horizontal: false, vertical: true)
        case let .failed(message):
            VStack(alignment: .leading, spacing: 10) {
                Text(message)
                    .font(InkFont.serif(15, relativeTo: .subheadline))
                    .foregroundStyle(Ink.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Повторить") {
                    Task { await load() }
                }
                .buttonStyle(InkOutlineButtonStyle())
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                if let entry {
                    let isFavorite = favorites.contains(entry)
                    Button {
                        favorites.toggle(entry)
                    } label: {
                        Label(isFavorite ? "В избранном" : "В избранное",
                              systemImage: isFavorite ? "star.fill" : "star")
                    }
                    .buttonStyle(InkOutlineButtonStyle())
                }

                Button {
                    UIPasteboard.general.string = word.text
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                } label: {
                    Label(copied ? "Скопировано" : "Копировать",
                          systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(InkOutlineButtonStyle())
            }

            if let entry {
                NavigationLink {
                    EntryDetailView(entry: entry)
                } label: {
                    Text("Открыть статью")
                }
                .buttonStyle(InkPrimaryButtonStyle())
            }
        }
    }

    // MARK: Data

    private func translation(of entry: Entry) -> String {
        let text = InkText.withoutDSLEscapes(entry.ru ?? "")
            .replacingOccurrences(of: "<br>", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? "Без перевода" : text
    }

    private func load() async {
        state = .loading
        do {
            let results = try await APIService.shared.search(query: word.text, limit: 20).results
            if let match = Self.bestMatch(for: word.text, in: results) {
                state = .found(match)
            } else {
                state = .notFound
            }
        } catch {
            if error is CancellationError { return }
            state = .failed(NetworkErrorPresentation.message(for: error)
                            ?? "Не удалось загрузить перевод. Попробуйте ещё раз.")
        }
    }

    /// The entry whose headword is exactly the tapped word. A headword may list
    /// variants such as «爱 / 愛».
    static func bestMatch(for word: String, in results: [Entry]) -> Entry? {
        results.first { entry in
            !entry.isRussianHeadword && variants(of: entry.hanzi).contains(word)
        }
    }

    private static func variants(of headword: String?) -> [String] {
        guard let headword else { return [] }
        return headword
            .split(whereSeparator: { "/／;；,，、|".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    }
}
