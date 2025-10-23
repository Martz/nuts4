//
//  AppState.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import Combine
import SwiftUI

/// Central application state coordinator
@MainActor
class AppState: ObservableObject {
    // MARK: - Published Properties

    @Published var midiDevices: [MIDIDevice] = []
    @Published var selectedDevice: MIDIDevice?
    @Published var connectionState: ConnectionState = .disconnected

    @Published var oscConfiguration: OSCConfiguration = .defaultConfiguration
    @Published var oscConnectionState: OSCConnectionState = .disconnected

    @Published var availableProfiles: [ControlProfile] = []
    @Published var selectedProfile: ControlProfile?

    @Published var mixerState: MixerState = MixerState()

    @Published var errorMessage: String?
    @Published var showingError: Bool = false

    // MARK: - Services

    private let midiManager: MIDIManagerProtocol
    private let oscClient: OSCClientProtocol
    private let messageRouter: MessageRouterProtocol
    private let stateManager: StateManagerProtocol
    private let profileManager: ProfileManagerProtocol

    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init(
        midiManager: MIDIManagerProtocol,
        oscClient: OSCClientProtocol,
        messageRouter: MessageRouterProtocol,
        stateManager: StateManagerProtocol,
        profileManager: ProfileManagerProtocol
    ) {
        self.midiManager = midiManager
        self.oscClient = oscClient
        self.messageRouter = messageRouter
        self.stateManager = stateManager
        self.profileManager = profileManager

        setupBindings()
        loadProfiles()
    }

    /// Convenience initializer with default services
    convenience init() {
        let stateManager = StateManager()
        let midiManager = MIDIManager()
        let oscClient = OSCClient()
        let messageRouter = MessageRouter(stateManager: stateManager)
        let profileManager = ProfileManager()

        self.init(
            midiManager: midiManager,
            oscClient: oscClient,
            messageRouter: messageRouter,
            stateManager: stateManager,
            profileManager: profileManager
        )
    }

    // MARK: - Setup

    private func setupBindings() {
        // MIDI devices
        midiManager.availableDevices
            .receive(on: DispatchQueue.main)
            .assign(to: &$midiDevices)

        // MIDI connection state
        midiManager.connectionState
            .receive(on: DispatchQueue.main)
            .assign(to: &$connectionState)

        // OSC connection state
        oscClient.connectionState
            .receive(on: DispatchQueue.main)
            .assign(to: &$oscConnectionState)

        // Mixer state
        stateManager.mixerState
            .receive(on: DispatchQueue.main)
            .assign(to: &$mixerState)

        // Available profiles
        profileManager.availableProfiles
            .receive(on: DispatchQueue.main)
            .assign(to: &$availableProfiles)

        // Current profile
        profileManager.currentProfile
            .receive(on: DispatchQueue.main)
            .assign(to: &$selectedProfile)

        // MIDI messages -> OSC
        midiManager.receivedMessages
            .sink { [weak self] message in
                self?.handleMIDIMessage(message)
            }
            .store(in: &cancellables)

        // OSC messages -> MIDI
        oscClient.receivedMessages
            .sink { [weak self] message in
                self?.handleOSCMessage(message)
            }
            .store(in: &cancellables)
    }

    private func loadProfiles() {
        profileManager.loadProfiles()
    }

    // MARK: - Public Methods

    func connectMIDI(to device: MIDIDevice) {
        do {
            try midiManager.connect(to: device)
            selectedDevice = device

            // Auto-select matching profile
            if let profile = profileManager.findProfile(forDevice: device.name) {
                selectProfile(profile)
            }
        } catch {
            handleError(error)
        }
    }

    func disconnectMIDI() {
        midiManager.disconnect()
        selectedDevice = nil
    }

    func connectOSC() {
        do {
            try oscClient.connect(configuration: oscConfiguration)
        } catch {
            handleError(error)
        }
    }

    func disconnectOSC() {
        oscClient.disconnect()
    }

    func selectProfile(_ profile: ControlProfile) {
        profileManager.setProfile(profile)
        messageRouter.setProfile(profile)
        selectedProfile = profile

        // Initialize state with profile's channel count
        stateManager.initialize(channelCount: max(profile.channelCount * 3, 24))
    }

    func scanDevices() {
        midiManager.scanDevices()
    }

    // MARK: - Message Handling

    private func handleMIDIMessage(_ message: MIDIMessage) {
        // Route MIDI to OSC
        let oscCommands = messageRouter.route(message)

        // Send OSC commands
        for (address, arguments) in oscCommands {
            do {
                try oscClient.send(address: address, arguments: arguments)
            } catch {
                Logger.error("Failed to send OSC: \(error)", category: .osc)
            }
        }
    }

    private func handleOSCMessage(_ message: OSCMessage) {
        // Translate OSC to MIDI feedback
        let midiMessages = messageRouter.translate(message)

        // Send MIDI feedback
        for midiMessage in midiMessages {
            do {
                try midiManager.send(midiMessage)
            } catch {
                Logger.error("Failed to send MIDI feedback: \(error)", category: .midi)
            }
        }
    }

    // MARK: - Error Handling

    private func handleError(_ error: Error) {
        errorMessage = error.localizedDescription
        showingError = true
        Logger.error(error.localizedDescription, category: .app)
    }
}
