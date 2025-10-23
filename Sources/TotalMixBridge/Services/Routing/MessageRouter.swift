//
//  MessageRouter.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import Combine

/// Protocol for message routing and translation
protocol MessageRouterProtocol: AnyObject {
    /// Set active profile
    func setProfile(_ profile: ControlProfile)

    /// Route MIDI message to OSC commands
    func route(_ message: MIDIMessage) -> [(address: String, arguments: [Any])]

    /// Translate OSC feedback to MIDI messages
    func translate(_ message: OSCMessage) -> [MIDIMessage]
}

/// Routes and translates messages between MIDI and OSC
final class MessageRouter: MessageRouterProtocol {
    // MARK: - Properties

    private var currentProfile: ControlProfile?
    private let stateManager: StateManagerProtocol
    private let parameterMapper: ParameterMapper

    private let routingQueue = DispatchQueue(
        label: "com.totalmixbridge.routing",
        qos: .userInteractive
    )

    // MARK: - Initialization

    init(stateManager: StateManagerProtocol) {
        self.stateManager = stateManager
        self.parameterMapper = ParameterMapper()
    }

    // MARK: - Public Methods

    func setProfile(_ profile: ControlProfile) {
        routingQueue.sync {
            currentProfile = profile
            print("📋 Profile set: \(profile.name)")
        }
    }

    func route(_ message: MIDIMessage) -> [(address: String, arguments: [Any])] {
        return routingQueue.sync {
            guard let profile = currentProfile else {
                return []
            }

            return routeMIDIToOSC(message, using: profile)
        }
    }

    func translate(_ message: OSCMessage) -> [MIDIMessage] {
        return routingQueue.sync {
            guard let profile = currentProfile else {
                return []
            }

            return translateOSCToMIDI(message, using: profile)
        }
    }

    // MARK: - Private Methods

    private func routeMIDIToOSC(
        _ message: MIDIMessage,
        using profile: ControlProfile
    ) -> [(address: String, arguments: [Any])] {
        // Find matching mapping for this MIDI message
        guard let mapping = findMapping(for: message, in: profile) else {
            return []
        }

        // Translate based on parameter type
        switch mapping.parameterType {
        case .volume:
            return handleVolumeChange(message, mapping: mapping)

        case .pan:
            return handlePanChange(message, mapping: mapping)

        case .mute:
            return handleMuteToggle(message, mapping: mapping)

        case .solo:
            return handleSoloToggle(message, mapping: mapping)

        case .select:
            return handleChannelSelect(message, mapping: mapping)

        case .bank:
            return handleBankChange(message, mapping: mapping)

        case .master:
            return handleMasterChange(message, mapping: mapping)
        }
    }

