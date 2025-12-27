//
//  BluetoothManager.swift
//  Bluetooth_keybord_Util
//
//  Created by 綾遼也 on 2025/12/12.
//
import Foundation
import CoreBluetooth
import Combine

class BluetoothManager: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {

    @Published var isConnected: Bool = false
    @Published var logMessage: String = "未接続"
    
    private var centralManager: CBCentralManager!
    
    // 発見または接続したデバイス名を保持する変数
    @Published var deviceNames: [String] = []
    
    // 接続状態のメッセージ（デバッグ用）
    @Published var statusMessage: String = "初期化中..."

    override init() {
        super.init()
        // Bluetooth機能の初期化
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    // Bluetoothの状態が変化した時に呼ばれる
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            statusMessage = "スキャン中..."
            // 周囲のデバイスをスキャン開始
            // withServices: nil にすると全てのデバイスを探すが、本来は特定のUUIDを指定するのがマナー
            centralManager.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        case .poweredOff:
            statusMessage = "Bluetoothがオフです"
        case .unauthorized:
            statusMessage = "Bluetoothの権限がありません"
        default:
            statusMessage = "Bluetooth待機中"
        }
    }

    // デバイスを発見した時に呼ばれる
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        // 名前があるデバイスだけをリストに追加
        if let name = peripheral.name {
            if !deviceNames.contains(name) {
                DispatchQueue.main.async {
                    self.deviceNames.append(name)
                }
            }
        }
    }
    func sendConfigData(_ hexArray: [UInt16]) {
        guard isConnected else {
            logMessage = "エラー: デバイスが接続されていません"
            return
        }
        
        logMessage = "送信中..."
        
        // UInt16配列をData型に変換（ESP32に送信するため）
        var data = Data()
        for value in hexArray {
            // リトルエンディアンで2バイトに変換
            data.append(UInt8(value & 0xFF))        // 下位バイト
            data.append(UInt8((value >> 8) & 0xFF)) // 上位バイト
        }
        
        // ここで実際のBLE書き込み処理を実装
        // 例: peripheral?.writeValue(data, for: writeCharacteristic, type: .withResponse)
        
        print("送信データ: \(hexArray.map { String(format: "0x%04X", $0) }.joined(separator: ", "))")
        logMessage = "送信完了 (\(hexArray.count)個のキー)"
    }
    
}
