//
//  MIDIManager.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import CoreMIDI
import Combine

/// Protocol defining MIDI device management and communication
protocol MIDIManagerProtocol: AnyObject {
    /// Available MIDI devices
    var availableDevices: AnyPublisher<[MIDIDevice], Never> { get }

    /// Current connection state
    var connectionState: AnyPublisher<ConnectionState, Never> { get }

    /// MIDI messages received from device
    var receivedMessages: AnyPublisher<MIDIMessage, Never> { get }

    /// Scan for available MIDI devices
    func scanDevices()

    /// Connect to a specific device
    func connect(to device: MIDIDevice) throws

    /// Disconnect from current device
    func disconnect()

    /// Send MIDI message (for feedback)
    func send(_ message: MIDIMessage) throws
}

/// Manages CoreMIDI communication
final class MIDIManager: NSObject, MIDIManagerProtocol {
    // MARK: - Properties

    private let midiQueue = DispatchQueue(
        label: "com.totalmixbridge.midi",
        qos: .userInteractive
    )

    private var midiClient: MIDIClientRef = 0
    private var inputPort: MIDIPortRef = 0
    private var outputPort: MIDIPortRef = 0
    private var connectedSource: MIDIEndpointRef?
    private var connectedDestination: MIDIEndpointRef?

    private let devicesSubject = CurrentValueSubject<[MIDIDevice], Never>([])
    private let stateSubject = CurrentValueSubject<ConnectionState, Never>(.disconnected)
    private let messagesSubject = PassthroughSubject<MIDIMessage, Never>()

    private var cancellables = Set<AnyCancellable>()

    // MARK: - Published Properties

    var availableDevices: AnyPublisher<[MIDIDevice], Never> {
        devicesSubject.eraseToAnyPublisher()
    }

    var connectionState: AnyPublisher<ConnectionState, Never> {
        stateSubject.eraseToAnyPublisher()
    }

    var receivedMessages: AnyPublisher<MIDIMessage, Never> {
        messagesSubject.eraseToAnyPublisher()
    }

    // MARK: - Initialization

    override init() {
        super.init()
        setupMIDIClient()
        registerNotifications()
        scanDevices()
    }

    deinit {
        cleanup()
    }

    // MARK: - Public Methods

    func scanDevices() {
        midiQueue.async { [weak self] in
            self?.performDeviceScan()
        }
    }

    func connect(to device: MIDIDevice) throws {
        try midiQueue.sync {
            // Find source endpoint for input
            guard let source = findSourceEndpoint(for: device) else {
                throw ConnectionError.midiDeviceNotFound
            }

            // Find destination endpoint for output (feedback)
            let destination = findDestinationEndpoint(for: device)

            // Connect source for input
            let status = MIDIPortConnectSource(
                inputPort,
                source,
                nil
            )

            guard status == noErr else {
                throw ConnectionError.midiConnectionFailed("CoreMIDI error: \(status)")
            }

            connectedSource = source
            connectedDestination = destination
            stateSubject.send(.connected(device))

            print("✅ Connected to MIDI device: \(device.name)")
        }
    }

    func disconnect() {
        midiQueue.async { [weak self] in
            self?.performDisconnect()
        }
    }

    func send(_ message: MIDIMessage) throws {
        guard let destination = connectedDestination else {
            throw ConnectionError.midiDeviceNotFound
        }

        var packetList = message.toPacketList()

        let status = MIDISend(outputPort, destination, &packetList)

        guard status == noErr else {
            throw ConnectionError.midiConnectionFailed("Send failed: \(status)")
        }
    }

    // MARK: - Private Methods

    private func setupMIDIClient() {
        let status = MIDIClientCreateWithBlock(
            "TotalMixBridge" as CFString,
            &midiClient
        ) { [weak self] notification in
            self?.handleMIDINotification(notification)
        }

        guard status == noErr else {
            print("❌ Failed to create MIDI client: \(status)")
            return
        }

        createPorts()
        print("✅ MIDI client initialized")
    }

