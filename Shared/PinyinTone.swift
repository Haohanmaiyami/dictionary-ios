//
//  PinyinTone.swift
//  Shared by the app and the «Слово дня» widget.
//
//  Splits pinyin into syllables and finds the tone of each one, so that the
//  tone colours of WenPalette can be applied. Understands tone marks (nǐ hǎo),
//  tone numbers (ni3 hao3) and syllables written together (nǐhǎo, māma).
//

import SwiftUI

enum PinyinTone: Int {
    case first = 1, second, third, fourth, neutral
}

enum PinyinColorizer {
    struct Piece: Equatable {
        let text: String
        /// nil for spaces, commas and anything that is not a syllable.
        let tone: PinyinTone?
    }

    // MARK: Tone marks

    private static let marked: [Character: PinyinTone] = {
        var table: [Character: PinyinTone] = [:]
        let rows: [(PinyinTone, String)] = [
            (.first, "āēīōūǖ"), (.second, "áéíóúǘ"),
            (.third, "ǎěǐǒǔǚ"), (.fourth, "àèìòùǜ"),
        ]
        for (tone, letters) in rows {
            for letter in letters { table[letter] = tone }
        }
        return table
    }()

    private static func tone(of character: Character) -> PinyinTone? {
        marked[character]
    }

    private static func isLatinLetter(_ character: Character) -> Bool {
        character.isLetter && character.unicodeScalars.allSatisfy { $0.value < 0x250 }
    }

    private static func isVowel(_ character: Character) -> Bool {
        if marked[character] != nil { return true }
        return "aeiouüêAEIOUÜ".contains(character)
    }

    // MARK: Splitting

    static func pieces(_ text: String) -> [Piece] {
        // Marks like "ǎ" must be single characters ("a" + combining caron is not).
        let characters = Array(text.precomposedStringWithCanonicalMapping)
        var result: [Piece] = []

        func append(_ string: String, _ tone: PinyinTone?) {
            guard !string.isEmpty else { return }
            if let last = result.last, last.tone == tone {
                result[result.count - 1] = Piece(text: last.text + string, tone: tone)
            } else {
                result.append(Piece(text: string, tone: tone))
            }
        }

        var index = 0
        while index < characters.count {
            guard isLatinLetter(characters[index]) else {
                append(String(characters[index]), nil)
                index += 1
                continue
            }
            var end = index
            while end < characters.count, isLatinLetter(characters[end]) { end += 1 }
            let run = Array(characters[index..<end])

            // "ni3": the digit names the tone of the whole run.
            if end < characters.count, let digit = characters[end].wholeNumberValue, (0...5).contains(digit) {
                let tone = (1...4).contains(digit) ? (PinyinTone(rawValue: digit) ?? .neutral) : .neutral
                append(String(run) + String(characters[end]), tone)
                index = end + 1
                continue
            }

            for piece in segments(of: run) { append(piece.text, piece.tone) }
            index = end
        }
        return result
    }

    /// Splits one run of letters at its tone marks.
    private static func segments(of run: [Character]) -> [Piece] {
        let toneIndexes = run.indices.filter { tone(of: run[$0]) != nil }
        guard !toneIndexes.isEmpty else {
            return [Piece(text: String(run), tone: .neutral)]
        }

        var pieces: [Piece] = []
        func add(_ range: Range<Int>, _ tone: PinyinTone) {
            guard !range.isEmpty else { return }
            pieces.append(Piece(text: String(run[range]), tone: tone))
        }

        var cursor = 0
        for (position, toneIndex) in toneIndexes.enumerated() {
            // The syllable starts at its initial consonant(s) and medial vowels.
            var start = toneIndex
            while start > cursor, isVowel(run[start - 1]), tone(of: run[start - 1]) == nil { start -= 1 }
            if start > cursor, !isVowel(run[start - 1]) {
                let pair = start - 2 >= cursor
                    && "hH".contains(run[start - 1])
                    && "zcsZCS".contains(run[start - 2])
                start -= pair ? 2 : 1
            }
            // Letters before it, up to the end of the previous syllable, are neutral.
            add(cursor..<start, .neutral)

            // The tone vowel, the vowels after it, and a final n, ng or r.
            let next = position + 1 < toneIndexes.count ? nextStart(run, after: toneIndex, upTo: toneIndexes[position + 1]) : run.count
            var stop = toneIndex + 1
            while stop < next, isVowel(run[stop]), tone(of: run[stop]) == nil { stop += 1 }
            if stop < next, run[stop] == "n" || run[stop] == "N" {
                stop += 1
                if stop < next, run[stop] == "g" || run[stop] == "G" { stop += 1 }
            } else if stop < next, run[stop] == "r" || run[stop] == "R" {
                stop += 1
            }
            add(start..<stop, tone(of: run[toneIndex]) ?? .neutral)
            cursor = stop
        }
        // Whatever is left, such as the «ma» of «māma», is neutral.
        add(cursor..<run.count, .neutral)
        return pieces
    }

    /// Where the syllable of `nextToneIndex` starts (its initial consonant).
    private static func nextStart(_ run: [Character], after previous: Int, upTo nextToneIndex: Int) -> Int {
        var start = nextToneIndex
        while start > previous + 1, isVowel(run[start - 1]), tone(of: run[start - 1]) == nil { start -= 1 }
        if start > previous + 1, !isVowel(run[start - 1]) {
            let pair = start - 2 > previous
                && "hH".contains(run[start - 1])
                && "zcsZCS".contains(run[start - 2])
            start -= pair ? 2 : 1
        }
        return start
    }

    // MARK: Text

    /// The pinyin with every syllable coloured by its tone.
    static func attributed(_ text: String) -> AttributedString {
        var result = AttributedString()
        for piece in pieces(text) {
            var part = AttributedString(piece.text)
            if let tone = piece.tone {
                part.foregroundColor = WenPalette.tone(tone)
            }
            result.append(part)
        }
        return result
    }
}
