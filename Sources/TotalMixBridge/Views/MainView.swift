//
//  MainView.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import SwiftUI

struct MainView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationSplitView {
            // Sidebar
            SidebarView()
        } content: {
            // Connection and controls
            ConnectionView()
        } detail: {
            // Mixer visualization
            MixerView()
        }
        .navigationTitle("TotalMix MIDI Bridge")
        .alert("Error", isPresented: $appState.showingError) {
            Button("OK") {
                appState.showingError = false
            }
        } message: {
            Text(appState.errorMessage ?? "Unknown error")
        }
        .toolbar {
            ToolbarItemGroup {
                ConnectionStatusView()
            }
        }
    }
}

// MARK: - Sidebar View

struct SidebarView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        List {
            Section("MIDI Device") {
                DeviceSelectionView()
            }

            Section("Control Profile") {
                ProfileSelectionView()
            }

            Section("OSC Configuration") {
                OSCConfigView()
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 250)
    }
}

// MARK: - Connection View

struct ConnectionView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 20) {
            // Connection status cards
            HStack(spacing: 20) {
                ConnectionCard(
                    title: "MIDI",
                    status: connectionStatusText,
                    isConnected: isConnected,
                    icon: "cable.connector"
                )

                ConnectionCard(
                    title: "OSC",
                    status: oscStatusText,
                    isConnected: oscIsConnected,
                    icon: "network"
                )
            }
            .padding()

            Divider()

            // Profile info
            if let profile = appState.selectedProfile {
                ProfileInfoView(profile: profile)
            } else {
                Text("No profile selected")
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var connectionStatusText: String {
        switch appState.connectionState {
        case .disconnected:
            return "Disconnected"
        case .connecting:
            return "Connecting..."
        case .connected(let device):
            return "Connected: \(device.name)"
        case .error(let error):
            return "Error: \(error.localizedDescription)"
        }
    }

    private var isConnected: Bool {
        if case .connected = appState.connectionState {
            return true
        }
        return false
    }

    private var oscStatusText: String {
        switch appState.oscConnectionState {
        case .disconnected:
            return "Disconnected"
        case .connecting:
            return "Connecting..."
        case .connected(let config):
            return "Connected: \(config.host):\(config.sendPort)"
        case .error(let message):
            return "Error: \(message)"
        }
    }

    private var oscIsConnected: Bool {
        if case .connected = appState.oscConnectionState {
            return true
        }
        return false
    }
}

// MARK: - Connection Card

struct ConnectionCard: View {
    let title: String
    let status: String
    let isConnected: Bool
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                Text(title)
                    .font(.headline)

                Spacer()

                Circle()
                    .fill(isConnected ? Color.green : Color.red)
                    .frame(width: 12, height: 12)
            }

            Text(status)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
    }
}

// MARK: - Mixer View

struct MixerView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack {
            // Bank info
            HStack {
                Text("Bank \(appState.mixerState.currentBankNumber(bankSize: 8)) of \(appState.mixerState.totalBanks(bankSize: 8))")
                    .font(.headline)

                Spacer()

                Text("Channels \(appState.mixerState.currentBankOffset + 1) - \(min(appState.mixerState.currentBankOffset + 8, appState.mixerState.channels.count))")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding()

            // Channel strips
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(appState.mixerState.getChannelsForCurrentBank(bankSize: 8)) { channel in
                        ChannelStripView(channel: channel)
                    }
                }
                .padding()
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Channel Strip View

struct ChannelStripView: View {
    let channel: Channel

    var body: some View {
        VStack(spacing: 8) {
            // Channel name
            Text(channel.name)
                .font(.caption)
                .lineLimit(1)

            // Fader visualization
            VStack {
                Rectangle()
                    .fill(Color.blue.opacity(0.3))
                    .frame(width: 40, height: 150)
                    .overlay(
                        GeometryReader { geo in
                            VStack {
                                Spacer()
                                Rectangle()
                                    .fill(Color.blue)
                                    .frame(height: geo.size.height * CGFloat(channel.volume))
                            }
                        }
                    )
                    .cornerRadius(4)

                // Volume text
                Text(String(format: "%.0f%%", channel.volume * 100))
                    .font(.caption2)
            }

            // Mute/Solo buttons
            HStack(spacing: 4) {
                Circle()
                    .fill(channel.isMuted ? Color.red : Color.gray.opacity(0.3))
                    .frame(width: 16, height: 16)
                    .overlay(
                        Text("M")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.white)
                    )

                Circle()
                    .fill(channel.isSolo ? Color.yellow : Color.gray.opacity(0.3))
                    .frame(width: 16, height: 16)
                    .overlay(
                        Text("S")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.white)
                    )
            }

            // Selection indicator
            if channel.isSelected {
                Rectangle()
                    .fill(Color.blue)
                    .frame(height: 2)
            }
        }
        .padding(8)
        .background(channel.isSelected ? Color.blue.opacity(0.1) : Color(.controlBackgroundColor))
        .cornerRadius(8)
        .frame(width: 80)
    }
}

// MARK: - Preview

#Preview {
    MainView()
        .environmentObject(AppState())
        .frame(width: 1000, height: 700)
}
