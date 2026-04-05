//
//  ContentView.swift
//  Bluetooth_keybord_Util
//
//  Created by  on 2025/12/11.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import Combine

// MARK: - データ構造

struct KeyFunction: Codable {
    let name: String      // 機能名（表示用）
    let shortcut: String  // ショートカット（送信用）
}

struct CustomShortcut: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String
    var shortcut: String
}

// MARK: - カスタムショートカット管理

class CustomShortcutStore: ObservableObject {
    @Published var shortcuts: [CustomShortcut] = []
    private let saveKey = "CustomShortcuts"

    init() { load() }

    func add(name: String, shortcut: String) {
        shortcuts.append(CustomShortcut(name: name, shortcut: shortcut))
        save()
    }

    func update(_ updated: CustomShortcut) {
        guard let index = shortcuts.firstIndex(where: { $0.id == updated.id }) else { return }
        shortcuts[index] = updated
        save()
    }

    func delete(id: UUID) {
        shortcuts.removeAll { $0.id == id }
        save()
    }

    func move(from source: IndexSet, to destination: Int) {
        shortcuts.move(fromOffsets: source, toOffset: destination)
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(shortcuts) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode([CustomShortcut].self, from: data) else { return }
        shortcuts = decoded
    }
}

// MARK: - サイドバー項目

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

// MARK: - メインビュー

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

// MARK: - ダッシュボード

struct DragDropTilesView: View {
    @ObservedObject var btManager: BluetoothManager
    @StateObject private var store = CustomShortcutStore()

    @AppStorage("tileColumns") private var tileColumns = 1

    @State private var showAddSheet = false
    @State private var editingShortcut: CustomShortcut? = nil

    private static let defaultSourceTiles: [KeyFunction] = [
        KeyFunction(name: "割り当てなし", shortcut: "none"),
        KeyFunction(name: "右デスクトップ", shortcut: "control →"),
        KeyFunction(name: "左デスクトップ", shortcut: "control ←"),
        KeyFunction(name: "Misson Control", shortcut: "control ↑"),
        KeyFunction(name: "全画面", shortcut: "control command f"),
        KeyFunction(name: "ブラウザ　戻る", shortcut: "command ["),
        KeyFunction(name: "ブラウザ　進む", shortcut: "command ]"),
        KeyFunction(name: "次のタブ", shortcut: "control tab"),
        KeyFunction(name: "前のタブ", shortcut: "control shift tab"),
        KeyFunction(name: "保存", shortcut: "command S"),
        KeyFunction(name: "Safariを開く", shortcut: "option S"),
        KeyFunction(name: "Geminiを起動", shortcut: "option G"),
        KeyFunction(name: "上矢印", shortcut: "↑"),
        KeyFunction(name: "下矢印", shortcut: "↓"),
        KeyFunction(name: "右矢印", shortcut: "→"),
        KeyFunction(name: "左矢印", shortcut: "←"),
        KeyFunction(name: "アプリ切り替え", shortcut: "command tab"),
        KeyFunction(name: "ズーム(拡大)", shortcut: "command +"),
        KeyFunction(name: "ズーム(縮小)", shortcut: "command -"),
        KeyFunction(name: "シェーディングタイプを切り替え", shortcut: "shift z"),
        KeyFunction(name: "ペンツール", shortcut: "p"),
        KeyFunction(name: "コピー", shortcut: "command c"),
        KeyFunction(name: "貼り付け", shortcut: "command v"),
        KeyFunction(name: "Spotlight", shortcut: "command space"),
    ]

    @State private var sourceTiles: [KeyFunction] = DragDropTilesView.defaultSourceTiles
    private let sourceTilesSaveKey = "SavedSourceTilesOrder"

    @State private var droppedContents: [KeyFunction?] = Array(repeating: nil, count: 10)

    let slotLabels = ["1", "2", "3", "4", "5", "6","7", "8", "9", "10"]
    private let saveKey = "SavedDroppedContents"

