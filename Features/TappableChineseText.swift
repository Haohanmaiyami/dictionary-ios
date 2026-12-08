//
//  TappableChineseText.swift
//  DictionaryApp
//
//  Chinese text cut into words (POST /api/segment). Tap a word to open its
//  card from the bottom. While the cut is loading, or if it fails, the plain
//  text is shown, so the screen never gets worse than before.
//

import SwiftUI

struct TappableChineseText: View {
    let text: String
    var fontSize: CGFloat = 22
    var bold = false
    var showsPinyin = true
    /// Called with true once the text is cut into words, false while it is not.
    var onSegmented: ((Bool) -> Void)? = nil

    @State private var tokens: [SegmentToken]?
    @State private var selected: SelectedWord?

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .task(id: text) { await load() }
            .sheet(item: $selected) { word in
                WordCardSheet(word: word)
            }
    }

    @ViewBuilder
    private var content: some View {
        if let tokens {
            WordFlowLayout(spacing: 3, lineSpacing: showsPinyin ? 10 : 8) {
                ForEach(Array(tokens.enumerated()), id: \.offset) { _, token in
                    tokenView(token)
                }
            }
        } else {
            Text(InkFont.mixed(text, size: fontSize, weight: bold ? .semibold : .medium, relativeTo: .title3))
                .foregroundStyle(Ink.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func tokenView(_ token: SegmentToken) -> some View {
        if token.isWord {
            Button {
                selected = SelectedWord(text: token.text, pinyin: token.pinyin.joined())
            } label: {
                wordLabel(token)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(token.text)
            .accessibilityHint("Показать перевод слова")
        } else {
            Text(InkFont.mixed(token.text, size: fontSize, weight: bold ? .semibold : .medium, relativeTo: .title3))
                .foregroundStyle(Ink.ink)
        }
    }

    private func wordLabel(_ token: SegmentToken) -> some View {
        VStack(spacing: 1) {
            if showsPinyin, !token.pinyin.isEmpty {
                PinyinText(token.pinyin.joined())
                    .font(InkFont.serif(11, relativeTo: .caption2))
                    .foregroundStyle(Ink.muted)
            }
            Text(token.text)
                .font(InkFont.chinese(fontSize, bold: bold))
                .foregroundStyle(Ink.ink)
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 2)
        .background(RoundedRectangle(cornerRadius: 6).fill(Ink.segment.opacity(0.7)))
        .contentShape(Rectangle())
    }

    private func load() async {
        tokens = nil
        onSegmented?(false)
        guard text.unicodeScalars.contains(where: { $0.properties.isIdeographic }) else { return }
        do {
            let result = try await APIService.shared.segment(text: text)
            // The pieces must rebuild the text exactly; otherwise keep the plain text.
            guard !Task.isCancelled, result.map(\.text).joined() == text else { return }
            tokens = result
            onSegmented?(true)
        } catch {
            // Keep the plain text: the cut is an extra, not a requirement.
        }
    }
}

/// Lays the words out in lines, like text, wrapping at the available width.
struct WordFlowLayout: Layout {
    var spacing: CGFloat = 3
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(maxWidth: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(maxWidth: bounds.width, subviews: subviews)
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func arrange(maxWidth: CGFloat, subviews: Subviews) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            frames.append(CGRect(x: x, y: y, width: size.width, height: size.height))
            usedWidth = max(usedWidth, x + size.width)
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }

        let height = frames.isEmpty ? 0 : y + lineHeight
        let width = maxWidth.isFinite ? maxWidth : usedWidth
        return (frames, CGSize(width: width, height: height))
    }
}
