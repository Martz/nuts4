//
//  MIDIDevice.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import CoreMIDI

/// Represents a MIDI device available for connection
struct MIDIDevice: Identifiable, Hashable, Codable {
    /// Unique identifier (MIDI endpoint reference)
    let id: MIDIEndpointRef

    /// Device name
    let name: String

    /// Device manufacturer
    let manufacturer: String

    /// Device model (optional)
    var model: String?

    /// Is the device currently connected
    var isConnected: Bool = false

    init(id: MIDIEndpointRef, name: String, manufacturer: String, model: String? = nil) {
        self.id = id
        self.name = name
        self.manufacturer = manufacturer
        self.model = model
    }
}

// MARK: - CustomStringConvertible

extension MIDIDevice: CustomStringConvertible {
    var description: String {
        "\(manufacturer) \(name)" + (model.map { " (\($0))" } ?? "")
    }
}