    var body: some View {
        HStack(spacing: 0) {
            keyAssignmentPanel
            tilesPanel
        }
        .onAppear {
            loadData()
            loadSourceTilesOrder()
        }
        .sheet(isPresented: $showAddSheet) {
            CustomShortcutEditorSheet(existing: nil) { name, shortcut in
                store.add(name: name, shortcut: shortcut)
            }
        }
        .sheet(item: $editingShortcut) { item in
            CustomShortcutEditorSheet(existing: item) { name, shortcut in
                store.update(CustomShortcut(id: item.id, name: name, shortcut: shortcut))
            }
        }
    }

    // MARK: - 左パネル（キー割り当てエリア）

    private var keyAssignmentPanel: some View {
        VStack(spacing: 20) {
            Text("キー割り当てエリア")
                .font(.headline)

            upperSlotRow
            lowerSlotRow

            Divider().padding(.vertical)

            resultArea
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.gray.opacity(0.05))
    }

    private var upperSlotRow: some View {
        HStack(spacing: 15) {
            ForEach(0..<5, id: \.self) { index in
                DropSlot(
                    label: slotLabels[index],
                    content: droppedContents[index],
                    index: index,
                    onDrop: handleDrop,
                    onSlotMove: handleSlotMove
                )
            }
        }
    }

    private var lowerSlotRow: some View {
        HStack(spacing: 15) {
            ForEach(5..<10, id: \.self) { index in
                DropSlot(
                    label: slotLabels[index],
                    content: droppedContents[index],
                    index: index,
                    onDrop: handleDrop,
                    onSlotMove: handleSlotMove
                )
            }
        }
    }

