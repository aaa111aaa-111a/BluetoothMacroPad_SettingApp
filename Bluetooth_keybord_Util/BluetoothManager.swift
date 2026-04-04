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
    private var connectedPeripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?
    
    // 発見または接続したデバイス名を保持する変数
    @Published var deviceNames: [String] = []
    
    // 接続状態のメッセージ（デバッグ用）
    @Published var statusMessage: String = "初期化中..."
    
    // デバイス情報を保持する構造体
    private var discoveredPeripherals: [UUID: CBPeripheral] = [:]
    
    // ここにperipheral側の自作デバイスのUUIDを設定
    private let targetServiceUUID = CBUUID(string: "4fafc201-1fb5-459e-8fcc-c5c9c331914b")
    private let targetCharacteristicUUID = CBUUID(string: "beb5483e-36e1-4688-b7f5-ea07361b26a8")
    override init() {
        super.init()
        // Bluetooth機能の初期化
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }

    // MARK: - CBCentralManagerDelegate
    
    // Bluetoothの状態が変化した時に呼ばれる
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            statusMessage = "スキャン中..."
            
            //--- 既に接続済みのデバイスをチェック ---
                let connectedPeripherals = centralManager.retrieveConnectedPeripherals(withServices: [targetServiceUUID])
                
                if let alreadyConnected = connectedPeripherals.first {
                    statusMessage = "接続済みデバイスを再利用中..."
                    // 既に見つかっているものとして接続処理へ回す
                    self.connectToPeripheral(alreadyConnected)
                } else {
                    // 見つからない場合のみ通常のスキャンを開始
                    centralManager.scanForPeripherals(
                        withServices: [targetServiceUUID],
                        options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
                    )
                }
            // 特定のサービスUUIDを持つデバイスをスキャン
            centralManager.scanForPeripherals(
                withServices: [targetServiceUUID],
                options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
            )
        case .poweredOff:
            statusMessage = "Bluetoothがオフです"
            isConnected = false
        case .unauthorized:
            statusMessage = "Bluetoothの権限がありません"
        default:
            statusMessage = "Bluetooth待機中"
        }
    }

    // デバイスを発見した時に呼ばれる
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                       advertisementData: [String : Any], rssi RSSI: NSNumber) {
        // デバイスを保持
        discoveredPeripherals[peripheral.identifier] = peripheral
        
        // 名前があるデバイスだけをリストに追加
        if let name = peripheral.name {
            if !deviceNames.contains(name) {
                DispatchQueue.main.async {
                    self.deviceNames.append(name)
                }
            }
            
            // 自動的に最初に見つかったデバイスに接続する場合
            // 手動接続したい場合はこの部分をコメントアウト
            if connectedPeripheral == nil {
                connectToPeripheral(peripheral)
            }
        }
    }
    
    // デバイスに接続
    func connectToPeripheral(_ peripheral: CBPeripheral) {
        centralManager.stopScan()
        statusMessage = "接続中..."
        connectedPeripheral = peripheral
        peripheral.delegate = self
        centralManager.connect(peripheral, options: nil)
    }
    
    // 接続成功時
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        statusMessage = "サービス検索中..."
        logMessage = "デバイスに接続しました"
        // サービスを検索
        peripheral.discoverServices([targetServiceUUID])
    }
    
    // 接続失敗時
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        statusMessage = "接続失敗"
        logMessage = "接続エラー: \(error?.localizedDescription ?? "不明")"
        isConnected = false
    }
    
    // 切断時
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        statusMessage = "切断されました"
        logMessage = "デバイスが切断されました"
        isConnected = false
        connectedPeripheral = nil
        writeCharacteristic = nil
        
        // 再接続を試みる場合
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.centralManager.scanForPeripherals(
                withServices: [self.targetServiceUUID],
                options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
            )
        }
    }
    
    // MARK: - CBPeripheralDelegate
    
    // サービス発見時
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else {
            statusMessage = "サービスが見つかりません"
            return
        }
        
        for service in services {
            if service.uuid == targetServiceUUID {
                statusMessage = "キャラクタリスティック検索中..."
                peripheral.discoverCharacteristics([targetCharacteristicUUID], for: service)
            }
        }
    }
    
    // キャラクタリスティック発見時
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let characteristics = service.characteristics else {
            statusMessage = "キャラクタリスティックが見つかりません"
            return
        }
        
        for characteristic in characteristics {
            if characteristic.uuid == targetCharacteristicUUID {
                writeCharacteristic = characteristic
                isConnected = true
                statusMessage = "接続完了"
                logMessage = "送信準備完了 ✓"
                print("書き込み可能なキャラクタリスティックを発見: \(characteristic.uuid)")
            }
        }
    }
    
    // 書き込み完了時
    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error = error {
            logMessage = "送信エラー: \(error.localizedDescription)"
            print("送信エラー: \(error)")
        } else {
            logMessage = "設定を送信しました ✓"
            print("送信成功")
        }
    }
    
    // MARK: - データ送信メソッド
    
    func sendConfigData(_ hexArray: [UInt16]) {
        guard isConnected else {
            logMessage = "エラー: デバイスが接続されていません"
            return
        }
        
        guard let peripheral = connectedPeripheral,
              let characteristic = writeCharacteristic else {
            logMessage = "エラー: 書き込み先が見つかりません"
            return
        }
        
        logMessage = "送信中..."
        
        // UInt16配列をData型に変換（リトルエンディアン形式）
        var data = Data()
        for value in hexArray {
            data.append(UInt8(value & 0xFF))        // 下位バイト
            data.append(UInt8((value >> 8) & 0xFF)) // 上位バイト
        }
        
        print("送信データ: \(hexArray.map { String(format: "0x%04X", $0) }.joined(separator: ", "))")
        print("送信バイト数: \(data.count) bytes")
        
        // BLE経由でデータを書き込み
        peripheral.writeValue(data, for: characteristic, type: .withResponse)
    }
    
    // MARK: - ユーティリティメソッド
    
    // 手動でデバイスに接続する場合
    func connectToDevice(named deviceName: String) {
        for peripheral in discoveredPeripherals.values {
            if peripheral.name == deviceName {
                connectToPeripheral(peripheral)
                return
            }
        }
        logMessage = "デバイスが見つかりません"
    }
    
    // 手動で切断
    func disconnect() {
        if let peripheral = connectedPeripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
    }
    
    // スキャン再開
    func restartScanning() {
        deviceNames.removeAll()
        discoveredPeripherals.removeAll()
        centralManager.scanForPeripherals(
            withServices: [targetServiceUUID],
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
        )
    }
}

