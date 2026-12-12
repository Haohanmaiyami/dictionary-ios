//
//  RadicalSearchView.swift
//  DictionaryApp
//
//  Find a hanzi without knowing how to read or type it: pick its radical
//  (ключ) or the number of strokes, then open the dictionary article.
//

import SwiftUI

// MARK: - Labels

enum StrokeLabel {
    /// «1 черта», «2 черты», «5 черт».
    static func text(_ count: Int) -> String {
        let mod10 = count % 10, mod100 = count % 100
        let word: String
        if mod10 == 1 && mod100 != 11 {
            word = "черта"
        } else if (2...4).contains(mod10) && !(12...14).contains(mod100) {
            word = "черты"
        } else {
            word = "черт"
        }
        return "\(count) \(word)"
    }

    /// «1 иероглиф», «3 иероглифа», «7 иероглифов».
    static func characters(_ count: Int) -> String {
        let mod10 = count % 10, mod100 = count % 100
        let word: String
        if mod10 == 1 && mod100 != 11 {
            word = "иероглиф"
        } else if (2...4).contains(mod10) && !(12...14).contains(mod100) {
            word = "иероглифа"
        } else {
            word = "иероглифов"
        }
        return "\(count) \(word)"
    }
}

// MARK: - Rare characters

enum RareCharacters {
    static let key = "wen.showRareCharacters"
}

/// Archaic and variant characters are hidden by default; this switch shows them.
struct RareCharactersToggle: View {
    @AppStorage(RareCharacters.key) private var showRare = false

    var body: some View {
        Toggle(isOn: $showRare) {
            Text("Показывать редкие иероглифы")
                .font(InkFont.serif(14, relativeTo: .footnote))
                .foregroundStyle(Ink.inkTertiary)
        }
        .tint(Ink.cinnabar)
        .frame(minHeight: 44)
    }
}

// MARK: - Root

struct RadicalSearchView: View {
    private enum Mode { case radicals, strokes }

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var index = CharacterIndex.shared
    @AppStorage(RareCharacters.key) private var showRare = false
    @State private var mode: Mode = .radicals

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    InkScreenHeader(label: "部首") {
                        Button("Закрыть") { dismiss() }
                            .font(InkFont.serif(16, .medium))
                            .foregroundStyle(Ink.cinnabar)
                            .frame(minHeight: 44)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        InkLargeTitle(text: "Поиск по ключу")
                        InkSubtitle(text: "Выберите ключ или число черт иероглифа")
                    }
                    .padding(.top, 4)

                    modePicker.padding(.top, 18)

                    RareCharactersToggle().padding(.top, 10)

                    switch index.state {
                    case .ready:
                        if mode == .radicals { radicalGroups } else { strokeGrid }
                    case .failed:
                        InkEmptyState(image: "InkEmptyScroll", title: "Нет данных",
                                      message: "Не удалось загрузить список иероглифов.")
                    case .idle, .loading:
                        ProgressView().tint(Ink.cinnabar)
                            .frame(maxWidth: .infinity).padding(.top, 60)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Ink.paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(Ink.cinnabar)
        .onAppear { index.loadIfNeeded() }
    }

    private var modePicker: some View {
        HStack(spacing: 0) {
            modeButton("По ключу", .radicals)
            modeButton("По числу черт", .strokes)
        }
        .padding(4)
        .background(Capsule().fill(Ink.segment))
    }

    private func modeButton(_ title: String, _ value: Mode) -> some View {
        Button {
            mode = value
        } label: {
            Text(title)
                .font(InkFont.serif(15, mode == value ? .semibold : .regular))
                .foregroundStyle(mode == value ? Ink.ink : Ink.muted)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(Capsule().fill(mode == value ? Ink.card : Color.clear))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(mode == value ? .isSelected : [])
    }

    // MARK: Radicals

    private var radicalGroups: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(RadicalCatalog.groupedByStrokes, id: \.strokes) { group in
                InkSectionLabel(title: StrokeLabel.text(group.strokes).uppercased())
                    .padding(.top, 20)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
                    ForEach(group.radicals) { radical in
                        NavigationLink {
                            CharacterListView(source: .radical(radical))
                        } label: {
                            radicalCell(radical)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Ключ \(radical.glyph), \(radical.name)")
                    }
                }
                .padding(.top, 10)
            }
        }
    }

    private func radicalCell(_ radical: Radical) -> some View {
        VStack(spacing: 2) {
            Text(radical.glyph)
                .font(InkFont.chinese(30))
                .foregroundStyle(Ink.ink)
            Text(radical.name)
                .font(InkFont.serif(11, relativeTo: .caption2))
                .foregroundStyle(Ink.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .frame(height: 76)
        .background(RoundedRectangle(cornerRadius: 12).fill(Ink.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Ink.line, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: Strokes

    private var strokeGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
            ForEach(index.allStrokeCounts(includeRare: showRare), id: \.self) { count in
                NavigationLink {
                    CharacterListView(source: .strokes(count))
                } label: {
                    VStack(spacing: 2) {
                        Text("\(count)")
                            .font(InkFont.serif(26, .semibold))
                            .foregroundStyle(Ink.ink)
                        Text(StrokeLabel.text(count).split(separator: " ").last.map(String.init) ?? "черт")
                            .font(InkFont.serif(11, relativeTo: .caption2))
                            .foregroundStyle(Ink.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 70)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Ink.card))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Ink.line, lineWidth: 1))
                    .contentShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(StrokeLabel.text(count))
            }
        }
        .padding(.top, 18)
    }
}

// MARK: - Characters of a radical or stroke count

