//
//  SettingsView.swift
//  DictionaryApp
//
//  The settings screen opened by the gear in the corner of the main screen.
//

import SwiftUI
import AVFoundation

/// Small gear next to the ⓘ button.
struct InkSettingsButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "gearshape")
                .font(.system(size: 20))
                .foregroundStyle(Ink.ink)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Настройки")
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage(WenAppearance.themeKey) private var theme = 0
    @AppStorage(WenAppearance.fontStepKey) private var fontStep = WenAppearance.defaultFontStep
    @AppStorage(WenSettings.toneColorsKey) private var toneColors = true
    @AppStorage(WenSettings.speechRateKey) private var speechRate = WenSettings.defaultSpeechRate
    @AppStorage(WenSettings.speechVoiceKey) private var speechVoice = ""

    @ObservedObject private var speech = SpeechService.shared
    @State private var voices: [AVSpeechSynthesisVoice] = []

    private static let sample = "你好，很高兴认识你。"

    var body: some View {
        Form {
            appearanceSection
            pinyinSection
            voiceSection
            handwritingSection
            widgetSection
            aboutSection
        }
        .scrollContentBackground(.hidden)
        .background(Ink.paper.ignoresSafeArea())
        .navigationTitle("Настройки")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Готово") { dismiss() }
                    .tint(Ink.cinnabar)
            }
        }
        .tint(Ink.cinnabar)
        .onAppear { voices = SpeechService.chineseVoices() }
        .onDisappear { speech.stop() }
    }

    // MARK: Appearance

    private var appearanceSection: some View {
        Section {
            Picker("Тема", selection: $theme) {
                ForEach(Array(WenAppearance.themeNames.enumerated()), id: \.offset) { index, name in
                    Text(name).tag(index)
                }
            }
            .pickerStyle(.segmented)
            .listRowBackground(Ink.card)

            VStack(alignment: .leading, spacing: 10) {
                Text("Размер шрифта")
                    .font(InkFont.serif(16))
                    .foregroundStyle(Ink.ink)
                Picker("Размер шрифта", selection: $fontStep) {
                    ForEach(Array(WenAppearance.fontStepNames.indices), id: \.self) { index in
                        Text(["А", "А", "А", "А"][index])
                            .font(.system(size: 12 + CGFloat(index) * 2.5))
                            .tag(index)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Размер шрифта")
                .accessibilityValue(WenAppearance.fontStepNames[min(max(fontStep, 0), 3)])

                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("你好")
                        .font(InkFont.chinese(26))
                        .foregroundStyle(Ink.ink)
                    Text("Привет, как дела?")
                        .font(InkFont.serif(15))
                        .foregroundStyle(Ink.inkSecondary)
                }
                .accessibilityHidden(true)
            }
            .padding(.vertical, 4)
            .listRowBackground(Ink.card)
        } header: {
            sectionHeader("Оформление")
        }
    }

    // MARK: Pinyin

    private var pinyinSection: some View {
        Section {
            Toggle("Цвета тонов", isOn: $toneColors)
                .font(InkFont.serif(16))
                .foregroundStyle(Ink.ink)
                .tint(Ink.cinnabar)
                .listRowBackground(Ink.card)

            // Preview of what the pinyin looks like with the current choice.
            HStack(spacing: 14) {
                ForEach(Self.toneSamples, id: \.text) { sample in
                    VStack(spacing: 3) {
                        Text(sample.text)
                            .font(InkFont.serif(20, .semibold, italic: true))
                            .foregroundStyle(toneColors ? sample.color : Ink.ink)
                        Text(sample.name)
                            .font(InkFont.serif(11, relativeTo: .caption2))
                            .foregroundStyle(Ink.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 4)
            .listRowBackground(Ink.card)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Пример: тоны с первого по четвёртый и нейтральный")
        } header: {
            sectionHeader("Пиньинь")
        } footer: {
            Text("Каждый тон получает свой цвет: так проще запомнить, как читается слово.")
                .font(InkFont.serif(13, relativeTo: .footnote))
                .foregroundStyle(Ink.muted)
        }
    }

    private struct ToneSample {
        let text: String
        let name: String
        let color: Color
    }

    private static let toneSamples: [ToneSample] = [
        ToneSample(text: "mā", name: "1 тон", color: WenPalette.toneFirst),
        ToneSample(text: "má", name: "2 тон", color: WenPalette.toneSecond),
        ToneSample(text: "mǎ", name: "3 тон", color: WenPalette.toneThird),
        ToneSample(text: "mà", name: "4 тон", color: WenPalette.toneFourth),
        ToneSample(text: "ma", name: "нейтр.", color: WenPalette.toneNeutral),
    ]

    // MARK: Voice

    private var voiceSection: some View {
        Section {
            if voices.isEmpty {
                Text("На этом iPhone нет китайских голосов. Скачайте их в настройках iPhone, как описано ниже.")
                    .font(InkFont.serif(15))
                    .foregroundStyle(Ink.inkSecondary)
                    .listRowBackground(Ink.card)
            } else {
                Picker("Голос", selection: $speechVoice) {
                    Text("Лучший доступный").tag("")
                    ForEach(voices, id: \.identifier) { voice in
                        Text(SpeechService.displayName(of: voice)).tag(voice.identifier)
                    }
                }
                .font(InkFont.serif(16))
                .foregroundStyle(Ink.ink)
                .listRowBackground(Ink.card)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Скорость")
                        .font(InkFont.serif(16))
                        .foregroundStyle(Ink.ink)
                    Spacer()
                    Text(rateLabel)
                        .font(InkFont.serif(14, italic: true))
                        .foregroundStyle(Ink.muted)
                }
                Slider(value: $speechRate, in: WenSettings.speechRateRange, step: 0.02)
                    .tint(Ink.cinnabar)
                    .accessibilityLabel("Скорость озвучки")
                    .accessibilityValue(rateLabel)
                HStack {
                    Text("медленнее")
                    Spacer()
                    Text("быстрее")
                }
                .font(InkFont.serif(11.5, relativeTo: .caption1))
                .foregroundStyle(Ink.muted)
            }
            .padding(.vertical, 4)
            .listRowBackground(Ink.card)

            Button {
                speech.speak(Self.sample, rate: speechRate, voiceID: speechVoice)
            } label: {
                Label("Прослушать", systemImage: "speaker.wave.2")
                    .font(InkFont.serif(16, .semibold))
                    .foregroundStyle(Ink.cinnabar)
            }
            .listRowBackground(Ink.card)
        } header: {
            sectionHeader("Голос")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text("Используются бесплатные голоса iPhone, интернет не нужен.")
                Text("Улучшенные голоса звучат естественнее. Скачать их можно в Настройках iPhone: Универсальный доступ → Речь (Spoken Content) → Голоса → Китайский. Потом выберите голос здесь.")
            }
            .font(InkFont.serif(13, relativeTo: .footnote))
            .foregroundStyle(Ink.muted)
        }
    }

    private var rateLabel: String {
        let range = WenSettings.speechRateRange
        let share = (speechRate - range.lowerBound) / (range.upperBound - range.lowerBound)
        switch share {
        case ..<0.25: return "медленно"
        case ..<0.55: return "спокойно"
        case ..<0.8: return "обычно"
        default: return "быстро"
        }
    }

    // MARK: Handwriting

    private var handwritingSection: some View {
        Section {
            Text("Иероглиф можно нарисовать пальцем, если не знаете, как его набрать:")
                .font(InkFont.serif(15))
                .foregroundStyle(Ink.inkSecondary)
                .listRowBackground(Ink.card)
            VStack(alignment: .leading, spacing: 6) {
                Text("1. Настройки iPhone → Основные → Клавиатура → Клавиатуры → Новые клавиатуры.")
                Text("2. Выберите «Китайский (упрощённый)» и отметьте «Рукописный ввод».")
                Text("3. В поиске нажмите на глобус на клавиатуре и выберите китайскую. Рисуйте иероглиф в поле, варианты появятся над ним.")
            }
            .font(InkFont.serif(14.5, relativeTo: .subheadline))
            .foregroundStyle(Ink.inkSecondary)
            .listRowBackground(Ink.card)
        } header: {
            sectionHeader("Поиск по рисунку")
        }
    }

    // MARK: Widget

    private var widgetSection: some View {
        Section {
            Text("Слово дня: новое слово HSK 1–4 каждый день. Задержите палец на пустом месте главного экрана, нажмите «+» и выберите «Wen». Виджет есть и для экрана блокировки.")
                .font(InkFont.serif(15))
                .foregroundStyle(Ink.inkSecondary)
                .listRowBackground(Ink.card)
        } header: {
            sectionHeader("Виджет")
        }
    }

    // MARK: About

    private var aboutSection: some View {
        Section {
            NavigationLink {
                PrivacyDisclosureView()
            } label: {
                Text("Конфиденциальность")
                    .font(InkFont.serif(16))
                    .foregroundStyle(Ink.ink)
            }
            .listRowBackground(Ink.card)

            HStack {
                Text("Версия")
                    .font(InkFont.serif(16))
                    .foregroundStyle(Ink.ink)
                Spacer()
                Text(versionText)
                    .font(InkFont.serif(15))
                    .foregroundStyle(Ink.muted)
            }
            .listRowBackground(Ink.card)
            .accessibilityElement(children: .combine)
        } header: {
            sectionHeader("О приложении")
        }
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "\(version) (\(build))"
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(InkFont.serif(11.5, .semibold, relativeTo: .caption1))
            .tracking(2.2)
            .foregroundStyle(Ink.cinnabarDeep)
            .textCase(nil)
            .accessibilityLabel(title)
    }
}
