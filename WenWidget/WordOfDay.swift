//
//  WordOfDay.swift
//  WenWidget
//
//  «Слово дня»: a new HSK 1–4 word every day, in a small and a medium home
//  screen widget and on the lock screen. Tapping it opens the word in the app
//  (wenapp://word?h=…). Words and glosses are bundled, so it works offline.
//

import SwiftUI
import WidgetKit
import CoreText

// MARK: - Data

struct HSKWord: Decodable, Hashable {
    let h: String   // hanzi
    let p: String   // pinyin
    let r: String   // Russian gloss
    let l: Int      // HSK level 1–4

    static let fallback = HSKWord(h: "你好", p: "nǐ hǎo", r: "здравствуйте", l: 1)
}

enum WordBank {
    private struct File: Decodable { let words: [HSKWord] }

    static let words: [HSKWord] = {
        guard let url = Bundle.main.url(forResource: "hsk_words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data),
              !file.words.isEmpty else { return [HSKWord.fallback] }
        return file.words
    }()

    /// The same word for everyone on the same calendar day; the list cycles
    /// after about five and a half years.
    static func word(on date: Date, calendar: Calendar = .current) -> HSKWord {
        let start = calendar.startOfDay(for: date)
        let reference = Date(timeIntervalSinceReferenceDate: 0)
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: reference), to: start).day ?? 0
        let index = ((days % words.count) + words.count) % words.count
        return words[index]
    }
}

// MARK: - Timeline

struct WordEntry: TimelineEntry {
    let date: Date
    let word: HSKWord
}

struct WordProvider: TimelineProvider {
    func placeholder(in context: Context) -> WordEntry {
        WordEntry(date: Date(), word: .fallback)
    }

    func getSnapshot(in context: Context, completion: @escaping (WordEntry) -> Void) {
        completion(WordEntry(date: Date(), word: context.isPreview ? .fallback : WordBank.word(on: Date())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WordEntry>) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        var entries = [WordEntry(date: now, word: WordBank.word(on: now))]
        let today = calendar.startOfDay(for: now)
        // A week ahead, one entry per midnight, so the word changes on time
        // even if iOS delays the refresh.
        for offset in 1...7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            entries.append(WordEntry(date: day, word: WordBank.word(on: day)))
        }
        let refresh = calendar.date(byAdding: .day, value: 7, to: today) ?? now.addingTimeInterval(6 * 86_400)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}

// MARK: - Widget

struct WordOfDayWidget: Widget {
    let kind = "WenWordOfDay"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WordProvider()) { entry in
            WordOfDayView(entry: entry)
        }
        .configurationDisplayName(WidgetText.name)
        .description(WidgetText.about)
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

enum WidgetText {
    private static var isRussian: Bool {
        Locale.preferredLanguages.first?.hasPrefix("ru") ?? false
    }

    static var name: String { isRussian ? "Слово дня" : "Word of the Day" }
    static var about: String {
        isRussian ? "Новое слово HSK 1–4 каждый день." : "A new HSK 1–4 word every day."
    }
    static var label: String { "СЛОВО ДНЯ" }
}

// MARK: - Fonts

enum WidgetFonts {
    private static let registered: Bool = {
        if let url = Bundle.main.url(forResource: "WenWidgetHanzi", withExtension: "otf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        return true
    }()

    static func chinese(_ size: CGFloat) -> Font {
        _ = registered
        if let font = UIFont(name: "NotoSerifCJKsc-Bold", size: size) { return Font(font as CTFont) }
        return .system(size: size, weight: .bold, design: .serif)
    }

    static func serif(_ size: CGFloat, weight: Font.Weight = .regular, italic: Bool = false) -> Font {
        let font = Font.system(size: size, weight: weight, design: .serif)
        return italic ? font.italic() : font
    }
}

// MARK: - Views

struct WordOfDayView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WordEntry

    var body: some View {
        content
            .widgetURL(WenLink.word(entry.word.h))
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .systemMedium:
            MediumWord(word: entry.word)
        case .accessoryRectangular:
            RectangularWord(word: entry.word)
        case .accessoryInline:
            InlineWord(word: entry.word)
        default:
            SmallWord(word: entry.word)
        }
    }
}

