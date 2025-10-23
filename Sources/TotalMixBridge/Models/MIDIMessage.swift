//
//  MIDIMessage.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import CoreMIDI

/// Represents different types of MIDI messages
enum MIDIMessage: Equatable {
    case noteOn(channel: UInt8, note: UInt8, velocity: UInt8)
    case noteOff(channel: UInt8, note: UInt8, velocity: UInt8)
    case controlChange(channel: UInt8, controller: UInt8, value: UInt8)
    case pitchBend(channel: UInt8, value: UInt16) // 14-bit value (0-16383)
    case programChange(channel: UInt8, program: UInt8)
    case aftertouch(channel: UInt8, pressure: UInt8)
    case sysex(data: Data)
    case unknown(data: Data)

    // MARK: - Initialization

    /// Create MIDI message from raw MIDI packet
    init(from packet: MIDIPacket) {
        let data = Mirror(reflecting: packet.data).children.map { $0.value as! UInt8 }
        let bytes = Array(data.prefix(Int(packet.length)))

        guard !bytes.isEmpty else {
            self = .unknown(data: Data(bytes))
            return
        }

        let status = bytes[0]
        let statusType = status & 0xF0
        let channel = status & 0x0F

        switch statusType {
        case 0x80: // Note Off
            guard bytes.count >= 3 else {
                self = .unknown(data: Data(bytes))
                return
            }
            self = .noteOff(channel: channel, note: bytes[1], velocity: bytes[2])

        case 0x90: // Note On
            guard bytes.count >= 3 else {
                self = .unknown(data: Data(bytes))
                return
            }
            // Note On with velocity 0 is actually Note Off
            if bytes[2] == 0 {
                self = .noteOff(channel: channel, note: bytes[1], velocity: 0)
            } else {
                self = .noteOn(channel: channel, note: bytes[1], velocity: bytes[2])
            }

        case 0xB0: // Control Change
            guard bytes.count >= 3 else {
                self = .unknown(data: Data(bytes))
                return
            }
            self = .controlChange(channel: channel, controller: bytes[1], value: bytes[2])

        case 0xC0: // Program Change
            guard bytes.count >= 2 else {
                self = .unknown(data: Data(bytes))
                return
            }
            self = .programChange(channel: channel, program: bytes[1])

        case 0xD0: // Aftertouch
            guard bytes.count >= 2 else {
                self = .unknown(data: Data(bytes))
                return
            }
            self = .aftertouch(channel: channel, pressure: bytes[1])

        case 0xE0: // Pitch Bend
            guard bytes.count >= 3 else {
                self = .unknown(data: Data(bytes))
                return
            }
            // Combine LSB and MSB into 14-bit value
            let lsb = UInt16(bytes[1])
            let msb = UInt16(bytes[2])
            let value = (msb << 7) | lsb
            self = .pitchBend(channel: channel, value: value)

        case 0xF0: // System messages
            if status == 0xF0 {
                self = .sysex(data: Data(bytes))
            } else {
                self = .unknown(data: Data(bytes))
            }

        default:
            self = .unknown(data: Data(bytes))
        }
    }

    // MARK: - Conversion

    /// Convert message to MIDI bytes for transmission
    func toBytes() -> [UInt8] {
        switch self {
        case .noteOn(let channel, let note, let velocity):
            return [0x90 | channel, note, velocity]

        case .noteOff(let channel, let note, let velocity):
            return [0x80 | channel, note, velocity]

        case .controlChange(let channel, let controller, let value):
            return [0xB0 | channel, controller, value]

        case .pitchBend(let channel, let value):
            let lsb = UInt8(value & 0x7F)
            let msb = UInt8((value >> 7) & 0x7F)
            return [0xE0 | channel, lsb, msb]

        case .programChange(let channel, let program):
            return [0xC0 | channel, program]

        case .aftertouch(let channel, let pressure):
            return [0xD0 | channel, pressure]

        case .sysex(let data):
            return Array(data)

        case .unknown(let data):
            return Array(data)
        }
    }

    /// Convert to MIDI packet list for CoreMIDI
    func toPacketList() -> MIDIPacketList {
        var packetList = MIDIPacketList()
        var packet = MIDIPacketListInit(&packetList)

        let bytes = toBytes()
        _ = bytes.withUnsafeBufferPointer { buffer in
            MIDIPacketListAdd(
                &packetList,
                1024,
                packet,
                0,
                buffer.count,
                buffer.baseAddress
            )
        }

        return packetList
    }
}

// MARK: - CustomStringConvertible

extension MIDIMessage: CustomStringConvertible {
    var description: String {
        switch self {
        case .noteOn(let channel, let note, let velocity):
            return "NoteOn(ch: \(channel), note: \(note), vel: \(velocity))"
        case .noteOff(let channel, let note, let velocity):
            return "NoteOff(ch: \(channel), note: \(note), vel: \(velocity))"
        case .controlChange(let channel, let controller, let value):
            return "CC(ch: \(channel), cc: \(controller), val: \(value))"
        case .pitchBend(let channel, let value):
            return "PitchBend(ch: \(channel), val: \(value))"
        case .programChange(let channel, let program):
            return "ProgramChange(ch: \(channel), prog: \(program))"
        case .aftertouch(let channel, let pressure):
            return "Aftertouch(ch: \(channel), pressure: \(pressure))"
        case .sysex(let data):
            return "SysEx(\(data.count) bytes)"
        case .unknown(let data):
            return "Unknown(\(data.count) bytes)"
        }
    }
}
