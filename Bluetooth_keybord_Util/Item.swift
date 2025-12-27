//
//  Item.swift
//  Bluetooth_keybord_Util
//
//  Created by 綾遼也 on 2025/12/11.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
