//
//  ContentView.swift
//  Bluetooth_keybord_Util
//
//  Created by 綾遼也 on 2025/12/11.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// サイドバー項目
enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard = "機能割り当て設定"
    case devices = "デバイス一覧"
    case settings = "アプリの設定"
    
    var id: String { self.rawValue }
    
    var iconName: String {
        switch self {
        case .dashboard: return "gauge"
        case .devices: return "keyboard"
        case .settings: return "gear"
        }
    }
}

struct ContentView: View {
    @StateObject private var btManager = BluetoothManager()
    @State private var selectedItem: SidebarItem? = .dashboard

    var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, selection: $selectedItem) { item in
                NavigationLink(value: item) {
                    Label(item.rawValue, systemImage: item.iconName)
                }
            }
            .navigationTitle("メニュー")
            .listStyle(.sidebar)
            
        } detail: {
            if let selectedItem {
                switch selectedItem {
                case .dashboard:
                    DragDropTilesView(btManager: btManager)
                case .devices:
                    DevicesView(btManager: btManager)
                case .settings:
                    SettingsView()
                }
            } else {
                Text("項目を選択してください")
            }
        }
    }
}

// MARK: - ダッシュボード（ドラッグ＆ドロップ画面）

struct DragDropTilesView: View {
    @ObservedObject var btManager: BluetoothManager
    
    // 1. タイルのデータソース (偶数:機能名, 奇数:ショートカット)
    // ★ここを変更: ペアで定義します
    let sourceTiles = [
        "割り当てなし", "none" ,
        "右デスクトップ", "control →",
        "左デスクトップ", "control ←",
        "コピー", "command c",
        "貼り付け", "command v",
        "ペンツール", "p",
        "ブラシツール", "b",
        "Spotlight", "command space",
        "全画面", "control command f"
    ]
    
    // 2. ドロップされた情報を格納する配列（ショートカット文字列が入る）
    @State private var droppedContents: [String?] = Array(repeating: nil, count: 10)
    
    let slotLabels = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"]
    private let saveKey = "SavedDroppedContents"
    
    var body: some View {
        HStack(spacing: 0) {  //Holozontal Stack
            // --- 左側：キー割り当てエリア ---
            VStack(spacing: 20) {
                Text("キー割り当てエリア")
                    .font(.headline)
                
                // 上段 (Index 0〜4)
                HStack(spacing: 15) {
                    ForEach(0..<5, id: \.self) { index in
                        DropSlot(
                            label: slotLabels[index],
                            content: droppedContents[index],
                            index: index,
                            action: handleDrop
                        )
                    }
                }
                
                // 下段 (Index 5〜9)
                HStack(spacing: 15) {
                    ForEach(5..<10, id: \.self) { index in
                        DropSlot(
                            label: slotLabels[index],
                            content: droppedContents[index],
                            index: index,
                            action: handleDrop
                        )
                    }
                }
                
                Divider().padding(.vertical)
                
                // --- 結果確認エリア ---
                VStack(alignment: .leading, spacing: 10) {
                    // 送信予定データ (16進数)
                    VStack(alignment: .leading) {
                        Text("送信予定データ (16進数):")
                            .font(.caption).foregroundColor(.blue)
                        Text(resultHexArrayDescription)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.blue)
                    }
                    
                    Divider()
                    
                    // 送信ボタン
                    HStack {
                        Text(btManager.logMessage)
                            .font(.caption)
                            .foregroundColor(btManager.isConnected ? .green : .red)
                        Spacer()
                        Button(action: {
                            let hexArray = KeyConversionManager.convertArray(labels: droppedContents)
                            btManager.sendConfigData(hexArray)
                        }) {
                            HStack {
                                Image(systemName: "paperplane.fill")
                                Text("Bluetooth Macro Pad へ送信")
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 20)
                            .background(btManager.isConnected ? Color.blue : Color.gray)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        .disabled(!btManager.isConnected)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.gray.opacity(0.05))
            
            // --- 右側：タイル一覧 ---
            VStack {
                Text("キー素材")
                    .font(.headline)
                    .padding(.top)
                
                ScrollView {
                    LazyVStack(spacing: 10) {
                        // ★修正: 2つ飛ばしでループしてペアを取得
                        ForEach(0..<sourceTiles.count / 2, id: \.self) { i in
                            let name = sourceTiles[i * 2]       // 偶数: 名前
                            let shortcut = sourceTiles[i * 2 + 1] // 奇数: ショートカット
                            
                            DraggableTile(name: name, shortcut: shortcut)
                        }
                    }
                    .padding()
                }
            }
            .frame(width: 160)
            .background(Color.white)
            .shadow(radius: 2)
        }
        .onAppear { loadData() }
    }
    
    // ドロップ時の処理（ショートカット文字列を保存します）
    private func handleDrop(index: Int, text: String) {
        droppedContents[index] = text
        saveData()
    }
    
    private func saveData() {
        do {
            let data = try JSONEncoder().encode(droppedContents)
            UserDefaults.standard.set(data, forKey: saveKey)
        } catch { print("Save failed: \(error)") }
    }
    
    private func loadData() {
        guard let data = UserDefaults.standard.data(forKey: saveKey) else { return }
        do {
            var decoded = try JSONDecoder().decode([String?].self, from: data)
            while decoded.count < 10 { decoded.append(nil) }
            self.droppedContents = Array(decoded.prefix(10))
        } catch { print("Load failed: \(error)") }
    }
    
    // 16進数表示用の計算プロパティ
    var resultHexArrayDescription: String {
        let hexArray = KeyConversionManager.convertArray(labels: droppedContents)
        let hexStrings = hexArray.map { String(format: "0x%04X", $0) }
        return "[" + hexStrings.joined(separator: ", ") + "]"
    }
}

// MARK: - コンポーネント定義

// ドラッグ可能なタイル (名前とショートカットを表示)
struct DraggableTile: View {
    let name: String
    let shortcut: String
    
    var body: some View {
        VStack(spacing: 2) {
            // メイン：機能名（偶数番目）
            Text(name)
                .font(.subheadline)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
            
            // サブ：ショートカット（奇数番目）
            Text(shortcut)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(width: 120, height: 60)
        .background(Color.blue)
        .foregroundColor(.white)
        .cornerRadius(8)
        // ★重要: ドラッグするデータは「ショートカット文字列」にします
        // これにより、ドロップ先で自動変換が可能になります
        .draggable(shortcut)
    }
}

struct DropSlot: View {
    let label: String
    let content: String? // ここにはショートカット文字列("control ->"など)が入る
    let index: Int
    let action: (Int, String) -> Void
    
    @State private var isTargeted = false
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(isTargeted ? Color.orange.opacity(0.3) : Color.white)
                .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                .frame(width: 100, height: 100)
            
            VStack {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(5)
                
                Spacer()
                
                if let content = content {
                    // ドロップされたショートカットを表示
                    Text(content)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 10)
                } else {
                    Image(systemName: "plus")
                        .font(.title)
                        .foregroundColor(.gray.opacity(0.2))
                }
                
                Spacer()
            }
        }
        .frame(width: 100, height: 100)
        .dropDestination(for: String.self) { items, location in
            guard let item = items.first else { return false }
            action(index, item)
            return true
        } isTargeted: { targeted in
            isTargeted = targeted
        }
    }
}