private extension View {
    /// iOS 17 asks for containerBackground; iOS 16 draws the background itself.
    @ViewBuilder
    func wenBackground(_ color: Color) -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(color, for: .widget)
        } else {
            padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(color)
        }
    }
}

/// Hanzi sized to fit: one or two characters are large, longer words shrink.
private struct HanziText: View {
    let hanzi: String
    let size: CGFloat

    private var fitted: CGFloat {
        switch hanzi.count {
        case 1, 2: return size
        case 3: return size * 0.78
        default: return size * 0.62
        }
    }

    var body: some View {
        Text(hanzi)
            .font(WidgetFonts.chinese(fitted))
            .foregroundStyle(WenPalette.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}

private struct LevelBadge: View {
    let level: Int

    var body: some View {
        Text("HSK \(level)")
            .font(WidgetFonts.serif(10.5, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(WenPalette.cinnabar)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .overlay(Capsule().stroke(WenPalette.cinnabar.opacity(0.6), lineWidth: 1))
    }
}

private struct DayLabel: View {
    var body: some View {
        Text(WidgetText.label)
            .font(WidgetFonts.serif(9.5, weight: .semibold))
            .tracking(1.6)
            .foregroundStyle(WenPalette.cinnabar)
    }
}

private struct PinyinLine: View {
    let pinyin: String
    let size: CGFloat

    var body: some View {
        Text(PinyinColorizer.attributed(pinyin))
            .font(WidgetFonts.serif(size, weight: .medium, italic: true))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

private struct SmallWord: View {
    let word: HSKWord

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                DayLabel()
                Spacer(minLength: 4)
                LevelBadge(level: word.l)
            }
            Spacer(minLength: 2)
            HanziText(hanzi: word.h, size: 44)
            PinyinLine(pinyin: word.p, size: 14)
                .padding(.top, 1)
            Text(word.r)
                .font(WidgetFonts.serif(12))
                .foregroundStyle(WenPalette.inkSecondary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .wenBackground(WenPalette.paper)
    }
}

private struct MediumWord: View {
    let word: HSKWord

    var body: some View {
        HStack(spacing: 14) {
            // The hanzi on a copybook cell (米字格).
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(WenPalette.card)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(WenPalette.line, lineWidth: 1))
                WidgetMiZiGrid()
                    .padding(6)
                HanziText(hanzi: word.h, size: 58)
                    .padding(.horizontal, 6)
            }
            .frame(width: 112)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    DayLabel()
                    Spacer(minLength: 4)
                    LevelBadge(level: word.l)
                }
                Spacer(minLength: 0)
                PinyinLine(pinyin: word.p, size: 20)
                Text(word.r)
                    .font(WidgetFonts.serif(15))
                    .foregroundStyle(WenPalette.ink)
                    .lineLimit(3)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .wenBackground(WenPalette.paper)
    }
}

private struct WidgetMiZiGrid: View {
    var body: some View {
        GeometryReader { geometry in
            let rect = CGRect(origin: .zero, size: geometry.size)
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
                path.move(to: CGPoint(x: rect.midX, y: rect.minY))
                path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
                path.move(to: CGPoint(x: rect.minX, y: rect.minY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
                path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            }
            .stroke(WenPalette.grid, style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
        }
    }
}

// Lock screen widgets are drawn in a single tint, so no tone colours here.

private struct RectangularWord: View {
    let word: HSKWord

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(word.h)
                    .font(WidgetFonts.chinese(22))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(word.p)
                    .font(WidgetFonts.serif(13, weight: .medium, italic: true))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Text(word.r)
                .font(WidgetFonts.serif(12))
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .wenAccessoryBackground()
    }
}

private struct InlineWord: View {
    let word: HSKWord

    var body: some View {
        Text("\(word.h) \(word.p) · \(word.r)")
    }
}

private extension View {
    @ViewBuilder
    func wenAccessoryBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(.clear, for: .widget)
        } else {
            self
        }
    }
}
