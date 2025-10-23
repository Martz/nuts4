//
//  ParameterMapperTests.swift
//  TotalMixBridgeTests
//
//  Created by TotalMixBridge on 2025-10-23.
//

import XCTest
@testable import TotalMixBridge

final class ParameterMapperTests: XCTestCase {
    var mapper: ParameterMapper!

    override func setUp() {
        super.setUp()
        mapper = ParameterMapper()
    }

    // MARK: - Pitch Bend Tests

    func testPitchBendToFloat_MinValue() {
        let result = mapper.mapPitchBendToFloat(0)
        XCTAssertEqual(result, 0.0, accuracy: 0.001)
    }

    func testPitchBendToFloat_MaxValue() {
        let result = mapper.mapPitchBendToFloat(16383)
        XCTAssertEqual(result, 1.0, accuracy: 0.001)
    }

    func testPitchBendToFloat_CenterValue() {
        let result = mapper.mapPitchBendToFloat(8192)
        XCTAssertEqual(result, 0.5, accuracy: 0.001)
    }

    func testFloatToPitchBend_MinValue() {
        let result = mapper.mapFloatToPitchBend(0.0)
        XCTAssertEqual(result, 0)
    }

    func testFloatToPitchBend_MaxValue() {
        let result = mapper.mapFloatToPitchBend(1.0)
        XCTAssertEqual(result, 16383)
    }

    func testFloatToPitchBend_CenterValue() {
        let result = mapper.mapFloatToPitchBend(0.5)
        XCTAssertEqual(result, 8191, accuracy: 1) // Allow for rounding
    }

    // MARK: - Control Change Tests

    func testCCToFloat_MinValue() {
        let result = mapper.mapCCToFloat(0)
        XCTAssertEqual(result, 0.0, accuracy: 0.001)
    }

    func testCCToFloat_MaxValue() {
        let result = mapper.mapCCToFloat(127)
        XCTAssertEqual(result, 1.0, accuracy: 0.001)
    }

    func testCCToFloat_MidValue() {
        let result = mapper.mapCCToFloat(64)
        XCTAssertEqual(result, 0.504, accuracy: 0.01)
    }

    func testFloatToCC_MinValue() {
        let result = mapper.mapFloatToCC(0.0)
        XCTAssertEqual(result, 0)
    }

    func testFloatToCC_MaxValue() {
        let result = mapper.mapFloatToCC(1.0)
        XCTAssertEqual(result, 127)
    }

    // MARK: - Bipolar Tests

    func testCCToBipolar_FullLeft() {
        let result = mapper.mapCCToBipolar(0)
        XCTAssertEqual(result, -1.0, accuracy: 0.01)
    }

    func testCCToBipolar_Center() {
        let result = mapper.mapCCToBipolar(64)
        XCTAssertEqual(result, 0.0, accuracy: 0.01)
    }

    func testCCToBipolar_FullRight() {
        let result = mapper.mapCCToBipolar(127)
        XCTAssertEqual(result, 0.984, accuracy: 0.02)
    }

    func testBipolarToCC_FullLeft() {
        let result = mapper.mapBipolarToCC(-1.0)
        XCTAssertEqual(result, 0)
    }

    func testBipolarToCC_Center() {
        let result = mapper.mapBipolarToCC(0.0)
        XCTAssertEqual(result, 64)
    }

    func testBipolarToCC_FullRight() {
        let result = mapper.mapBipolarToCC(1.0)
        XCTAssertEqual(result, 128) // Will clamp to 127
    }

    // MARK: - Boolean Tests

    func testBoolToVelocity() {
        XCTAssertEqual(mapper.boolToVelocity(true), 127)
        XCTAssertEqual(mapper.boolToVelocity(false), 0)
    }

    func testVelocityToBool() {
        XCTAssertTrue(mapper.velocityToBool(127))
        XCTAssertTrue(mapper.velocityToBool(1))
        XCTAssertFalse(mapper.velocityToBool(0))
    }

    // MARK: - Decibel Conversion Tests

    func testLinearToDecibels() {
        // 1.0 = 0 dB
        XCTAssertEqual(mapper.linearToDecibels(1.0), 0.0, accuracy: 0.01)

        // 0.5 ≈ -6 dB
        XCTAssertEqual(mapper.linearToDecibels(0.5), -6.02, accuracy: 0.1)

        // 0.0 = -inf dB (clamped to -100)
        XCTAssertEqual(mapper.linearToDecibels(0.0), -100.0)
    }

    func testDecibelsToLinear() {
        // 0 dB = 1.0
        XCTAssertEqual(mapper.decibelsToLinear(0.0), 1.0, accuracy: 0.01)

        // -6 dB ≈ 0.5
        XCTAssertEqual(mapper.decibelsToLinear(-6.0), 0.501, accuracy: 0.01)

        // -100 dB ≈ 0.00001
        XCTAssertEqual(mapper.decibelsToLinear(-100.0), 0.00001, accuracy: 0.00001)
    }
}