    private func handleVolumeChange(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [(address: String, arguments: [Any])] {
        guard case .pitchBend(_, let value) = message else {
            return []
        }

        // Convert 14-bit MIDI (0-16383) to normalized float (0.0-1.0)
        let normalized = parameterMapper.mapPitchBendToFloat(value)

        // Calculate channel index based on bank offset
        let channelIndex = calculateChannelIndex(from: mapping)

        // Update state
        stateManager.updateChannelVolume(channelIndex, value: normalized)

        // Build OSC address
        let address = TotalMixOSCAddress.volume(channel: channelIndex)

        return [(address: address, arguments: [normalized])]
    }

    private func handlePanChange(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [(address: String, arguments: [Any])] {
        guard case .controlChange(_, _, let value) = message else {
            return []
        }

        // Convert MIDI CC (0-127) to bipolar float (-1.0 to 1.0)
        let panValue = parameterMapper.mapCCToBipolar(value)

        let channelIndex = calculateChannelIndex(from: mapping)
        stateManager.updateChannelPan(channelIndex, value: panValue)

        let address = TotalMixOSCAddress.pan(channel: channelIndex)

        return [(address: address, arguments: [panValue])]
    }

    private func handleMuteToggle(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [(address: String, arguments: [Any])] {
        guard case .noteOn(_, _, _) = message else {
            return []
        }

        let channelIndex = calculateChannelIndex(from: mapping)

        // Toggle mute state
        let currentState = stateManager.getChannelMute(channelIndex)
        let newState = !currentState

        stateManager.updateChannelMute(channelIndex, isMuted: newState)

        let address = TotalMixOSCAddress.mute(channel: channelIndex)
        let value = newState ? 1 : 0

        return [(address: address, arguments: [value])]
    }

    private func handleSoloToggle(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [(address: String, arguments: [Any])] {
        guard case .noteOn(_, _, _) = message else {
            return []
        }

        let channelIndex = calculateChannelIndex(from: mapping)

        let currentState = stateManager.getChannelSolo(channelIndex)
        let newState = !currentState

        stateManager.updateChannelSolo(channelIndex, isSolo: newState)

        let address = TotalMixOSCAddress.solo(channel: channelIndex)
        let value = newState ? 1 : 0

        return [(address: address, arguments: [value])]
    }

    private func handleChannelSelect(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [(address: String, arguments: [Any])] {
        let channelIndex = calculateChannelIndex(from: mapping)
        stateManager.selectChannel(channelIndex)

        // No OSC command for select, just local state
        return []
    }

    private func handleBankChange(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [(address: String, arguments: [Any])] {
        // Bank left/right buttons
        guard case .noteOn(_, let note, _) = message else {
            return []
        }

        // Determine direction based on note (profile-specific)
        // For now, assume even notes = bank left, odd = bank right
        let direction = note % 2 == 0 ? -1 : 1

        stateManager.adjustBankOffset(by: direction)

        return []
    }

    private func handleMasterChange(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [(address: String, arguments: [Any])] {
        guard case .pitchBend(_, let value) = message else {
            return []
        }

        let normalized = parameterMapper.mapPitchBendToFloat(value)
        stateManager.updateMasterVolume(normalized)

        return [(address: TotalMixOSCAddress.masterVolume, arguments: [normalized])]
    }

    private func translateOSCToMIDI(
        _ message: OSCMessage,
        using profile: ControlProfile
    ) -> [MIDIMessage] {
        // Parse OSC address to extract channel and parameter type
        guard let (paramType, channel) = parseOSCAddress(message.address) else {
            return []
        }

        // Find reverse mapping
        guard let mapping = findReverseMapping(
            parameterType: paramType,
            channel: channel,
            in: profile
        ) else {
            return []
        }

        switch paramType {
        case .volume:
            return translateVolumeFeedback(message, mapping: mapping)

        case .pan:
            return translatePanFeedback(message, mapping: mapping)

        case .mute:
            return translateMuteFeedback(message, mapping: mapping)

        case .solo:
            return translateSoloFeedback(message, mapping: mapping)

        default:
            return []
        }
    }

    private func translateVolumeFeedback(
        _ message: OSCMessage,
        mapping: ControlMapping
    ) -> [MIDIMessage] {
        guard let value = message.floatValue else {
            return []
        }

        let pitchBendValue = parameterMapper.mapFloatToPitchBend(value)

        return [.pitchBend(channel: mapping.midiChannel, value: pitchBendValue)]
    }

    private func translatePanFeedback(
        _ message: OSCMessage,
        mapping: ControlMapping
    ) -> [MIDIMessage] {
        guard let value = message.floatValue else {
            return []
        }

        let ccValue = parameterMapper.mapBipolarToCC(value)
        guard let cc = mapping.midiCC else {
            return []
        }

        return [.controlChange(channel: mapping.midiChannel, controller: cc, value: ccValue)]
    }

    private func translateMuteFeedback(
        _ message: OSCMessage,
        mapping: ControlMapping
    ) -> [MIDIMessage] {
        guard let intValue = message.intValue else {
            return []
        }

        let isOn = intValue != 0
        let velocity: UInt8 = isOn ? 127 : 0

        guard let note = mapping.midiNote else {
            return []
        }

        return [.noteOn(channel: mapping.midiChannel, note: note, velocity: velocity)]
    }

    private func translateSoloFeedback(
        _ message: OSCMessage,
        mapping: ControlMapping
    ) -> [MIDIMessage] {
        guard let intValue = message.intValue else {
            return []
        }

        let isOn = intValue != 0
        let velocity: UInt8 = isOn ? 127 : 0

        guard let note = mapping.midiNote else {
            return []
        }

        return [.noteOn(channel: mapping.midiChannel, note: note, velocity: velocity)]
    }

    // MARK: - Helper Methods

    private func findMapping(
        for message: MIDIMessage,
        in profile: ControlProfile
    ) -> ControlMapping? {
        return profile.mappings.first { mapping in
            switch (message, mapping.midiMessageType) {
            case (.noteOn(let ch, let note, _), .noteOn),
                 (.noteOff(let ch, let note, _), .noteOff):
                return ch == mapping.midiChannel && mapping.midiNote == note

            case (.controlChange(let ch, let cc, _), .controlChange):
                return ch == mapping.midiChannel && mapping.midiCC == cc

            case (.pitchBend(let ch, _), .pitchBend):
                return ch == mapping.midiChannel

            default:
                return false
            }
        }
    }

    private func findReverseMapping(
        parameterType: ParameterType,
        channel: Int,
        in profile: ControlProfile
    ) -> ControlMapping? {
        let bankOffset = stateManager.getCurrentBankOffset()

        return profile.mappings.first { mapping in
            guard mapping.parameterType == parameterType else {
                return false
            }

            let mappingChannel = bankOffset + mapping.controlIndex + 1
            return mappingChannel == channel
        }
    }

    private func calculateChannelIndex(from mapping: ControlMapping) -> Int {
        let bankOffset = stateManager.getCurrentBankOffset()
        return bankOffset + mapping.controlIndex + 1
    }

    private func parseOSCAddress(_ address: String) -> (ParameterType, Int)? {
        // Parse addresses like "/1/volume3" -> (volume, 3)
        let components = address.split(separator: "/")
        guard components.count >= 3 else {
            return nil
        }

        let paramString = String(components[2])

        // Extract parameter type and channel number
        if paramString.starts(with: "volume") {
            let channelStr = paramString.dropFirst(6)
            guard let channel = Int(channelStr) else { return nil }
            return (.volume, channel)
        } else if paramString.starts(with: "pan") {
            let channelStr = paramString.dropFirst(3)
            guard let channel = Int(channelStr) else { return nil }
            return (.pan, channel)
        } else if paramString.starts(with: "mute") {
            let channelStr = paramString.dropFirst(4)
            guard let channel = Int(channelStr) else { return nil }
            return (.mute, channel)
        } else if paramString.starts(with: "solo") {
            let channelStr = paramString.dropFirst(4)
            guard let channel = Int(channelStr) else { return nil }
            return (.solo, channel)
        }

        return nil
    }
}
