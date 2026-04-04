//iOS標準色のような色を使うために配置。NSColorのようなやつね
//  ColorExtension.swift
//  Bluetooth_keybord_Util
//
//  Created by 綾遼也 on 2026/01/01.
//

import SwiftUI

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

extension Color {
    // ■ 全体の背景色
    // iPad: 薄いグレー (設定アプリの背景)
    // Mac: ウィンドウの背景色
    static let systemBackground = Color("SystemBackground")
    
    static var groupedBackground: Color {
        #if os(iOS)
        return Color(uiColor: .systemGroupedBackground)
        #elseif os(macOS)
        // Macでは「windowBackgroundColor」などが適当
        return Color(nsColor: .windowBackgroundColor)
        #endif
    }
    
    // ■ カードやパネルの背景色
    // iPad: 白 (ダークモードでは濃いグレー)
    // Mac: コントロールの背景
    static var secondaryGroupedBackground: Color {
        #if os(iOS)
        return Color(uiColor: .secondarySystemGroupedBackground)
        #elseif os(macOS)
        return Color(nsColor: .controlBackgroundColor)
        #endif
    }
    
    // ■ 薄いグレー（未選択のキーや、区切り線など）
    static var tertiaryFill: Color {
        #if os(iOS)
        return Color(uiColor: .tertiarySystemFill)
        #elseif os(macOS)
        return Color(nsColor: .controlColor) // または .gridColor
        #endif
    }
}

