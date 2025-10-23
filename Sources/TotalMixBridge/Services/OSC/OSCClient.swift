//
//  OSCClient.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import Network
import Combine
import SwiftOSC

/// Protocol defining OSC communication with TotalMix
protocol OSCClientProtocol: AnyObject {
    /// Connection state
    var connectionState: AnyPublisher<OSCConnectionState, Never> { get }

    /// OSC messages received from TotalMix
    var receivedMessages: AnyPublisher<OSCMessage, Never> { get }

    /// Connect to TotalMix
    func connect(configuration: OSCConfiguration) throws

    /// Disconnect
    func disconnect()

    /// Send OSC message to TotalMix
    func send(address: String, arguments: [Any]) throws

    /// Check if connected
    var isConnected: Bool { get }
}

/// Manages OSC communication with TotalMix FX
final class OSCClient: OSCClientProtocol {
    // MARK: - Properties

    private let oscQueue = DispatchQueue(
        label: "com.totalmixbridge.osc",
        qos: .userInteractive
    )

    private var oscServer: OSCServer?
    private var oscClient: SwiftOSC.OSCClient?

    private let stateSubject = CurrentValueSubject<OSCConnectionState, Never>(.disconnected)
    private let messagesSubject = PassthroughSubject<OSCMessage, Never>()

    private var currentConfiguration: OSCConfiguration?

    // MARK: - Published Properties

    var connectionState: AnyPublisher<OSCConnectionState, Never> {
        stateSubject.eraseToAnyPublisher()
    }

    var receivedMessages: AnyPublisher<OSCMessage, Never> {
        messagesSubject.eraseToAnyPublisher()
    }

    var isConnected: Bool {
        if case .connected = stateSubject.value {
            return true
        }
        return false
    }

    // MARK: - Initialization

    init() {
        print("🎛 OSCClient initialized")
    }

    deinit {
        disconnect()
    }

    // MARK: - Public Methods

    func connect(configuration: OSCConfiguration) throws {
        oscQueue.async { [weak self] in
            self?.performConnect(configuration: configuration)
        }
    }

    func disconnect() {
        oscQueue.async { [weak self] in
            self?.performDisconnect()
        }
    }

    func send(address: String, arguments: [Any] = []) throws {
        guard isConnected, let client = oscClient else {
            throw OSCError.notConnected
        }

        let message = SwiftOSC.OSCMessage(address, arguments)

        do {
            try client.send(message)
        } catch {
            throw OSCError.sendFailed(error.localizedDescription)
        }
    }

    // MARK: - Private Methods

    private func performConnect(configuration: OSCConfiguration) {
        do {
            // Create OSC server for receiving feedback
            let server = OSCServer(address: "", port: UInt16(configuration.receivePort))

            // Set up message handler
            server.setHandler { [weak self] message in
                self?.handleReceivedMessage(message)
            }

            // Start server
            try server.start()
            self.oscServer = server

            // Create OSC client for sending commands
            let client = SwiftOSC.OSCClient(
                address: configuration.host,
                port: UInt16(configuration.sendPort)
            )
            self.oscClient = client

            currentConfiguration = configuration
            stateSubject.send(.connected(configuration))

            print("✅ OSC connected - Send: \(configuration.host):\(configuration.sendPort), Receive: \(configuration.receivePort)")

        } catch {
            stateSubject.send(.error("Connection failed: \(error.localizedDescription)"))
            print("❌ OSC connection failed: \(error)")
        }
    }

    private func performDisconnect() {
        oscServer?.stop()
        oscServer = nil
        oscClient = nil
        currentConfiguration = nil
        stateSubject.send(.disconnected)

        print("🔌 OSC disconnected")
    }

    private func handleReceivedMessage(_ message: SwiftOSC.OSCMessage) {
        // Create our OSCMessage wrapper
        let oscMessage = OSCMessage(
            address: message.address.string,
            values: message.arguments
        )

        messagesSubject.send(oscMessage)
    }
}

// MARK: - OSC Message Wrapper

/// Wrapper for OSC messages from TotalMix
struct OSCMessage {
    let address: String
    let values: [Any]

    var floatValue: Float? {
        values.first as? Float
    }

    var intValue: Int? {
        values.first as? Int
    }

    var stringValue: String? {
        values.first as? String
    }
}
