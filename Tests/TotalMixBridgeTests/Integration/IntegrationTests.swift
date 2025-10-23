//
//  IntegrationTests.swift
//  TotalMixBridgeTests
//
//  Created by TotalMixBridge on 2025-10-23.
//

import XCTest
import Combine
@testable import TotalMixBridge

/// Integration tests for the complete MIDI -> OSC -> MIDI flow
final class IntegrationTests: XCTestCase {
    var stateManager: StateManager!
    var messageRouter: MessageRouter!
    var cancellables: Set<AnyCancellable>!

    override func setUp() {
        super.setUp()
        stateManager = StateManager()
        messageRouter = MessageRouter(stateManager: stateManager)
        cancellables = Set<AnyCancellable>()

        // Initialize with 24 channels
        stateManager.initialize(channelCount: 24)

        // Load a test profile
        let testProfile = createTestProfile()
        messageRouter.setProfile(testProfile)
    }

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    // MARK: - Volume Control Tests

    func testVolumeControl_MIDItoOSC() {
        // Given: A pitch bend message for fader 1
        let pitchBendValue: UInt16 = 8192 // 50% (center)
        let midiMessage = MIDIMessage.pitchBend(channel: 0, value: pitchBendValue)

        // When: Route the message
        let oscCommands = messageRouter.route(midiMessage)

        // Then: Should generate OSC volume command
        XCTAssertEqual(oscCommands.count, 1)

        let (address, arguments) = oscCommands[0]
        XCTAssertEqual(address, "/1/volume1")
        XCTAssertEqual(arguments.count, 1)

        if let floatValue = arguments[0] as? Float {
            XCTAssertEqual(floatValue, 0.5, accuracy: 0.01)
        } else {
            XCTFail("Expected Float argument")
        }
    }

    func testVolumeControl_OSCtoMIDI() {
        // Given: An OSC volume feedback message
        let oscMessage = OSCMessage(
            address: "/1/volume1",
            values: [Float(0.75)]
        )

        // When: Translate the message
        let midiMessages = messageRouter.translate(oscMessage)

        // Then: Should generate pitch bend feedback
        XCTAssertEqual(midiMessages.count, 1)

        if case .pitchBend(let channel, let value) = midiMessages[0] {
            XCTAssertEqual(channel, 0)
            // 0.75 * 16383 ≈ 12287
            XCTAssertEqual(value, 12287, accuracy: 10)
        } else {
            XCTFail("Expected pitch bend message")
        }
    }

    // MARK: - Mute Control Tests

    func testMuteToggle_MIDItoOSC() {
        // Given: Channel 1 is not muted
        XCTAssertFalse(stateManager.getChannelMute(1))

        // When: Send mute button press
        let midiMessage = MIDIMessage.noteOn(channel: 0, note: 16, velocity: 127)
        let oscCommands = messageRouter.route(midiMessage)

        // Then: Should toggle mute on
        XCTAssertEqual(oscCommands.count, 1)

        let (address, arguments) = oscCommands[0]
        XCTAssertEqual(address, "/1/mute1")

        if let intValue = arguments[0] as? Int {
            XCTAssertEqual(intValue, 1) // Muted
        }

        // State should be updated
        XCTAssertTrue(stateManager.getChannelMute(1))

        // When: Send mute button press again
        let oscCommands2 = messageRouter.route(midiMessage)

        // Then: Should toggle mute off
        if let intValue = oscCommands2[0].arguments[0] as? Int {
            XCTAssertEqual(intValue, 0) // Unmuted
        }

        XCTAssertFalse(stateManager.getChannelMute(1))
    }

    // MARK: - State Management Tests

    func testStateManager_ChannelVolume() {
        // When: Update channel volume
        stateManager.updateChannelVolume(1, value: 0.8)

        // Then: Should retrieve the same value
        XCTAssertEqual(stateManager.getChannelVolume(1), 0.8, accuracy: 0.001)
    }

    func testStateManager_BankOffset() {
        // When: Set bank offset
        stateManager.setBankOffset(8)

        // Then: Should retrieve the same offset
        XCTAssertEqual(stateManager.getCurrentBankOffset(), 8)

        // When: Adjust by delta
        stateManager.adjustBankOffset(by: 1)

        // Then: Should move to next bank
        XCTAssertEqual(stateManager.getCurrentBankOffset(), 16)

        // When: Adjust backward
        stateManager.adjustBankOffset(by: -1)

        // Then: Should move to previous bank
        XCTAssertEqual(stateManager.getCurrentBankOffset(), 8)
    }

    func testStateManager_MixerStatePublisher() {
        let expectation = expectation(description: "Mixer state updated")

        var receivedState: MixerState?

        stateManager.mixerState
            .dropFirst() // Skip initial state
            .sink { state in
                receivedState = state
                expectation.fulfill()
            }
            .store(in: &cancellables)

        // When: Update a channel
        stateManager.updateChannelVolume(1, value: 0.9)

        // Then: Should receive updated state
        wait(for: [expectation], timeout: 1.0)

        XCTAssertNotNil(receivedState)
        XCTAssertEqual(receivedState?.channels[0].volume, 0.9, accuracy: 0.001)
    }

    // MARK: - Helper Methods

    private func createTestProfile() -> ControlProfile {
        return ControlProfile(
            name: "Test Profile",
            manufacturer: "Test",
            devicePattern: "Test",
            version: "1.0",
            channelCount: 8,
            features: ProfileFeatures(
                hasMotorizedFaders: true,
                hasEncoders: true
            ),
            mappings: [
                // Fader 1
                ControlMapping(
                    controlType: .fader,
                    controlIndex: 0,
                    midiChannel: 0,
                    midiMessageType: .pitchBend,
                    oscAddress: "/1/volume{channel}",
                    parameterType: .volume,
                    range: .normalized
                ),
                // Mute button 1
                ControlMapping(
                    controlType: .button,
                    controlIndex: 0,
                    midiChannel: 0,
                    midiMessageType: .noteOn,
                    midiNote: 16,
                    oscAddress: "/1/mute{channel}",
                    parameterType: .mute
                ),
                // Solo button 1
                ControlMapping(
                    controlType: .button,
                    controlIndex: 0,
                    midiChannel: 0,
                    midiMessageType: .noteOn,
                    midiNote: 8,
                    oscAddress: "/1/solo{channel}",
                    parameterType: .solo
                )
            ]
        )
    }
}
