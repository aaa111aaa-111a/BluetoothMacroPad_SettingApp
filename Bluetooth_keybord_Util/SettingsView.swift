//
//  SettingsView.swift
//  Bluetooth_keybord_Util
//
//  Created by 綾遼也 on 2025/12/11.
//

import SwiftUI

struct SettingsView: View {

    /// タブの列挙型
    private enum Tabs: Hashable {
        case general, advanced
    }

    var body: some View {
        TabView {
            // タブ1
            GeneralSettingsView()
                .tabItem {
                    Label("General", systemImage: "gear")
                }
                .tag(Tabs.general)

            // タブ2
            AdvancedSettingsView()
                .tabItem {
                    Label("Advanced", systemImage: "star")
                }
                .tag(Tabs.advanced)
        }
        .padding(20)
        .frame(width: 375, height: 150)
    }

}
