//
//  DeviceSelectionView.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import SwiftUI

struct DeviceSelectionView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Device picker
            if appState.midiDevices.isEmpty {
                Text("No MIDI devices found")
                    .foregroundColor(.secondary)
                    .font(.caption)
            } else {
                Picker("Device", selection: $appState.selectedDevice) {
                    Text("Select device...")
                        .tag(nil as MIDIDevice?)

                    ForEach(appState.midiDevices) { device in
                        Text(device.description)
                            .tag(device as MIDIDevice?)
                    }
                }
                .labelsHidden()
            }

            // Buttons
            HStack {
                Button("Scan") {
                    appState.scanDevices()
                }
                .buttonStyle(.borderless)

                Spacer()

                if let device = appState.selectedDevice {
                    if case .connected = appState.connectionState {
                        Button("Disconnect") {
                            appState.disconnectMIDI()
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Button("Connect") {
                            appState.connectMIDI(to: device)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
    }
}

#Preview {
    DeviceSelectionView()
        .environmentObject(AppState())
        .padding()
}