    private var resultArea: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading) {
                Text("送信予定データ:")
                    .font(.caption).foregroundColor(.blue)
                Text(resultHexArrayDescription)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.blue)
            }

            Divider()

            sendRow
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }

    private var sendRow: some View {
        HStack {
            Text(btManager.logMessage)
                .font(.caption)
                .foregroundColor(btManager.isConnected ? .green : .red)
            Spacer()
            Button(action: sendAction) {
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

    // MARK: - 右パネル（タイル一覧）

    private var tilesPanel: some View {
        HStack(alignment: .top, spacing: 0) {
            customTilesColumn
            Divider()
            defaultTilesColumn
        }
        .shadow(radius: 2)
    }

    private var customTilesColumn: some View {
        VStack(spacing: 0) {
            HStack {
                Text("カスタム")
                    .font(.headline)
                Spacer()
                Button(action: { showAddSheet = true }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 12)
            .padding(.horizontal, 12)

            if store.shortcuts.isEmpty {
                emptyCustomPlaceholder
            } else {
                customShortcutList
            }
        }
        .frame(width: tileColumns == 2 ? 276 : 160)
    }

    private var emptyCustomPlaceholder: some View {
        VStack {
            Text("＋ボタンで\n追加できます")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 16)
            Spacer()
        }
    }

    @ViewBuilder
    private var customShortcutList: some View {
        if tileColumns == 2 {
            ScrollView {
                LazyVGrid(columns: [GridItem(.fixed(120)), GridItem(.fixed(120))], spacing: 8) {
                    ForEach(store.shortcuts) { item in
                        CustomDraggableTile(
                            item: item,
                            onEdit: { editingShortcut = item },
                            onDelete: { store.delete(id: item.id) }
                        )
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
            }
        } else {
            List {
                ForEach(store.shortcuts) { item in
                    CustomDraggableTile(
                        item: item,
                        onEdit: { editingShortcut = item },
                        onDelete: { store.delete(id: item.id) }
                    )
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 5, leading: 4, bottom: 5, trailing: 4))
                }
                .onMove { indices, newOffset in
                    store.move(from: indices, to: newOffset)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }

    private var defaultTilesColumn: some View {
        VStack(spacing: 0) {
            Text("デフォルト")
                .font(.headline)
                .padding(.top, 12)

            if tileColumns == 2 {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.fixed(120)), GridItem(.fixed(120))], spacing: 8) {
                        ForEach(sourceTiles, id: \.name) { tile in
                            DraggableTile(name: tile.name, shortcut: tile.shortcut)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)
                }
            } else {
                List {
                    ForEach(sourceTiles, id: \.name) { tile in
                        DraggableTile(name: tile.name, shortcut: tile.shortcut)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 5, leading: 4, bottom: 5, trailing: 4))
                    }
                    .onMove { indices, newOffset in
                        sourceTiles.move(fromOffsets: indices, toOffset: newOffset)
                        saveSourceTilesOrder()
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .frame(width: tileColumns == 2 ? 276 : 160)
    }

    // MARK: - アクション

    private func sendAction() {
        let shortcuts = droppedContents.map { $0?.shortcut }
        let hexArray = KeyConversionManager.convertArray(labels: shortcuts)
        btManager.sendConfigData(hexArray)
    }

    private func handleDrop(index: Int, keyFunc: KeyFunction) {
        droppedContents[index] = keyFunc
        saveData()
    }

    private func handleSlotMove(from: Int, to: Int) {
        let temp = droppedContents[from]
        droppedContents[from] = droppedContents[to]
        droppedContents[to] = temp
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
            var decoded = try JSONDecoder().decode([KeyFunction?].self, from: data)
            while decoded.count < 10 { decoded.append(nil) }
            self.droppedContents = Array(decoded.prefix(10))
        } catch { print("Load failed: \(error)") }
    }

    private func saveSourceTilesOrder() {
        if let data = try? JSONEncoder().encode(sourceTiles) {
            UserDefaults.standard.set(data, forKey: sourceTilesSaveKey)
        }
    }

    private func loadSourceTilesOrder() {
        guard let data = UserDefaults.standard.data(forKey: sourceTilesSaveKey),
              let decoded = try? JSONDecoder().decode([KeyFunction].self, from: data) else { return }
        sourceTiles = decoded
    }

    var resultHexArrayDescription: String {
        let shortcuts = droppedContents.map { $0?.shortcut }
        let hexArray = KeyConversionManager.convertArray(labels: shortcuts)
        let hexStrings = hexArray.map { String(format: "0x%04X", $0) }
        return "[" + hexStrings.joined(separator: ", ") + "]"
    }
}

// MARK: - UI コンポーネント

struct DraggableTile: View {
    let name: String
    let shortcut: String

    var body: some View {
        VStack(spacing: 2) {
            Text(name)
                .font(.subheadline)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .foregroundColor(.primary)

            Text(shortcut)
                .font(.caption2)
                .foregroundColor(.secondary)
                .monospaced()
        }
        .frame(width: 120, height: 60)
        .background(Color.secondaryGroupedBackground)
        .cornerRadius(8)
        .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: 1)
        .draggable("\(name)|\(shortcut)")
    }
}

struct CustomDraggableTile: View {
    let item: CustomShortcut
    var onEdit: () -> Void
    var onDelete: () -> Void

    @State private var isHovered = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 2) {
                Text(item.name)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.primary)

                Text(item.shortcut)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .monospaced()
            }
            .frame(width: 120, height: 60)
            .background(Color.secondaryGroupedBackground)
            .cornerRadius(8)
            .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: 1)
            .draggable("\(item.name)|\(item.shortcut)")

            if isHovered {
                tileActionButtons
            }
        }
        .onHover { hovering in isHovered = hovering }
    }

    private var tileActionButtons: some View {
        HStack(spacing: 4) {
            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .font(.caption2)
                    .padding(4)
                    .background(Color.blue.opacity(0.85))
                    .foregroundColor(.white)
                    .cornerRadius(4)
            }
            .buttonStyle(.plain)

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.caption2)
                    .padding(4)
                    .background(Color.red.opacity(0.85))
                    .foregroundColor(.white)
                    .cornerRadius(4)
            }
            .buttonStyle(.plain)
        }
        .padding(4)
    }
}

struct DropSlot: View {
    let label: String
    let content: KeyFunction?
    let index: Int
    let onDrop: (Int, KeyFunction) -> Void
    let onSlotMove: (Int, Int) -> Void

    @State private var isTargeted = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(isTargeted ? Color.blue.opacity(0.5) : Color.secondaryGroupedBackground)
                .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                .frame(width: 100, height: 100)
                .shadow(color: .black.opacity(0.1), radius: 2, x:0,y:1)

