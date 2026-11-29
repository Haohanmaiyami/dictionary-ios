//
//  WordSharing.swift
//  DictionaryApp
//
//  «Поделиться»: the word as text plus a picture card, and the share sheet.
//

import SwiftUI
import UIKit

enum WordSharing {
    /// Short plain-text gloss of an entry: the first meaning, without markup.
    static func gloss(of entry: Entry, limit: Int = 160) -> String {
        let raw = entry.isRussianHeadword ? entry.previewText : (entry.ru ?? "")
        var text = InkText.withoutDSLEscapes(raw)
            .replacingOccurrences(of: "<br>", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let firstLine = text.split(separator: "\n", omittingEmptySubsequences: true).first {
            text = String(firstLine).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text.count > limit ? String(text.prefix(limit)).trimmingCharacters(in: .whitespaces) + "…" : text
    }

    static func text(for entry: Entry) -> String {
        var lines: [String] = []
        let headword = entry.displayHeadword
        if let pinyin = entry.displayPinyin, !pinyin.isEmpty {
            lines.append("\(headword) — \(pinyin)")
        } else {
            lines.append(headword)
        }
        let gloss = gloss(of: entry, limit: 400)
        if !gloss.isEmpty { lines.append(gloss) }
        lines.append("")
        lines.append("Вэнь · китайско-русский словарь")
        return lines.joined(separator: "\n")
    }

    /// The card is drawn in the light theme, so it looks the same everywhere.
    @MainActor
    static func image(for entry: Entry) -> UIImage? {
        let renderer = ImageRenderer(content:
            WordShareCard(entry: entry)
                .environment(\.colorScheme, .light)
        )
        renderer.scale = 3
        return renderer.uiImage
    }
}

private struct WordShareCard: View {
    let entry: Entry

    var body: some View {
        let hanzi = entry.displayHeadword
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("汉俄词典")
                    .font(InkFont.chinese(15))
                    .tracking(2)
                    .foregroundStyle(Ink.cinnabar)
                Spacer()
                InkSeal(text: "文", size: 26)
            }

            Spacer(minLength: 6)

            Text(hanzi)
                .font(entry.isRussianHeadword
                      ? InkFont.serif(40, .semibold)
                      : InkFont.chinese(hanzi.count > 3 ? 56 : 88))
                .foregroundStyle(Ink.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.4)

            if let pinyin = entry.displayPinyin, !pinyin.isEmpty {
                Text(PinyinColorizer.attributed(pinyin))
                    .font(InkFont.serif(26, .semibold, italic: true))
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
            }

            Rectangle().fill(Ink.line).frame(height: 1)

            Text(InkFont.mixed(WordSharing.gloss(of: entry, limit: 180), size: 19))
                .foregroundStyle(Ink.inkSecondary)
                .lineLimit(5)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 6)

            Text("Вэнь · китайско-русский словарь")
                .font(InkFont.serif(12, italic: true))
                .foregroundStyle(Ink.muted)
        }
        .padding(26)
        .frame(width: 360, height: 360, alignment: .leading)
        .background(Ink.paper)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
