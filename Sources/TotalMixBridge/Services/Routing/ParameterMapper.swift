//
//  ParameterMapper.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation

/// Maps between MIDI and OSC parameter values
struct ParameterMapper {
    // MARK: - Constants

    private static let midiMax7Bit: Float = 127.0
    private static let midiMax14Bit: Float = 16383.0

    // MARK: - Pitch Bend Mapping (14-bit)

    /// Convert MIDI pitch bend (0-16383) to normalized float (0.0-1.0)
    func mapPitchBendToFloat(_ value: UInt16) -> Float {
        return Float(value) / Self.midiMax14Bit
    }

    /// Convert normalized float (0.0-1.0) to MIDI pitch bend (0-16383)
    func mapFloatToPitchBend(_ value: Float) -> UInt16 {
        let clamped = max(0.0, min(1.0, value))
        return UInt16(clamped * Self.midiMax14Bit)
    }

    // MARK: - Control Change Mapping (7-bit)

    /// Convert MIDI CC (0-127) to normalized float (0.0-1.0)
    func mapCCToFloat(_ value: UInt8) -> Float {
        return Float(value) / Self.midiMax7Bit
    }

    /// Convert normalized float (0.0-1.0) to MIDI CC (0-127)
    func mapFloatToCC(_ value: Float) -> UInt8 {
        let clamped = max(0.0, min(1.0, value))
        return UInt8(clamped * Self.midiMax7Bit)
    }

    // MARK: - Bipolar Mapping (Pan)

    /// Convert MIDI CC (0-127) to bipolar float (-1.0 to 1.0)
    func mapCCToBipolar(_ value: UInt8) -> Float {
        // 0 = -1.0 (full left), 64 = 0.0 (center), 127 = 1.0 (full right)
        return (Float(value) - 64.0) / 64.0
    }

    /// Convert bipolar float (-1.0 to 1.0) to MIDI CC (0-127)
    func mapBipolarToCC(_ value: Float) -> UInt8 {
        let clamped = max(-1.0, min(1.0, value))
        let scaled = (clamped * 64.0) + 64.0
        return UInt8(scaled)
    }

    // MARK: - Decibel Conversion

    /// Convert linear gain (0.0-1.0) to decibels
    func linearToDecibels(_ linear: Float) -> Float {
        guard linear > 0 else {
            return -100.0 // -inf dB
        }
        return 20.0 * log10(linear)
    }

    /// Convert decibels to linear gain (0.0-1.0)
    func decibelsToLinear(_ db: Float) -> Float {
        return pow(10.0, db / 20.0)
    }

    // MARK: - Velocity Mapping

    /// Convert boolean state to MIDI velocity
    func boolToVelocity(_ value: Bool) -> UInt8 {
        return value ? 127 : 0
    }

    /// Convert MIDI velocity to boolean (anything > 0 is true)
    func velocityToBool(_ velocity: UInt8) -> Bool {
        return velocity > 0
    }

    // MARK: - Range Mapping

    /// Map a value from one range to another
    func map(
        value: Float,
        fromRange: ClosedRange<Float>,
        toRange: ClosedRange<Float>
    ) -> Float {
        let normalized = (value - fromRange.lowerBound) / (fromRange.upperBound - fromRange.lowerBound)
        let clamped = max(0.0, min(1.0, normalized))
        return toRange.lowerBound + (clamped * (toRange.upperBound - toRange.lowerBound))
    }
}
