//
//  WenSettings.swift
//  DictionaryApp
//
//  Keys and defaults of the settings screen. Everything is stored in
//  UserDefaults through @AppStorage.
//

import Foundation

enum WenSettings {
    /// Coloured tones in pinyin (on by default).
    static let toneColorsKey = "wen.toneColors"

    /// Speech rate for AVSpeechUtterance (0…1; the system default is 0.5).
    static let speechRateKey = "wen.speechRate"
    static let defaultSpeechRate = 0.42
    static let speechRateRange = 0.30...0.60

    /// Identifier of the chosen voice; empty means «the best one the system has».
    static let speechVoiceKey = "wen.speechVoice"
}
