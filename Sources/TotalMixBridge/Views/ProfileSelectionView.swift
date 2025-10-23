//
//  ProfileSelectionView.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import SwiftUI

struct ProfileSelectionView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if appState.availableProfiles.isEmpty {
                Text("No profiles found")
                    .foregroundColor(.secondary)
                    .font(.caption)
            } else {
                Picker("Profile", selection: $appState.selectedProfile) {
                    Text("Select profile...")
                        .tag(nil as ControlProfile?)

                    ForEach(appState.availableProfiles) { profile in
                        Text(profile.name)
                            .tag(profile as ControlProfile?)
                    }
                }
                .labelsHidden()
                .onChange(of: appState.selectedProfile) { oldValue, newValue in
                    if let profile = newValue {
                        appState.selectProfile(profile)
                    }
                }
            }

            if let profile = appState.selectedProfile {
                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.manufacturer)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("\(profile.channelCount) channels")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

#Preview {
    ProfileSelectionView()
        .environmentObject(AppState())
        .padding()
}
