//
//  OSCModels.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation

// MARK: - OSC Configuration

/// Configuration for OSC connection to TotalMix
struct OSCConfiguration: Equatable, Codable {
    /// Host address (typically "localhost" or "127.0.0.1")
    var host: String

    /// Port for sending commands to TotalMix (default: 7001)
    var sendPort: Int

    /// Port for receiving feedback from TotalMix (default: 9001)
    var receivePort: Int

    static let defaultConfiguration = OSCConfiguration(
        host: "127.0.0.1",
        sendPort: 7001,
        receivePort: 9001
    )
}

// MARK: - OSC Connection State

/// Represents the connection state of the OSC client
enum OSCConnectionState: Equatable {
    case disconnected
    case connecting
    case connected(OSCConfiguration)
    case error(String)
}

// MARK: - TotalMix OSC Addresses

/// Common OSC address patterns for TotalMix FX
enum TotalMixOSCAddress {
    /// Volume control: /1/volume{channel}
    static func volume(channel: Int) -> String {
        "/1/volume\(channel)"
    }

    /// Pan control: /1/pan{channel}
    static func pan(channel: Int) -> String {
        "/1/pan\(channel)"
    }

    /// Mute control: /1/mute{channel}
    static func mute(channel: Int) -> String {
        "/1/mute\(channel)"
    }

    /// Solo control: /1/solo{channel}
    static func solo(channel: Int) -> String {
        "/1/solo\(channel)"
    }

    /// Master volume: /1/mastervolume
    static let masterVolume = "/1/mastervolume"

    /// Bus output: /1/busOutput{bus}
    static func busOutput(bus: Int) -> String {
        "/1/busOutput\(bus)"
    }
}

// MARK: - OSC Parameter Types

/// Types of parameters that can be controlled via OSC
enum OSCParameterType: String, Codable {
    case volume
    case pan
    case mute
    case solo
    case select
    case master
    case bus
}

// MARK: - OSC Error

/// Errors that can occur during OSC communication
enum OSCError: Error, LocalizedError {
    case notConnected
    case connectionFailed(String)
    case sendFailed(String)
    case receiveFailed(String)
    case invalidMessage
    case encodingFailed
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "Not connected to TotalMix"
        case .connectionFailed(let reason):
            return "Connection failed: \(reason)"
        case .sendFailed(let reason):
            return "Failed to send OSC message: \(reason)"
        case .receiveFailed(let reason):
            return "Failed to receive OSC message: \(reason)"
        case .invalidMessage:
            return "Invalid OSC message"
        case .encodingFailed:
            return "Failed to encode OSC message"
        case .decodingFailed:
            return "Failed to decode OSC message"
        }
    }
}
