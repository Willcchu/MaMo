//
//  ContentView.swift
//  MaMo
//
//  Created by CHUN CHU on 2025-10-23.
//

import SwiftUI

struct ContentView: View {
    @State private var tabSelection = 1
    @StateObject private var userSettings = UserSettings()
    @StateObject private var billManager = CyclingBillManager.shared
    @State var presentSideMenu = false

    var body: some View {
        NavigationView {
            ZStack {
                VStack {
                    TabView(selection: $tabSelection) {
                        HomeView()
                            .tag(1)

                        StatsView()
                            .tag(2)

                        HistoryView()
                            .tag(3)

                        SettingsView()
                            .tag(4)
                    }
                    .overlay(alignment: .bottom) {
                        CustomTabView(tabSelection: $tabSelection)
                    }
                }
                .background(Color.bg)
            }
        }
        .environmentObject(userSettings)    // ✅ 注入环境
        .environmentObject(billManager)     // ✅ 注入账单周期管理器
        .ignoresSafeArea(.all, edges: .bottom)
        .accentColor(.black)
        .onAppear {
            billManager.checkCycleAndArchiveIfNeeded(startDay: userSettings.monthStartDay)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(UserSettings())
        .environmentObject(CyclingBillManager.shared)
}

