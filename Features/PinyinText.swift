//
//  PinyinText.swift
//  DictionaryApp
//
//  Pinyin with coloured tones (1 red, 2 green, 3 blue, 4 purple, neutral grey).
//  The setting «Цвета тонов» turns the colours off. Font, base colour and
//  line limit come from the caller, as with Text.
//

import SwiftUI

struct PinyinText: View {
    let text: String

    @AppStorage(WenSettings.toneColorsKey) private var colored = true

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(colored ? PinyinColorizer.attributed(text) : AttributedString(text))
    }
}