    private func createPorts() {
        // Input port for receiving MIDI
        let inputStatus = MIDIInputPortCreateWithBlock(
            midiClient,
            "Input" as CFString,
            &inputPort
        ) { [weak self] packetList, _ in
            self?.handleMIDIPackets(packetList)
        }

        if inputStatus != noErr {
            print("❌ Failed to create MIDI input port: \(inputStatus)")
        }

        // Output port for sending feedback
        let outputStatus = MIDIOutputPortCreate(
            midiClient,
            "Output" as CFString,
            &outputPort
        )

        if outputStatus != noErr {
            print("❌ Failed to create MIDI output port: \(outputStatus)")
        }
    }

    private func handleMIDIPackets(_ packetList: UnsafePointer<MIDIPacketList>) {
        var packet = packetList.pointee.packet

        for _ in 0..<packetList.pointee.numPackets {
            let message = MIDIMessage(from: packet)
            messagesSubject.send(message)
            packet = MIDIPacketNext(&packet).pointee
        }
    }

    private func handleMIDINotification(_ notification: UnsafePointer<MIDINotification>) {
        let notif = notification.pointee

        switch notif.messageID {
        case .msgSetupChanged, .msgObjectAdded, .msgObjectRemoved:
            // Rescan devices on configuration change
            scanDevices()

        default:
            break
        }
    }

    private func performDeviceScan() {
        var devices: [MIDIDevice] = []
        let sourceCount = MIDIGetNumberOfSources()

        for i in 0..<sourceCount {
            let endpoint = MIDIGetSource(i)
            if let device = createDevice(from: endpoint) {
                devices.append(device)
            }
        }

        devicesSubject.send(devices)
        print("🔍 Found \(devices.count) MIDI devices")
    }

    private func createDevice(from endpoint: MIDIEndpointRef) -> MIDIDevice? {
        var nameRef: Unmanaged<CFString>?
        var manufacturerRef: Unmanaged<CFString>?
        var modelRef: Unmanaged<CFString>?

        MIDIObjectGetStringProperty(endpoint, kMIDIPropertyName, &nameRef)
        MIDIObjectGetStringProperty(endpoint, kMIDIPropertyManufacturer, &manufacturerRef)
        MIDIObjectGetStringProperty(endpoint, kMIDIPropertyModel, &modelRef)

        guard let name = nameRef?.takeRetainedValue() as String? else {
            return nil
        }

        let manufacturer = manufacturerRef?.takeRetainedValue() as String?
        let model = modelRef?.takeRetainedValue() as String?

        return MIDIDevice(
            id: endpoint,
            name: name,
            manufacturer: manufacturer ?? "Unknown",
            model: model
        )
    }

    private func findSourceEndpoint(for device: MIDIDevice) -> MIDIEndpointRef? {
        let sourceCount = MIDIGetNumberOfSources()

        for i in 0..<sourceCount {
            let endpoint = MIDIGetSource(i)
            if endpoint == device.id {
                return endpoint
            }
        }

        return nil
    }

    private func findDestinationEndpoint(for device: MIDIDevice) -> MIDIEndpointRef? {
        let destCount = MIDIGetNumberOfDestinations()
        var nameRef: Unmanaged<CFString>?
        MIDIObjectGetStringProperty(device.id, kMIDIPropertyName, &nameRef)
        let sourceName = nameRef?.takeRetainedValue() as String?

        for i in 0..<destCount {
            let endpoint = MIDIGetDestination(i)
            var destNameRef: Unmanaged<CFString>?
            MIDIObjectGetStringProperty(endpoint, kMIDIPropertyName, &destNameRef)
            let destName = destNameRef?.takeRetainedValue() as String?

            if destName == sourceName {
                return endpoint
            }
        }

        return nil
    }

    private func performDisconnect() {
        if let source = connectedSource {
            MIDIPortDisconnectSource(inputPort, source)
        }

        connectedSource = nil
        connectedDestination = nil
        stateSubject.send(.disconnected)

        print("🔌 Disconnected from MIDI device")
    }

    private func registerNotifications() {
        // Handle app termination
        NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)
            .sink { [weak self] _ in
                self?.cleanup()
            }
            .store(in: &cancellables)
    }

    private func cleanup() {
        performDisconnect()

        if inputPort != 0 {
            MIDIPortDispose(inputPort)
        }
        if outputPort != 0 {
            MIDIPortDispose(outputPort)
        }
        if midiClient != 0 {
            MIDIClientDispose(midiClient)
        }
    }
}
