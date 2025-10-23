//
//  ConnectionStatusView.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import SwiftUI

struct ConnectionStatusView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack(spacing: 12) {
            // MIDI status
            StatusIndicator(
                label: "MIDI",
                isConnected: midiIsConnected
            )

            // OSC status
            StatusIndicator(
                label: "OSC",
                isConnected: oscIsConnected
            )
        }
    }

    private var midiIsConnected: Bool {
        if case .connected = appState.connectionState {
            return true
        }
        return false
    }

    private var oscIsConnected: Bool {
        if case .connected = appState.oscConnectionState {
            return true
        }
        return false
    }
}

struct StatusIndicator: View {
    let label: String
    let isConnected: Bool

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(isConnected ? Color.green : Color.red)
                .frame(width: 8, height: 8)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    ConnectionStatusView()
        .environmentObject(AppState())
}
