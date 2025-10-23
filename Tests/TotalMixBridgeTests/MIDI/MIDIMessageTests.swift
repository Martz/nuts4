//
//  MIDIMessageTests.swift
//  TotalMixBridgeTests
//
//  Created by TotalMixBridge on 2025-10-23.
//

import XCTest
@testable import TotalMixBridge

final class MIDIMessageTests: XCTestCase {
    func testNoteOnMessage() {
        let message = MIDIMessage.noteOn(channel: 0, note: 60, velocity: 127)

        XCTAssertEqual(message, .noteOn(channel: 0, note: 60, velocity: 127))

        let bytes = message.toBytes()
        XCTAssertEqual(bytes.count, 3)
        XCTAssertEqual(bytes[0], 0x90) // Note On, channel 0
        XCTAssertEqual(bytes[1], 60)   // Note number
        XCTAssertEqual(bytes[2], 127)  // Velocity
    }

    func testNoteOffMessage() {
        let message = MIDIMessage.noteOff(channel: 0, note: 60, velocity: 0)

        let bytes = message.toBytes()
        XCTAssertEqual(bytes.count, 3)
        XCTAssertEqual(bytes[0], 0x80) // Note Off, channel 0
        XCTAssertEqual(bytes[1], 60)
        XCTAssertEqual(bytes[2], 0)
    }

    func testControlChangeMessage() {
        let message = MIDIMessage.controlChange(channel: 0, controller: 7, value: 100)

        let bytes = message.toBytes()
        XCTAssertEqual(bytes.count, 3)
        XCTAssertEqual(bytes[0], 0xB0) // Control Change, channel 0
        XCTAssertEqual(bytes[1], 7)    // Controller number
        XCTAssertEqual(bytes[2], 100)  // Value
    }

    func testPitchBendMessage() {
        let message = MIDIMessage.pitchBend(channel: 0, value: 8192) // Center position

        let bytes = message.toBytes()
        XCTAssertEqual(bytes.count, 3)
        XCTAssertEqual(bytes[0], 0xE0) // Pitch Bend, channel 0

        // 8192 = 0x2000, LSB = 0x00, MSB = 0x40
        XCTAssertEqual(bytes[1], 0x00) // LSB
        XCTAssertEqual(bytes[2], 0x40) // MSB
    }

    func testPitchBendMaxValue() {
        let message = MIDIMessage.pitchBend(channel: 0, value: 16383) // Max value

        let bytes = message.toBytes()

        // 16383 = 0x3FFF, LSB = 0x7F, MSB = 0x7F
        XCTAssertEqual(bytes[1], 0x7F) // LSB
        XCTAssertEqual(bytes[2], 0x7F) // MSB
    }

    func testPitchBendMinValue() {
        let message = MIDIMessage.pitchBend(channel: 0, value: 0) // Min value

        let bytes = message.toBytes()

        XCTAssertEqual(bytes[1], 0x00) // LSB
        XCTAssertEqual(bytes[2], 0x00) // MSB
    }
}
