//
//  SettingsView.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            OSCSettingsView()
                .tabItem {
                    Label("OSC", systemImage: "network")
                }

            ProfilesSettingsView()
                .tabItem {
                    Label("Profiles", systemImage: "list.bullet")
                }
        }
        .frame(width: 500, height: 400)
    }
}

struct GeneralSettingsView: View {
    var body: some View {
        Form {
            Section("Application") {
                Toggle("Launch at login", isOn: .constant(false))
                Toggle("Show in menu bar", isOn: .constant(false))
            }

            Section("Performance") {
                Picker("Update Rate", selection: .constant(60)) {
                    Text("30 Hz").tag(30)
                    Text("60 Hz").tag(60)
                    Text("120 Hz").tag(120)
                }

                Toggle("Enable verbose logging", isOn: .constant(false))
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct OSCSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Form {
            Section("TotalMix Connection") {
                TextField("Host", text: $appState.oscConfiguration.host)
                TextField("Send Port", value: $appState.oscConfiguration.sendPort, format: .number)
                TextField("Receive Port", value: $appState.oscConfiguration.receivePort, format: .number)
            }

            Section {
                Button("Reset to Defaults") {
                    appState.oscConfiguration = .defaultConfiguration
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct ProfilesSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack {
            List(appState.availableProfiles) { profile in
                HStack {
                    VStack(alignment: .leading) {
                        Text(profile.name)
                            .font(.headline)
                        Text(profile.manufacturer)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    if appState.selectedProfile?.id == profile.id {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.blue)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    appState.selectProfile(profile)
                }
            }
        }
        .padding()
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState())
}
