//
//  LessonModeView.swift
//  DictionaryApp
//
//  «Крупный режим»: the word in huge letters for a lesson. The screen stays
//  on while it is open; tap anywhere or the cross to close.
//

import SwiftUI
import UIKit

struct LessonModeView: View {
    let entry: Entry

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let headword = entry.displayHeadword
        ZStack(alignment: .topTrailing) {
            Ink.paper.ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer(minLength: 0)

                Text(headword)
                    .font(entry.isRussianHeadword
                          ? InkFont.serif(96, .semibold)
                          : InkFont.chinese(180))
                    .foregroundStyle(Ink.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.2)

                if let pinyin = entry.displayPinyin, !pinyin.isEmpty {
                    PinyinText(pinyin)
                        .font(InkFont.serif(52, .semibold, italic: true))
                        .lineLimit(2)
                        .minimumScaleFactor(0.3)
                        .multilineTextAlignment(.center)
                }

                Text(InkFont.mixed(WordSharing.gloss(of: entry, limit: 140), size: 30))
                    .foregroundStyle(Ink.inkSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(4)
                    .minimumScaleFactor(0.5)
                    .padding(.top, 6)

                Spacer(minLength: 0)

                if let speakable = entry.speakableText {
                    SpeakButton(text: speakable, width: 64)
                        .scaleEffect(1.5)
                        .padding(.bottom, 24)
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(Ink.mutedSoft)
                    .frame(width: 56, height: 56)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(8)
            .accessibilityLabel("Закрыть")
        }
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            SpeechService.shared.stop()
        }
    }
}