struct CharacterListView: View {
    enum Source {
        case radical(Radical)
        case strokes(Int)
    }

    let source: Source

    @ObservedObject private var index = CharacterIndex.shared
    @AppStorage(RareCharacters.key) private var showRare = false
    /// Stroke count filter for the radical list; nil shows all.
    @State private var strokeFilter: Int?

    @State private var loadingChar: String?
    @State private var openedEntry: Entry?
    @State private var isShowingEntry = false
    @State private var message: String?

    private var characters: [IndexedCharacter] {
        switch source {
        case .radical(let radical):
            return index.characters(radical: radical.number, strokes: strokeFilter, includeRare: showRare)
        case .strokes(let count):
            return index.characters(strokes: count, includeRare: showRare)
        }
    }

    var body: some View {
        let list = characters
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header(count: list.count)

                if case .radical(let radical) = source {
                    filterChips(for: radical).padding(.top, 14)
                }

                RareCharactersToggle().padding(.top, 10)

                if list.isEmpty {
                    InkEmptyState(image: "InkEmptyScroll", title: "Ничего нет",
                                  message: "Для этого выбора иероглифов нет")
                } else {
                    sections(list)
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Ink.paper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ink.paper, for: .navigationBar)
        .onChange(of: showRare) { _ in strokeFilter = nil }
        .navigationDestination(isPresented: $isShowingEntry) {
            if let openedEntry { EntryDetailView(entry: openedEntry) }
        }
        .alert("Не удалось открыть", isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } }
        )) {
            Button("ОК", role: .cancel) {}
        } message: {
            Text(message ?? "")
        }
    }

    // MARK: Header

    @ViewBuilder
    private func header(count: Int) -> some View {
        switch source {
        case .radical(let radical):
            HStack(alignment: .center, spacing: 16) {
                Text(radical.glyph)
                    .font(InkFont.chinese(52))
                    .foregroundStyle(Ink.cinnabar)
                VStack(alignment: .leading, spacing: 4) {
                    Text(radical.name.prefix(1).uppercased() + String(radical.name.dropFirst()))
                        .font(InkFont.serif(24, .semibold, relativeTo: .title2))
                        .foregroundStyle(Ink.ink)
                    Text("Ключ № \(radical.number) · \(StrokeLabel.text(radical.strokes)) · \(StrokeLabel.characters(count))")
                        .font(InkFont.serif(13, italic: true, relativeTo: .footnote))
                        .foregroundStyle(Ink.muted)
                    if !radical.variants.isEmpty {
                        Text("Другие формы: " + radical.variants.joined(separator: " "))
                            .font(InkFont.serif(13, relativeTo: .footnote))
                            .foregroundStyle(Ink.muted)
                    }
                }
            }
            .padding(.top, 8)
        case .strokes(let strokes):
            VStack(alignment: .leading, spacing: 4) {
                InkLargeTitle(text: StrokeLabel.text(strokes))
                InkSubtitle(text: StrokeLabel.characters(count))
            }
            .padding(.top, 8)
        }
    }

    private func filterChips(for radical: Radical) -> some View {
        let counts = index.strokeCounts(radical: radical.number, includeRare: showRare)
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("Все", selected: strokeFilter == nil) { strokeFilter = nil }
                ForEach(counts, id: \.self) { strokes in
                    chip("\(strokes)", selected: strokeFilter == strokes) {
                        strokeFilter = strokes
                    }
                    .accessibilityLabel(StrokeLabel.text(strokes))
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(InkFont.serif(15, .medium))
                .foregroundStyle(selected ? Ink.sealText : Ink.ink)
                .padding(.horizontal, 14)
                .frame(minWidth: 44, minHeight: 36)
                .background(Capsule().fill(selected ? Ink.cinnabar : Ink.card))
                .overlay(Capsule().stroke(selected ? Ink.cinnabar : Ink.line, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Characters

    private func sections(_ list: [IndexedCharacter]) -> some View {
        let groups = Dictionary(grouping: list, by: \.strokes)
        let keys = groups.keys.sorted()
        return LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(keys, id: \.self) { strokes in
                if keys.count > 1 {
                    InkSectionLabel(title: StrokeLabel.text(strokes).uppercased())
                        .padding(.top, 20)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60), spacing: 8)], spacing: 8) {
                    ForEach(groups[strokes] ?? []) { item in
                        Button { open(item) } label: { characterCell(item) }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Иероглиф \(item.char)")
                    }
                }
                .padding(.top, keys.count > 1 ? 10 : 18)
            }
        }
    }

    private func characterCell(_ item: IndexedCharacter) -> some View {
        ZStack {
            Text(item.char)
                .font(InkFont.chinese(28))
                .foregroundStyle(Ink.ink)
                .opacity(loadingChar == item.char ? 0.25 : (item.tier >= 2 ? 0.55 : 1))
            if loadingChar == item.char {
                ProgressView().tint(Ink.cinnabar)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 60)
        .background(RoundedRectangle(cornerRadius: 12).fill(Ink.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Ink.line, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: Opening an article

    private func open(_ item: IndexedCharacter) {
        guard loadingChar == nil else { return }
        loadingChar = item.char
        Task {
            defer { loadingChar = nil }
            do {
                let response = try await APIService.shared.search(query: item.char, limit: 10)
                if let entry = response.results.first(where: { $0.hanzi == item.char }) {
                    openedEntry = entry
                    isShowingEntry = true
                } else {
                    message = "Для иероглифа «\(item.char)» в словаре нет статьи."
                }
            } catch {
                message = NetworkErrorPresentation.message(for: error) ?? "Проверьте интернет и попробуйте ещё раз."
            }
        }
    }
}