// MARK: - 変換ロジック (抽象化・再利用可能)

class KeyConversionManager {
    
    // 文字列("control ->")を解析してHIDコード(UInt16)に変換する関数
    // これを使えば、sourceTilesに新しいショートカットを文字で書くだけで機能します
    static func convertToHex(shortcut: String) -> UInt16 {
        // 小文字にしてスペースで分割 (例: "control command ->" -> ["control", "command", "->"])
        let parts = shortcut.lowercased().split(separator: " ")
        
        var mod: UInt8 = 0x00
        var key: UInt8 = 0x00
        
        for part in parts {
            switch part {
            // --- 修飾キー (Modifiers) ---
            case "cmd", "command", "gui": mod |= 0x08
            case "ctrl", "control":       mod |= 0x01
            case "shift":                 mod |= 0x02
            case "alt", "opt", "option":  mod |= 0x04
                
            // --- 特殊キー ---
            case "right", "→":   key = 0x4F
            case "left", "←":    key = 0x50
            case "up", "↑":      key = 0x52
            case "down", "↓":    key = 0x51
            case "enter", "ent": key = 0x28
            case "space", "spc": key = 0x2C
            case "esc":          key = 0x29
            case "tab":          key = 0x2B
            case "backspace":    key = 0x2A
            case "none":         key = 0x00
                
            // --- 通常の文字 (a-z, 0-9) ---
            default:
                if let char = part.first {
                    key = charToHID(char)
                }
            }
        }
        
        // 合体 (上位8bit: Mod, 下位8bit: Key)
        return (UInt16(mod) << 8) | UInt16(key)
    }
    
    // 文字からHIDコードへのマッピング helper
    private static func charToHID(_ char: Character) -> UInt8 {
        switch char {
        case "a": return 0x04; case "b": return 0x05; case "c": return 0x06; case "d": return 0x07
        case "e": return 0x08; case "f": return 0x09; case "g": return 0x0A; case "h": return 0x0B
        case "i": return 0x0C; case "j": return 0x0D; case "k": return 0x0E; case "l": return 0x0F
        case "m": return 0x10; case "n": return 0x11; case "o": return 0x12; case "p": return 0x13
        case "q": return 0x14; case "r": return 0x15; case "s": return 0x16; case "t": return 0x17
        case "u": return 0x18; case "v": return 0x19; case "w": return 0x1A; case "x": return 0x1B
        case "y": return 0x1C; case "z": return 0x1D
        case "1": return 0x1E; case "2": return 0x1F; case "3": return 0x20; case "4": return 0x21
        case "5": return 0x22; case "6": return 0x23; case "7": return 0x24; case "8": return 0x25
        case "9": return 0x26; case "0": return 0x27
        case "-": return 0x2D; case "=": return 0x2E; case "[": return 0x2F; case "]": return 0x30
        case "\\": return 0x31; case ";": return 0x33; case "'": return 0x34; case ",": return 0x36
        case ".": return 0x37; case "/": return 0x38
        default: return 0x00
        }
    }
    
    // 配列一括変換
    static func convertArray(labels: [String?]) -> [UInt16] {
        return labels.map { label in
            guard let text = label else { return 0x0000 }
            return convertToHex(shortcut: text)
        }
    }
}

// プレビュー用 (実際の送信はできませんが画面確認用)
struct DragDropTilesView_Previews: PreviewProvider {
    static var previews: some View {
        // プレビュー用にダミーのManagerを渡す
        DragDropTilesView(btManager: BluetoothManager())
            .previewInterfaceOrientation(.landscapeLeft)
    }
}
