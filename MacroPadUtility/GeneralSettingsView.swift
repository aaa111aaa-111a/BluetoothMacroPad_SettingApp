//
//  GeneralSettingsView.swift
//  MacroPadUtility
//
//  Created by 綾遼也 on 2026/04/05.
//


//
//  GeneralSettingsView.swift
//  Bluetooth_keybord_Util
//
//  Created by  on 2025/12/11.
//
import SwiftUI

struct GeneralSettingsView: View {

    // プロパティ
    @AppStorage("tileColumns") private var tileColumns = 1

    var body: some View {
        // フォーム
        Form {
            // タイル列数
            Picker("タイル列数", selection: $tileColumns) {
                Text("1列").tag(1)
                Text("2列").tag(2)
            }
            .pickerStyle(.segmented)
        }
        .padding(20)
        .frame(width: 350, height: 80)

    }
}
