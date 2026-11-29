//
//  WenAppearance.swift
//  DictionaryApp
//
//  Theme (system / light / dark) and text size (4 steps) chosen in settings.
//

import SwiftUI

enum WenAppearance {
    static let themeKey = "wen.theme"
    static let fontStepKey = "wen.fontStep"

    /// 0 = follow the system, 1 = light, 2 = dark.
    static let themeNames = ["Система", "Светлая", "Тёмная"]
    static func scheme(for theme: Int) -> ColorScheme? {
        switch theme {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }

    /// The four text sizes. Step 1 is the size the app always had.
    static let fontScales: [CGFloat] = [0.9, 1.0, 1.12, 1.25]
    static let fontStepNames = ["Мелкий", "Обычный", "Крупный", "Очень крупный"]
    static let defaultFontStep = 1

    /// Read each time a font is made, so a change applies at once.
    static var fontScale: CGFloat {
        let defaults = UserDefaults.standard
        let step = defaults.object(forKey: fontStepKey) == nil
            ? defaultFontStep
            : defaults.integer(forKey: fontStepKey)
        return fontScales[min(max(step, 0), fontScales.count - 1)]
    }
}
