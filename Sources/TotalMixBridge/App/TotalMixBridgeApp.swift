//
//  TotalMixBridgeApp.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import SwiftUI

@main
struct TotalMixBridgeApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(appState)
                .frame(minWidth: 800, minHeight: 600)
        }
        .windowResizability(.contentSize)

        #if os(macOS)
        Settings {
            SettingsView()
                .environmentObject(appState)
        }
        #endif
    }
}
