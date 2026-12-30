// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltype Contributors

import MeltypeCoreKit
import PhotosUI
import SwiftUI
import UIKit

struct KeyboardThemeSettingsView: View {
    let onClose: () -> Void
    let onSave: () -> Void

    @State private var theme = KeyboardThemeSettings.load()
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var hasPhoto = FileManager.default.fileExists(
        atPath: KeyboardThemeSettings.backgroundImageURL?.path ?? ""
    )
    @State private var statusMessage: String?

    private var backgroundColor: Color { Color(hex: theme.backgroundColorHex) }
    private var gradientStart: Color { Color(hex: theme.gradientStartHex) }
    private var gradientEnd: Color { Color(hex: theme.gradientEndHex) }
    private var keyColor: Color { Color(hex: theme.keyColorHex) }
    private var textColor: Color { Color(hex: theme.textColorHex) }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("キーボードテーマ").font(.headline)
                Spacer()
                Button("戻る", action: onClose).font(.subheadline)
            }
            .padding(.horizontal, 8)

            Form {
                Section("背景") {
                    Picker("背景タイプ", selection: $theme.backgroundStyle) {
                        Text("システム").tag("system")
                        Text("単色").tag("solid")
                        Text("グラデーション").tag("gradient")
                        Text("写真").tag("photo")
                    }
                    .pickerStyle(.menu)

                    if theme.backgroundStyle == "solid" {
                        ColorPicker("背景色", selection: Binding(
                            get: { backgroundColor },
                            set: { theme.backgroundColorHex = $0.hexString }
                        ), supportsOpacity: false)
                    } else if theme.backgroundStyle == "gradient" {
                        ColorPicker("開始色", selection: Binding(
                            get: { gradientStart },
                            set: { theme.gradientStartHex = $0.hexString }
                        ), supportsOpacity: false)
                        ColorPicker("終了色", selection: Binding(
                            get: { gradientEnd },
                            set: { theme.gradientEndHex = $0.hexString }
                        ), supportsOpacity: false)
                    } else if theme.backgroundStyle == "photo" {
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            Label(hasPhoto ? "写真を変更" : "写真を選択", systemImage: "photo")
                        }
                        if hasPhoto {
                            Button("背景写真を削除", role: .destructive) {
                                KeyboardThemeSettings.removeBackgroundImage()
                                hasPhoto = false
                                theme.backgroundStyle = "gradient"
                                save()
                            }
                        }
                    }
                }

                Section("キー") {
                    ColorPicker("キーの色", selection: Binding(
                        get: { keyColor },
                        set: { theme.keyColorHex = $0.hexString }
                    ), supportsOpacity: false)
                    VStack(alignment: .leading) {
                        HStack {
                            Text("透明度")
                            Spacer()
                            Text("\(Int(theme.keyOpacity * 100))%").monospacedDigit()
                        }
                        Slider(value: $theme.keyOpacity, in: 0.15...1, step: 0.05)
                    }
                    ColorPicker("文字・アイコンの色", selection: Binding(
                        get: { textColor },
                        set: { theme.textColorHex = $0.hexString }
                    ), supportsOpacity: false)
                    VStack(alignment: .leading) {
                        HStack {
                            Text("角丸")
                            Spacer()
                            Text("\(Int(theme.keyCornerRadius)) pt").monospacedDigit()
                        }
                        Slider(value: $theme.keyCornerRadius, in: 3...20, step: 1)
                    }
                }

                if let statusMessage {
                    Section { Text(statusMessage).font(.caption) }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .onChange(of: theme) { _ in save() }
        .onChange(of: selectedPhoto) { item in
            guard let item else { return }
            Task { await importPhoto(item) }
        }
    }

    private func save() {
        theme.keyOpacity = min(1, max(0.15, theme.keyOpacity))
        theme.keyCornerRadius = min(20, max(3, theme.keyCornerRadius))
        theme.save()
        onSave()
    }

    @MainActor
    private func importPhoto(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let jpeg = image.jpegData(compressionQuality: 0.88),
                  let url = KeyboardThemeSettings.backgroundImageURL else {
                statusMessage = "写真を読み込めませんでした。"
                return
            }
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try jpeg.write(to: url, options: .atomic)
            hasPhoto = true
            theme.backgroundStyle = "photo"
            save()
            statusMessage = "背景写真を保存しました。"
        } catch {
            statusMessage = "写真を保存できませんでした: \(error.localizedDescription)"
        }
    }
}

private extension Color {
    init(hex: String) {
        let value = UInt64(hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted), radix: 16) ?? 0xFFFFFF
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255,
            opacity: 1
        )
    }

    var hexString: String {
        let ui = UIColor(self)
        var red: CGFloat = 1, green: CGFloat = 1, blue: CGFloat = 1, alpha: CGFloat = 1
        ui.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return String(format: "#%02X%02X%02X", Int(red * 255), Int(green * 255), Int(blue * 255))
    }
}
