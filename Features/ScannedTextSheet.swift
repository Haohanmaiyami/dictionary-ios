//
//  ScannedTextSheet.swift
//  DictionaryApp
//
//  What the camera read in one block: the text cut into words with pinyin.
//  A tap on a word opens its card (the same one as in the AI tab).
//

import SwiftUI
import UIKit

struct ScannedText: Identifiable {
    let id = UUID()
    let text: String
}

struct ScannedTextSheet: View {
    let scanned: ScannedText
    /// Sends the text to the AI tab; the scanner closes after it.
    var onTranslate: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    /// Only the Chinese of the block, one line per row.
    private var lines: [String] { ChineseText.lines(in: scanned.text) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if lines.isEmpty {
                        Text("Китайский текст не найден. Наведите камеру ближе.")
                            .font(InkFont.serif(16, relativeTo: .body))
                            .foregroundStyle(Ink.muted)
                    }
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        TappableChineseText(text: line, fontSize: 30, showsPinyin: true)
                    }

                    Text("Нажмите на слово, чтобы увидеть перевод.")
                        .font(InkFont.serif(12, italic: true, relativeTo: .caption1))
                        .foregroundStyle(Ink.muted)

                    Rectangle().fill(Ink.lineSoft).frame(height: 1)

                    HStack(spacing: 10) {
                        actionButton(
                            title: copied ? "Скопировано" : "Скопировать",
                            systemImage: copied ? "checkmark" : "doc.on.doc"
                        ) {
                            UIPasteboard.general.string = lines.joined(separator: "\n")
                            copied = true
                        }
                        actionButton(title: "В ИИ-перевод", systemImage: "sparkles") {
                            onTranslate(lines.joined(separator: "\n"))
                        }
                    }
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
    }

    private func actionButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(InkFont.serif(15, .medium, relativeTo: .subheadline))
                .foregroundStyle(Ink.ink)
                .frame(maxWidth: .infinity, minHeight: 44)
                .overlay(Capsule().stroke(Ink.ink, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
