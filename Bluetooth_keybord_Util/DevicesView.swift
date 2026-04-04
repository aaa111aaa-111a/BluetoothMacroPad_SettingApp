//
//  DevicesView.swift
//  Bluetooth_keybord_Util
//
//  Created by 綾遼也 on 2025/12/12.
//

// DevicesView.swift
import SwiftUI
import Combine

struct DevicesView: View {
    // 親(ContentView)から渡されるマネージャーを受け取る
    @ObservedObject var btManager: BluetoothManager
    
    var body: some View {
        Form {
            Section(header: Text("ステータス")) {
                Text(btManager.statusMessage)
                    .foregroundStyle(.secondary)
            }
            
            Section(header: Text("検出されたデバイス")) {
                if btManager.deviceNames.isEmpty {
                    Text("デバイスを探しています...")
                        .italic()
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(btManager.deviceNames, id: \.self) { name in
                        HStack {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .foregroundStyle(.blue)
                            Text(name)
                            Spacer()
                            Button("接続") {
                                // 将来的にここに接続処理を書く
                                print("\(name) に接続します")
                            }
                        }
                    }
                }
            }
        }
        .formStyle(.grouped) // macOSの設定画面っぽい見た目になる
        .padding()
    }
}
