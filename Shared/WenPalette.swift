//
//  WenPalette.swift
//  Shared by the app and the «Слово дня» widget.
//
//  Tone colours follow the common learner convention (1 red, 2 green,
//  3 blue, 4 purple, neutral grey), muted to match “Ink & Cinnabar”.
//

import SwiftUI
import UIKit

enum WenPalette {
    nonisolated static func uiColor(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        }
    }

    static func color(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: uiColor(light: light, dark: dark))
    }

    // MARK: Tones

    static var toneFirst: Color { color(0xB8352A, 0xEC7A68) }
    static var toneSecond: Color { color(0x2E7A4B, 0x7FCB98) }
    static var toneThird: Color { color(0x2A5C9C, 0x92BAEB) }
    static var toneFourth: Color { color(0x7A3E9E, 0xC9A0E8) }
    static var toneNeutral: Color { color(0x7A6F62, 0x9C907E) }

    static func tone(_ tone: PinyinTone) -> Color {
        switch tone {
        case .first: return toneFirst
        case .second: return toneSecond
        case .third: return toneThird
        case .fourth: return toneFourth
        case .neutral: return toneNeutral
        }
    }

    // MARK: Surfaces (widget)

    static var paper: Color { color(0xF4EEE1, 0x15120F) }
    static var card: Color { color(0xFBF8F1, 0x211C17) }
    static var line: Color { color(0xD9CDB6, 0x3A322A) }
    static var grid: Color { color(0xEAD1C8, 0x4A2E28) }
    static var ink: Color { color(0x1E1A16, 0xEDE4D3) }
    static var inkSecondary: Color { color(0x4A4238, 0xCFC3B0) }
    static var muted: Color { color(0x6B6052, 0x9C907E) }
    static var cinnabar: Color { color(0xB8352A, 0xE0604E) }
}
