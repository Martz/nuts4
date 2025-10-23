//
//  OSCConfigView.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import SwiftUI

struct OSCConfigView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Host
            HStack {
                Text("Host:")
                    .font(.caption)
                TextField("localhost", text: $appState.oscConfiguration.host)
                    .textFieldStyle(.roundedBorder)
            }

            // Send port
            HStack {
                Text("Send Port:")
                    .font(.caption)
                TextField("7001", value: $appState.oscConfiguration.sendPort, format: .number)
                    .textFieldStyle(.roundedBorder)
            }

            // Receive port
            HStack {
                Text("Receive Port:")
                    .font(.caption)
                TextField("9001", value: $appState.oscConfiguration.receivePort, format: .number)
                    .textFieldStyle(.roundedBorder)
            }

            // Connect button
            HStack {
                Spacer()

                if case .connected = appState.oscConnectionState {
                    Button("Disconnect") {
                        appState.disconnectOSC()
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Connect") {
                        appState.connectOSC()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}

#Preview {
    OSCConfigView()
        .environmentObject(AppState())
        .padding()
}