            slotContent
        }
        .frame(width: 100, height: 100)
        .draggable("slot:\(index)|\(content?.name ?? "")|\(content?.shortcut ?? "")")
        .dropDestination(for: String.self) { items, _ in
            handleDropped(items: items)
        } isTargeted: { targeted in
            isTargeted = targeted
        }
    }

    private var slotContent: some View {
        VStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(5)

            Spacer()

            if let content = content {
                Text(content.name)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 10)
            } else {
                Image(systemName: "plus")
                    .font(.title)
                    .foregroundColor(.secondary.opacity(0.3))
            }

            Spacer()
        }
    }

    private func handleDropped(items: [String]) -> Bool {
        guard let item = items.first else { return false }
        if item.hasPrefix("slot:") {
            let rest = String(item.dropFirst(5))
            let parts = rest.split(separator: "|", maxSplits: 2)
            guard parts.count == 3,
                  let fromIndex = Int(parts[0]),
                  !parts[1].isEmpty,
                  fromIndex != index else { return false }
            onSlotMove(fromIndex, index)
            return true
        } else {
            let parts = item.split(separator: "|", maxSplits: 1)
            guard parts.count == 2 else { return false }
            let keyFunc = KeyFunction(name: String(parts[0]), shortcut: String(parts[1]))
            onDrop(index, keyFunc)
            return true
        }
    }
}

// MARK: - カスタムショートカット追加・編集シート

struct CustomShortcutEditorSheet: View {
    @Environment(\.dismiss) var dismiss
    var existing: CustomShortcut?
    var onSave: (String, String) -> Void

    @State private var name: String = ""
    @State private var shortcut: String = ""

    var hexPreview: String {
        guard !shortcut.trimmingCharacters(in: .whitespaces).isEmpty else { return "" }
        let hex = KeyConversionManager.convertToHex(shortcut: shortcut)
        return String(format: "0x%04X", hex)
    }

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !shortcut.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(existing == nil ? "ショートカットを追加" : "ショートカットを編集")
                .font(.headline)

            VStack(alignment: .leading, spacing: 6) {
                Text("名前")
                    .font(.subheadline).foregroundColor(.secondary)
                TextField("例: 保存", text: $name)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("ショートカット")
                    .font(.subheadline).foregroundColor(.secondary)
                TextField("例: command shift s", text: $shortcut)
                    .textFieldStyle(.roundedBorder)
                    .monospaced()

                if !hexPreview.isEmpty {
                    Text("HEXコード: \(hexPreview)")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .monospaced()
                }

                Text("""
                    修飾キー: command / control / shift / alt
                    キー: a-z, 0-9, space, enter, esc, tab, backspace
                         →, ←, ↑, ↓, -, =, [, ], \\, ;, ', ,, ., /
                    """)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.top, 2)
            }

            HStack {
                Button("キャンセル") { dismiss() }
                    .keyboardShortcut(.escape, modifiers: [])
                Spacer()
                Button(existing == nil ? "追加" : "保存") {
                    onSave(
                        name.trimmingCharacters(in: .whitespaces),
                        shortcut.trimmingCharacters(in: .whitespaces)
                    )
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isValid)
                .keyboardShortcut(.return, modifiers: .command)
            }
        }
        .padding(24)
        .frame(minWidth: 340)
        .onAppear {
            if let existing {
                name = existing.name
                shortcut = existing.shortcut
            }
        }
    }
}

// MARK: - 変換ロジック

class KeyConversionManager {

    static func convertToHex(shortcut: String) -> UInt16 {
        let parts = shortcut.lowercased().split(separator: " ")

        var mod: UInt8 = 0x00
        var key: UInt8 = 0x00

        for part in parts {
            switch part {
            case "cmd", "command", "gui": mod |= 0x08
            case "ctrl", "control":       mod |= 0x01
            case "shift":                 mod |= 0x02
            case "alt", "opt", "option":  mod |= 0x04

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

            default:
                if let char = part.first {
                    key = charToHID(char)
                }
            }
        }

        return (UInt16(mod) << 8) | UInt16(key)
    }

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

    static func convertArray(labels: [String?]) -> [UInt16] {
        return labels.map { label in
            guard let text = label else { return 0x0000 }
            return convertToHex(shortcut: text)
        }
    }
}

// MARK: - プレビュー

struct DragDropTilesView_Previews: PreviewProvider {
    static var previews: some View {
        DragDropTilesView(btManager: BluetoothManager())
            .previewInterfaceOrientation(.landscapeLeft)
    }
}

