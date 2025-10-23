//
//  ControlProfile.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation

/// Represents a control surface profile defining MIDI to OSC mappings
struct ControlProfile: Identifiable, Codable, Equatable {
    /// Unique profile identifier
    let id: UUID

    /// Profile name (e.g., "Presonus Faderport 8")
    let name: String

    /// Manufacturer name
    let manufacturer: String

    /// MIDI device name pattern for auto-detection
    let devicePattern: String

    /// Profile version
    let version: String

    /// Number of channels this controller supports
    let channelCount: Int

    /// Feature capabilities
    let features: ProfileFeatures

    /// Control mappings
    let mappings: [ControlMapping]

    init(
        id: UUID = UUID(),
        name: String,
        manufacturer: String,
        devicePattern: String,
        version: String = "1.0",
        channelCount: Int,
        features: ProfileFeatures,
        mappings: [ControlMapping]
    ) {
        self.id = id
        self.name = name
        self.manufacturer = manufacturer
        self.devicePattern = devicePattern
        self.version = version
        self.channelCount = channelCount
        self.features = features
        self.mappings = mappings
    }
}

// MARK: - Profile Features

/// Describes the capabilities of a control surface
struct ProfileFeatures: Codable, Equatable {
    /// Has motorized/touch-sensitive faders
    let hasMotorizedFaders: Bool

    /// Has rotary encoders
    let hasEncoders: Bool

    /// Has scribble strips/displays
    let hasScribbleStrips: Bool

    /// Has transport controls
    let hasTransport: Bool

    /// Supports color feedback (LEDs, etc.)
    let supportsColors: Bool

    init(
        hasMotorizedFaders: Bool = false,
        hasEncoders: Bool = false,
        hasScribbleStrips: Bool = false,
        hasTransport: Bool = false,
        supportsColors: Bool = false
    ) {
        self.hasMotorizedFaders = hasMotorizedFaders
        self.hasEncoders = hasEncoders
        self.hasScribbleStrips = hasScribbleStrips
        self.hasTransport = hasTransport
        self.supportsColors = supportsColors
    }
}

// MARK: - Control Mapping

/// Maps a physical control to an OSC parameter
struct ControlMapping: Identifiable, Codable, Equatable {
    /// Unique mapping identifier
    let id: UUID

    /// Type of physical control
    let controlType: ControlType

    /// Index of this control (0-based)
    let controlIndex: Int

    /// MIDI channel (0-15)
    let midiChannel: UInt8

    /// Type of MIDI message
    let midiMessageType: MIDIMessageType

    /// MIDI note number (for note-based controls)
    let midiNote: UInt8?

    /// MIDI CC number (for CC-based controls)
    let midiCC: UInt8?

    /// OSC address pattern (e.g., "/1/volume{channel}")
    let oscAddress: String

    /// Parameter type being controlled
    let parameterType: ParameterType

    /// Value range (min, max) - optional
    let range: ValueRange?

    init(
        id: UUID = UUID(),
        controlType: ControlType,
        controlIndex: Int,
        midiChannel: UInt8,
        midiMessageType: MIDIMessageType,
        midiNote: UInt8? = nil,
        midiCC: UInt8? = nil,
        oscAddress: String,
        parameterType: ParameterType,
        range: ValueRange? = nil
    ) {
        self.id = id
        self.controlType = controlType
        self.controlIndex = controlIndex
        self.midiChannel = midiChannel
        self.midiMessageType = midiMessageType
        self.midiNote = midiNote
        self.midiCC = midiCC
        self.oscAddress = oscAddress
        self.parameterType = parameterType
        self.range = range
    }
}

// MARK: - Control Type

/// Type of physical control on the surface
enum ControlType: String, Codable {
    case fader
    case rotary
    case button
    case transport
}

// MARK: - MIDI Message Type

/// Type of MIDI message for the control
enum MIDIMessageType: String, Codable {
    case noteOn
    case noteOff
    case controlChange
    case pitchBend
    case programChange
}

// MARK: - Parameter Type

/// Type of parameter being controlled
enum ParameterType: String, Codable {
    case volume
    case pan
    case mute
    case solo
    case select
    case bank
    case master
}

// MARK: - Value Range

/// Defines the value range for a parameter
struct ValueRange: Codable, Equatable {
    let min: Float
    let max: Float

    init(min: Float, max: Float) {
        self.min = min
        self.max = max
    }

    static let normalized = ValueRange(min: 0.0, max: 1.0)
    static let bipolar = ValueRange(min: -1.0, max: 1.0)
}

// MARK: - Profile Error

enum ProfileError: Error, LocalizedError {
    case fileNotFound(String)
    case invalidFormat(String)
    case validationFailed(String)
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .fileNotFound(let name):
            return "Profile file not found: \(name)"
        case .invalidFormat(let reason):
            return "Invalid profile format: \(reason)"
        case .validationFailed(let reason):
            return "Profile validation failed: \(reason)"
        case .saveFailed(let reason):
            return "Failed to save profile: \(reason)"
        }
    }
}
