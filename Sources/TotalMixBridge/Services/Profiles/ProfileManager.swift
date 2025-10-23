//
//  ProfileManager.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import Combine

/// Protocol for managing control surface profiles
protocol ProfileManagerProtocol: AnyObject {
    /// Available profiles
    var availableProfiles: AnyPublisher<[ControlProfile], Never> { get }

    /// Current active profile
    var currentProfile: AnyPublisher<ControlProfile?, Never> { get }

    /// Load all profiles (built-in and user)
    func loadProfiles()

    /// Set active profile
    func setProfile(_ profile: ControlProfile)

    /// Save a user profile
    func saveProfile(_ profile: ControlProfile) throws

    /// Delete a user profile
    func deleteProfile(_ id: UUID) throws

    /// Find profile matching device name
    func findProfile(forDevice deviceName: String) -> ControlProfile?
}

/// Manages loading, saving, and selection of control surface profiles
final class ProfileManager: ProfileManagerProtocol {
    // MARK: - Properties

    private let profilesSubject = CurrentValueSubject<[ControlProfile], Never>([])
    private let currentProfileSubject = CurrentValueSubject<ControlProfile?, Never>(nil)

    private let fileManager: FileManager
    private let userProfilesDirectory: URL

    // MARK: - Published Properties

    var availableProfiles: AnyPublisher<[ControlProfile], Never> {
        profilesSubject.eraseToAnyPublisher()
    }

    var currentProfile: AnyPublisher<ControlProfile?, Never> {
        currentProfileSubject.eraseToAnyPublisher()
    }

    // MARK: - Initialization

    init() {
        self.fileManager = .default

        // Get user profiles directory in Application Support
        let appSupport = fileManager.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first!

        self.userProfilesDirectory = appSupport
            .appendingPathComponent("TotalMixBridge")
            .appendingPathComponent("Profiles")

        // Create directory if needed
        try? fileManager.createDirectory(
            at: userProfilesDirectory,
            withIntermediateDirectories: true
        )

        loadProfiles()
    }

    // MARK: - Public Methods

    func loadProfiles() {
        var profiles: [ControlProfile] = []

        // Load built-in profiles (will be created separately)
        profiles.append(contentsOf: loadBuiltInProfiles())

        // Load user profiles
        profiles.append(contentsOf: loadUserProfiles())

        profilesSubject.send(profiles)

        print("📋 Loaded \(profiles.count) profiles")
    }

    func setProfile(_ profile: ControlProfile) {
        currentProfileSubject.send(profile)
        print("✅ Active profile: \(profile.name)")
    }

    func saveProfile(_ profile: ControlProfile) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(profile)
        let filename = "\(profile.id.uuidString).json"
        let fileURL = userProfilesDirectory.appendingPathComponent(filename)

        try data.write(to: fileURL)

        print("💾 Saved profile: \(profile.name)")

        // Reload profiles
        loadProfiles()
    }

    func deleteProfile(_ id: UUID) throws {
        let filename = "\(id.uuidString).json"
        let fileURL = userProfilesDirectory.appendingPathComponent(filename)

        try fileManager.removeItem(at: fileURL)

        print("🗑 Deleted profile: \(id)")

        // Reload profiles
        loadProfiles()
    }

    func findProfile(forDevice deviceName: String) -> ControlProfile? {
        return profilesSubject.value.first { profile in
            deviceName.contains(profile.devicePattern)
        }
    }

    // MARK: - Private Methods

    private func loadBuiltInProfiles() -> [ControlProfile] {
        var profiles: [ControlProfile] = []

        // These will be loaded from Resources/Profiles
        // For now, return empty array - profiles will be added as JSON files
        if let bundleURL = Bundle.main.resourceURL?.appendingPathComponent("Profiles") {
            profiles.append(contentsOf: loadProfilesFrom(directory: bundleURL))
        }

        return profiles
    }

    private func loadUserProfiles() -> [ControlProfile] {
        return loadProfilesFrom(directory: userProfilesDirectory)
    }

    private func loadProfilesFrom(directory: URL) -> [ControlProfile] {
        var profiles: [ControlProfile] = []

        guard let files = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil
        ) else {
            return profiles
        }

        for file in files where file.pathExtension == "json" {
            if let profile = loadProfile(from: file) {
                profiles.append(profile)
            }
        }

        return profiles
    }

    private func loadProfile(from url: URL) -> ControlProfile? {
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            let profile = try decoder.decode(ControlProfile.self, from: data)
            return profile
        } catch {
            print("⚠️ Failed to load profile from \(url.lastPathComponent): \(error)")
            return nil
        }
    }
}
