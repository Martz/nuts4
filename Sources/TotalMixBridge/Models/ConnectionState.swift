//
//  ConnectionState.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation

/// Overall connection state for MIDI and OSC
enum ConnectionState: Equatable {
    case disconnected
    case connecting
    case connected(MIDIDevice)
    case error(ConnectionError)
}

/// Connection errors
enum ConnectionError: Error, LocalizedError, Equatable {
    case midiDeviceNotFound
    case midiConnectionFailed(String)
    case oscConnectionFailed(String)
    case deviceDisconnected
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .midiDeviceNotFound:
            return "MIDI device not found"
        case .midiConnectionFailed(let reason):
            return "MIDI connection failed: \(reason)"
        case .oscConnectionFailed(let reason):
            return "OSC connection failed: \(reason)"
        case .deviceDisconnected:
            return "Device disconnected"
        case .unknown(let reason):
            return "Unknown error: \(reason)"
        }
    }

    static func == (lhs: ConnectionError, rhs: ConnectionError) -> Bool {
        switch (lhs, rhs) {
        case (.midiDeviceNotFound, .midiDeviceNotFound):
            return true
        case (.midiConnectionFailed(let l), .midiConnectionFailed(let r)):
            return l == r
        case (.oscConnectionFailed(let l), .oscConnectionFailed(let r)):
            return l == r
        case (.deviceDisconnected, .deviceDisconnected):
            return true
        case (.unknown(let l), .unknown(let r)):
            return l == r
        default:
            return false
        }
    }
}
