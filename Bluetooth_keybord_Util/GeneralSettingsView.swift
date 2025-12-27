//
//  GeneralSettingsView.swift
//  Bluetooth_keybord_Util
//
//  Created by 綾遼也 on 2025/12/11.
//
import SwiftUI

struct GeneralSettingsView: View {

    // プロパティ
    @AppStorage("showPreview") private var showPreview = true  //これで設定が保存されるようになった。
    @AppStorage("Font Size") private var fontSize = 12.0
    @State private var userId = ""
    @State private var Passwords = ""

    var body: some View {
        // フォーム
        Form {
            // トグルスイッチ
            Toggle("Show Previews", isOn: $showPreview)

            // スライドバー
            Slider(value: $fontSize, in: 9...96) {
                Text("Font Size (\(fontSize, specifier: "%.0f") pts)")
            }

            // テキスト入力エリア
            TextField("ユーザID", text: $userId)
            TextField("Passwords", text:$Passwords )
        }
        .padding(20)
        .frame(width: 350, height: 100)

    }
}
