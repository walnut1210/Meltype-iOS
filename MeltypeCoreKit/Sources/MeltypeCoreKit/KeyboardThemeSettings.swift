// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltype Contributors

import Foundation

/// App Groups で共有するキーボード外観設定。
public struct KeyboardThemeSettings: Codable, Sendable, Equatable {
    public var backgroundStyle: String
    public var backgroundColorHex: String
    public var gradientStartHex: String
    public var gradientEndHex: String
    public var keyColorHex: String
    public var keyOpacity: Double
    public var textColorHex: String
    public var keyCornerRadius: Double

    public static let defaultsKey = "ios.keyboardTheme"
    public static let backgroundImageName = "keyboard-background.jpg"

    public init(
        backgroundStyle: String = "system",
        backgroundColorHex: String = "#DCEBFF",
        gradientStartHex: String = "#FBC2EB",
        gradientEndHex: String = "#A6C1EE",
        keyColorHex: String = "#FFFFFF",
        keyOpacity: Double = 0.78,
        textColorHex: String = "#202124",
        keyCornerRadius: Double = 10
    ) {
        self.backgroundStyle = backgroundStyle
        self.backgroundColorHex = backgroundColorHex
        self.gradientStartHex = gradientStartHex
        self.gradientEndHex = gradientEndHex
        self.keyColorHex = keyColorHex
        self.keyOpacity = min(1, max(0.15, keyOpacity))
        self.textColorHex = textColorHex
        self.keyCornerRadius = min(20, max(3, keyCornerRadius))
    }

    public static func load() -> KeyboardThemeSettings {
        let defaults = UserDefaults(suiteName: CoreConfig.appGroupIdentifier)
        guard let data = defaults?.data(forKey: defaultsKey),
              let settings = try? JSONDecoder().decode(KeyboardThemeSettings.self, from: data) else {
            return KeyboardThemeSettings()
        }
        return settings
    }

    public func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: CoreConfig.appGroupIdentifier)?.set(data, forKey: Self.defaultsKey)
    }

    public static var backgroundImageURL: URL? {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: CoreConfig.appGroupIdentifier
        ) else { return nil }
        return container
            .appendingPathComponent("Meltype", isDirectory: true)
            .appendingPathComponent(backgroundImageName)
    }

    public static func removeBackgroundImage() {
        guard let url = backgroundImageURL else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
