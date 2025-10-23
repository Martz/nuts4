# TotalMix MIDI Bridge - Architecture Design

## Document Overview

This document provides detailed architectural design for the TotalMix MIDI Bridge application, including class structures, protocols, data flow, and implementation patterns.

---

## Design Principles

### Core Principles

1. **Separation of Concerns:** Clear boundaries between MIDI, OSC, routing, and UI layers
2. **Protocol-Oriented Design:** Use Swift protocols for extensibility and testability
3. **Reactive Architecture:** Combine framework for data flow and state management
4. **Low Latency:** Dedicated queues, minimal allocations, efficient data structures
5. **Type Safety:** Leverage Swift's type system to prevent runtime errors
6. **Testability:** Dependency injection and protocol-based abstractions

### Performance Guidelines

- Use value types (structs) where possible to avoid heap allocations
- Dedicated high-priority queues for MIDI and OSC processing
- Minimize copying and use immutable data structures
- Batch updates to reduce UI refresh overhead
- Implement connection pooling and reuse

---

## System Architecture Layers

```
┌─────────────────────────────────────────────────────────────────┐
│                        Presentation Layer                        │
│                         (SwiftUI Views)                          │
└────────────────────────┬────────────────────────────────────────┘
                         │ @Published properties
                         │ User actions
┌────────────────────────▼────────────────────────────────────────┐
│                     Application Layer                            │
│                    (ViewModels / AppState)                       │
└────────────────────────┬────────────────────────────────────────┘
                         │ Business logic
                         │ State management
┌────────────────────────▼────────────────────────────────────────┐
│                       Service Layer                              │
│          (MIDI Manager, OSC Client, Message Router)              │
└────────────────────────┬────────────────────────────────────────┘
                         │ Protocol abstractions
                         │ Platform APIs
┌────────────────────────▼────────────────────────────────────────┐
│                    Infrastructure Layer                          │
│              (CoreMIDI, Network, File System)                    │
└─────────────────────────────────────────────────────────────────┘
```

---

## Core Components Design

### 1. MIDI Layer

#### MIDIManager Protocol

```swift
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
```

#### MIDIManager Implementation

```swift
final class MIDIManager: NSObject, MIDIManagerProtocol {
    // MARK: - Properties

    private let midiQueue = DispatchQueue(
        label: "com.totalmixbridge.midi",
        qos: .userInteractive
    )

    private var midiClient: MIDIClientRef = 0
    private var inputPort: MIDIPortRef = 0
    private var outputPort: MIDIPortRef = 0
    private var connectedEndpoint: MIDIEndpointRef?

    private let devicesSubject = CurrentValueSubject<[MIDIDevice], Never>([])
    private let stateSubject = CurrentValueSubject<ConnectionState, Never>(.disconnected)
    private let messagesSubject = PassthroughSubject<MIDIMessage, Never>()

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
            guard let endpoint = findEndpoint(for: device) else {
                throw MIDIError.deviceNotFound
            }

            let status = MIDIPortConnectSource(
                inputPort,
                endpoint,
                nil
            )

            guard status == noErr else {
                throw MIDIError.connectionFailed(status)
            }

            connectedEndpoint = endpoint
            stateSubject.send(.connected(device))
        }
    }

    func disconnect() {
        midiQueue.async { [weak self] in
            self?.performDisconnect()
        }
    }

    func send(_ message: MIDIMessage) throws {
        guard let endpoint = connectedEndpoint else {
            throw MIDIError.notConnected
        }

        var packetList = message.toPacketList()
        let status = MIDISend(outputPort, endpoint, &packetList)

        guard status == noErr else {
            throw MIDIError.sendFailed(status)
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
            fatalError("Failed to create MIDI client: \(status)")
        }

        createPorts()
    }

    private func createPorts() {
        // Input port for receiving MIDI
        MIDIInputPortCreateWithBlock(
            midiClient,
            "Input" as CFString,
            &inputPort
        ) { [weak self] packetList, _ in
            self?.handleMIDIPackets(packetList)
        }

        // Output port for sending feedback
        MIDIOutputPortCreate(
            midiClient,
            "Output" as CFString,
            &outputPort
        )
    }

    private func handleMIDIPackets(_ packetList: UnsafePointer<MIDIPacketList>) {
        var packet = packetList.pointee.packet

        for _ in 0..<packetList.pointee.numPackets {
            let message = MIDIMessage(from: packet)
            messagesSubject.send(message)
            packet = MIDIPacketNext(&packet).pointee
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
    }

    private func createDevice(from endpoint: MIDIEndpointRef) -> MIDIDevice? {
        var nameRef: Unmanaged<CFString>?
        var manufacturerRef: Unmanaged<CFString>?

        MIDIObjectGetStringProperty(endpoint, kMIDIPropertyName, &nameRef)
        MIDIObjectGetStringProperty(endpoint, kMIDIPropertyManufacturer, &manufacturerRef)

        guard let name = nameRef?.takeRetainedValue() as String? else {
            return nil
        }

        let manufacturer = manufacturerRef?.takeRetainedValue() as String?

        return MIDIDevice(
            id: endpoint,
            name: name,
            manufacturer: manufacturer ?? "Unknown"
        )
    }

    private func cleanup() {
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
```

#### MIDI Data Models

```swift
/// MIDI device representation
struct MIDIDevice: Identifiable, Hashable, Codable {
    let id: MIDIEndpointRef
    let name: String
    let manufacturer: String
}

/// MIDI message types
enum MIDIMessage: Equatable {
    case noteOn(channel: UInt8, note: UInt8, velocity: UInt8)
    case noteOff(channel: UInt8, note: UInt8, velocity: UInt8)
    case controlChange(channel: UInt8, controller: UInt8, value: UInt8)
    case pitchBend(channel: UInt8, value: UInt16) // 14-bit value
    case programChange(channel: UInt8, program: UInt8)
    case aftertouch(channel: UInt8, pressure: UInt8)
    case sysex(data: Data)

    /// Create from MIDI packet
    init(from packet: MIDIPacket) {
        // Implementation details for parsing MIDI bytes
    }

    /// Convert to MIDI packet list
    func toPacketList() -> MIDIPacketList {
        // Implementation details for creating packet
    }
}

/// Connection state
enum ConnectionState: Equatable {
    case disconnected
    case connecting
    case connected(MIDIDevice)
    case error(MIDIError)
}

/// MIDI errors
enum MIDIError: Error {
    case deviceNotFound
    case connectionFailed(OSStatus)
    case sendFailed(OSStatus)
    case notConnected
    case invalidMessage
}
```

---

### 2. OSC Layer

#### OSCClient Protocol

```swift
/// Protocol defining OSC communication with TotalMix
protocol OSCClientProtocol: AnyObject {
    /// Connection state
    var connectionState: AnyPublisher<OSCConnectionState, Never> { get }

    /// OSC messages received from TotalMix
    var receivedMessages: AnyPublisher<OSCMessage, Never> { get }

    /// Connect to TotalMix
    func connect(host: String, sendPort: Int, receivePort: Int) throws

    /// Disconnect
    func disconnect()

    /// Send OSC message to TotalMix
    func send(_ message: OSCMessage) throws

    /// Send OSC bundle (atomic updates)
    func send(_ bundle: OSCBundle) throws
}
```

#### OSCClient Implementation

```swift
final class OSCClient: OSCClientProtocol {
    // MARK: - Properties

    private let oscQueue = DispatchQueue(
        label: "com.totalmixbridge.osc",
        qos: .userInteractive
    )

    private var sendConnection: NWConnection?
    private var receiveListener: NWListener?

    private let stateSubject = CurrentValueSubject<OSCConnectionState, Never>(.disconnected)
    private let messagesSubject = PassthroughSubject<OSCMessage, Never>()

    // MARK: - Configuration

    private var config: OSCConfiguration?

    // MARK: - Published Properties

    var connectionState: AnyPublisher<OSCConnectionState, Never> {
        stateSubject.eraseToAnyPublisher()
    }

    var receivedMessages: AnyPublisher<OSCMessage, Never> {
        messagesSubject.eraseToAnyPublisher()
    }

    // MARK: - Public Methods

    func connect(host: String, sendPort: Int, receivePort: Int) throws {
        let config = OSCConfiguration(
            host: host,
            sendPort: sendPort,
            receivePort: receivePort
        )
        self.config = config

        try setupSendConnection(host: host, port: sendPort)
        try setupReceiveListener(port: receivePort)

        stateSubject.send(.connected(config))
    }

    func disconnect() {
        sendConnection?.cancel()
        receiveListener?.cancel()
        stateSubject.send(.disconnected)
    }

    func send(_ message: OSCMessage) throws {
        guard let connection = sendConnection else {
            throw OSCError.notConnected
        }

        let data = try OSCEncoder.encode(message)

        connection.send(
            content: data,
            completion: .contentProcessed { [weak self] error in
                if let error = error {
                    self?.handleSendError(error)
                }
            }
        )
    }

    func send(_ bundle: OSCBundle) throws {
        guard let connection = sendConnection else {
            throw OSCError.notConnected
        }

        let data = try OSCEncoder.encode(bundle)

        connection.send(
            content: data,
            completion: .contentProcessed { [weak self] error in
                if let error = error {
                    self?.handleSendError(error)
                }
            }
        )
    }

    // MARK: - Private Methods

    private func setupSendConnection(host: String, port: Int) throws {
        let endpoint = NWEndpoint.hostPort(
            host: NWEndpoint.Host(host),
            port: NWEndpoint.Port(integerLiteral: UInt16(port))
        )

        let connection = NWConnection(
            to: endpoint,
            using: .udp
        )

        connection.stateUpdateHandler = { [weak self] state in
            self?.handleConnectionStateChange(state)
        }

        connection.start(queue: oscQueue)
        sendConnection = connection
    }

    private func setupReceiveListener(port: Int) throws {
        let params = NWParameters.udp
        params.allowLocalEndpointReuse = true

        let listener = try NWListener(
            using: params,
            on: NWEndpoint.Port(integerLiteral: UInt16(port))
        )

        listener.newConnectionHandler = { [weak self] connection in
            self?.handleIncomingConnection(connection)
        }

        listener.start(queue: oscQueue)
        receiveListener = listener
    }

    private func handleIncomingConnection(_ connection: NWConnection) {
        connection.start(queue: oscQueue)
        receiveData(from: connection)
    }

    private func receiveData(from connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, error in
            if let data = data, !data.isEmpty {
                self?.processReceivedData(data)
            }

            if let error = error {
                print("Receive error: \(error)")
                return
            }

            // Continue receiving
            self?.receiveData(from: connection)
        }
    }

    private func processReceivedData(_ data: Data) {
        do {
            let message = try OSCDecoder.decode(data)
            messagesSubject.send(message)
        } catch {
            print("Failed to decode OSC message: \(error)")
        }
    }
}
```

#### OSC Data Models

```swift
/// OSC message
struct OSCMessage: Equatable {
    let address: String
    let arguments: [OSCArgument]

    init(address: String, arguments: [OSCArgument] = []) {
        self.address = address
        self.arguments = arguments
    }
}

/// OSC argument types
enum OSCArgument: Equatable {
    case int(Int32)
    case float(Float32)
    case string(String)
    case blob(Data)
    case bool(Bool)
    case null
}

/// OSC bundle for atomic updates
struct OSCBundle {
    let timeTag: OSCTimeTag
    let elements: [OSCBundleElement]
}

enum OSCBundleElement {
    case message(OSCMessage)
    case bundle(OSCBundle)
}

/// OSC time tag
struct OSCTimeTag {
    let value: UInt64

    static var immediate: OSCTimeTag {
        OSCTimeTag(value: 1)
    }
}

/// OSC configuration
struct OSCConfiguration: Equatable {
    let host: String
    let sendPort: Int
    let receivePort: Int
}

/// OSC connection state
enum OSCConnectionState: Equatable {
    case disconnected
    case connecting
    case connected(OSCConfiguration)
    case error(OSCError)
}

/// OSC errors
enum OSCError: Error {
    case notConnected
    case encodingFailed
    case decodingFailed
    case networkError(Error)

    static func == (lhs: OSCError, rhs: OSCError) -> Bool {
        switch (lhs, rhs) {
        case (.notConnected, .notConnected),
             (.encodingFailed, .encodingFailed),
             (.decodingFailed, .decodingFailed):
            return true
        default:
            return false
        }
    }
}
```

---

### 3. Message Router & Translator

#### MessageRouter Protocol

```swift
/// Routes and translates messages between MIDI and OSC
protocol MessageRouterProtocol: AnyObject {
    /// Set active profile
    func setProfile(_ profile: ControlProfile)

    /// Route MIDI message to OSC
    func route(_ message: MIDIMessage) -> [OSCMessage]

    /// Translate OSC feedback to MIDI
    func translate(_ message: OSCMessage) -> [MIDIMessage]
}
```

#### MessageRouter Implementation

```swift
final class MessageRouter: MessageRouterProtocol {
    // MARK: - Properties

    private var currentProfile: ControlProfile?
    private let stateManager: StateManagerProtocol
    private let parameterMapper: ParameterMapperProtocol

    private let routingQueue = DispatchQueue(
        label: "com.totalmixbridge.routing",
        qos: .userInteractive
    )

    // MARK: - Initialization

    init(
        stateManager: StateManagerProtocol,
        parameterMapper: ParameterMapperProtocol
    ) {
        self.stateManager = stateManager
        self.parameterMapper = parameterMapper
    }

    // MARK: - Public Methods

    func setProfile(_ profile: ControlProfile) {
        routingQueue.sync {
            currentProfile = profile
        }
    }

    func route(_ message: MIDIMessage) -> [OSCMessage] {
        routingQueue.sync {
            guard let profile = currentProfile else {
                return []
            }

            return routeMIDIToOSC(message, using: profile)
        }
    }

    func translate(_ message: OSCMessage) -> [MIDIMessage] {
        routingQueue.sync {
            guard let profile = currentProfile else {
                return []
            }

            return translateOSCToMIDI(message, using: profile)
        }
    }

    // MARK: - Private Methods

    private func routeMIDIToOSC(
        _ message: MIDIMessage,
        using profile: ControlProfile
    ) -> [OSCMessage] {
        // Find matching mapping
        guard let mapping = findMapping(for: message, in: profile) else {
            return []
        }

        // Translate based on parameter type
        switch mapping.parameterType {
        case .volume:
            return handleVolumeChange(message, mapping: mapping)

        case .pan:
            return handlePanChange(message, mapping: mapping)

        case .mute:
            return handleMuteToggle(message, mapping: mapping)

        case .solo:
            return handleSoloToggle(message, mapping: mapping)

        case .select:
            return handleChannelSelect(message, mapping: mapping)
        }
    }

    private func handleVolumeChange(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [OSCMessage] {
        guard case .pitchBend(_, let value) = message else {
            return []
        }

        // Convert 14-bit MIDI (0-16383) to normalized float (0.0-1.0)
        let normalized = parameterMapper.mapPitchBendToFloat(value)

        // Calculate channel index based on bank offset
        let channelIndex = calculateChannelIndex(mapping: mapping)

        // Build OSC address
        let address = String(format: "/1/volume%d", channelIndex)

        // Update state
        stateManager.updateChannelVolume(channelIndex, value: normalized)

        return [OSCMessage(address: address, arguments: [.float(normalized)])]
    }

    private func handleMuteToggle(
        _ message: MIDIMessage,
        mapping: ControlMapping
    ) -> [OSCMessage] {
        guard case .noteOn(_, _, _) = message else {
            return []
        }

        let channelIndex = calculateChannelIndex(mapping: mapping)

        // Toggle mute state
        let currentState = stateManager.getChannelMute(channelIndex)
        let newState = !currentState

        stateManager.updateChannelMute(channelIndex, isMuted: newState)

        let address = String(format: "/1/mute%d", channelIndex)
        return [OSCMessage(address: address, arguments: [.int(newState ? 1 : 0)])]
    }

    private func translateOSCToMIDI(
        _ message: OSCMessage,
        using profile: ControlProfile
    ) -> [MIDIMessage] {
        // Parse OSC address to determine parameter type and channel
        guard let (paramType, channel) = parseOSCAddress(message.address) else {
            return []
        }

        // Find reverse mapping
        guard let mapping = findReverseMapping(
            parameterType: paramType,
            channel: channel,
            in: profile
        ) else {
            return []
        }

        // Translate based on parameter type
        switch paramType {
        case .volume:
            return translateVolumeFeedback(message, mapping: mapping)

        case .mute:
            return translateMuteFeedback(message, mapping: mapping)

        case .solo:
            return translateSoloFeedback(message, mapping: mapping)

        default:
            return []
        }
    }

    private func translateVolumeFeedback(
        _ message: OSCMessage,
        mapping: ControlMapping
    ) -> [MIDIMessage] {
        guard case .float(let value) = message.arguments.first else {
            return []
        }

        // Convert normalized float to 14-bit pitch bend
        let pitchBendValue = parameterMapper.mapFloatToPitchBend(value)

        // Get MIDI channel from mapping
        let midiChannel = mapping.midiChannel

        return [.pitchBend(channel: midiChannel, value: pitchBendValue)]
    }

    private func translateMuteFeedback(
        _ message: OSCMessage,
        mapping: ControlMapping
    ) -> [MIDIMessage] {
        guard case .int(let value) = message.arguments.first else {
            return []
        }

        let isOn = value != 0
        let velocity: UInt8 = isOn ? 127 : 0

        // Send Note On with velocity for LED feedback
        guard let note = mapping.midiNote else {
            return []
        }

        return [.noteOn(
            channel: mapping.midiChannel,
            note: note,
            velocity: velocity
        )]
    }
}
```

---

### 4. State Manager

```swift
/// Manages synchronized state between TotalMix and control surface
protocol StateManagerProtocol: AnyObject {
    /// Current mixer state
    var mixerState: AnyPublisher<MixerState, Never> { get }

    /// Get channel volume
    func getChannelVolume(_ index: Int) -> Float

    /// Update channel volume
    func updateChannelVolume(_ index: Int, value: Float)

    /// Get channel mute state
    func getChannelMute(_ index: Int) -> Bool

    /// Update channel mute state
    func updateChannelMute(_ index: Int, isMuted: Bool)

    /// Get current channel bank offset
    func getCurrentBankOffset() -> Int

    /// Set channel bank offset
    func setBankOffset(_ offset: Int)
}

final class StateManager: StateManagerProtocol {
    private let stateSubject = CurrentValueSubject<MixerState, Never>(MixerState())
    private let stateQueue = DispatchQueue(
        label: "com.totalmixbridge.state",
        qos: .userInitiated
    )

    var mixerState: AnyPublisher<MixerState, Never> {
        stateSubject.eraseToAnyPublisher()
    }

    func getChannelVolume(_ index: Int) -> Float {
        stateQueue.sync {
            stateSubject.value.channels[safe: index]?.volume ?? 0.0
        }
    }

    func updateChannelVolume(_ index: Int, value: Float) {
        stateQueue.async { [weak self] in
            guard let self = self else { return }
            var state = self.stateSubject.value
            state.channels[safe: index]?.volume = value
            self.stateSubject.send(state)
        }
    }

    // Additional implementations...
}

/// Mixer state model
struct MixerState {
    var channels: [Channel] = []
    var currentBankOffset: Int = 0
    var selectedSubmix: Int = 0
}

/// Channel model
struct Channel: Identifiable {
    let id: Int
    var name: String
    var volume: Float = 0.75
    var pan: Float = 0.0
    var isMuted: Bool = false
    var isSolo: Bool = false
}
```

---

## Data Flow Diagrams

### MIDI → OSC Flow

```
User moves fader on Faderport 8
         │
         ▼
CoreMIDI receives Pitch Bend message
         │
         ▼
MIDIManager publishes MIDIMessage
         │
         ▼
MessageRouter receives message
         │
         ▼
MessageRouter finds mapping in Profile
         │
         ▼
ParameterMapper converts MIDI value to OSC float
         │
         ▼
StateManager updates cached state
         │
         ▼
OSCClient sends OSCMessage to TotalMix
         │
         ▼
TotalMix updates fader position
```

### OSC → MIDI Feedback Flow

```
TotalMix fader moved (manually or by DAW)
         │
         ▼
TotalMix sends OSC feedback message
         │
         ▼
OSCClient receives UDP packet
         │
         ▼
OSCClient decodes and publishes OSCMessage
         │
         ▼
MessageRouter translates to MIDIMessage
         │
         ▼
StateManager updates cached state
         │
         ▼
MIDIManager sends MIDI feedback
         │
         ▼
Faderport 8 motor moves fader
```

---

## Profile System Design

### Profile Structure

```swift
struct ControlProfile: Identifiable, Codable {
    let id: UUID
    let name: String
    let manufacturer: String
    let devicePattern: String
    let version: String
    let channelCount: Int
    let features: ProfileFeatures
    let mappings: [ControlMapping]
}

struct ProfileFeatures: Codable {
    let hasMotorizedFaders: Bool
    let hasEncoders: Bool
    let hasScribbleStrips: Bool
    let hasTransport: Bool
    let supportsColors: Bool
}

struct ControlMapping: Identifiable, Codable {
    let id: UUID
    let controlType: ControlType
    let controlIndex: Int
    let midiChannel: UInt8
    let midiMessageType: MIDIMessageType
    let midiNote: UInt8?
    let midiCC: UInt8?
    let oscAddress: String
    let parameterType: ParameterType
    let range: ClosedRange<Float>?
}

enum ControlType: String, Codable {
    case fader
    case rotary
    case button
    case transport
}

enum MIDIMessageType: String, Codable {
    case noteOn
    case noteOff
    case controlChange
    case pitchBend
}

enum ParameterType: String, Codable {
    case volume
    case pan
    case mute
    case solo
    case select
}
```

### Profile Manager

```swift
protocol ProfileManagerProtocol {
    var availableProfiles: AnyPublisher<[ControlProfile], Never> { get }
    var currentProfile: AnyPublisher<ControlProfile?, Never> { get }

    func loadProfiles()
    func setProfile(_ profile: ControlProfile)
    func saveProfile(_ profile: ControlProfile) throws
    func deleteProfile(_ id: UUID) throws
}

final class ProfileManager: ProfileManagerProtocol {
    private let fileManager: FileManager
    private let profilesDirectory: URL

    private let profilesSubject = CurrentValueSubject<[ControlProfile], Never>([])
    private let currentProfileSubject = CurrentValueSubject<ControlProfile?, Never>(nil)

    var availableProfiles: AnyPublisher<[ControlProfile], Never> {
        profilesSubject.eraseToAnyPublisher()
    }

    var currentProfile: AnyPublisher<ControlProfile?, Never> {
        currentProfileSubject.eraseToAnyPublisher()
    }

    init(profilesDirectory: URL) {
        self.fileManager = .default
        self.profilesDirectory = profilesDirectory
    }

    func loadProfiles() {
        // Load built-in profiles from bundle
        let builtInProfiles = loadBuiltInProfiles()

        // Load user profiles from Application Support
        let userProfiles = loadUserProfiles()

        let allProfiles = builtInProfiles + userProfiles
        profilesSubject.send(allProfiles)
    }

    // Implementation details...
}
```

---

## Testing Strategy

### Unit Tests

```swift
final class MessageRouterTests: XCTestCase {
    var sut: MessageRouter!
    var mockStateManager: MockStateManager!
    var mockParameterMapper: MockParameterMapper!

    override func setUp() {
        super.setUp()
        mockStateManager = MockStateManager()
        mockParameterMapper = MockParameterMapper()
        sut = MessageRouter(
            stateManager: mockStateManager,
            parameterMapper: mockParameterMapper
        )
    }

    func testRouteFaderMovement() {
        // Given
        let profile = createTestProfile()
        sut.setProfile(profile)

        let midiMessage = MIDIMessage.pitchBend(
            channel: 0,
            value: 8192 // Middle position
        )

        // When
        let oscMessages = sut.route(midiMessage)

        // Then
        XCTAssertEqual(oscMessages.count, 1)
        XCTAssertEqual(oscMessages[0].address, "/1/volume1")
        XCTAssertEqual(oscMessages[0].arguments.first, .float(0.5))
    }
}
```

---

## Performance Optimizations

### Memory Management

```swift
// Use structs for value semantics
struct Channel { /* ... */ }
struct MIDIMessage { /* ... */ }

// Use copy-on-write for large collections
struct MixerState {
    private var _channels: ContiguousArray<Channel> = []

    var channels: [Channel] {
        get { Array(_channels) }
        set { _channels = ContiguousArray(newValue) }
    }
}
```

### Latency Optimization

```swift
// Dedicated high-priority queues
let midiQueue = DispatchQueue(
    label: "midi",
    qos: .userInteractive,
    attributes: [],
    target: nil
)

// Batch OSC updates
func batchUpdate(_ updates: [OSCMessage]) {
    let bundle = OSCBundle(
        timeTag: .immediate,
        elements: updates.map { .message($0) }
    )
    try? oscClient.send(bundle)
}
```

---

## Next Steps

1. Implement MIDIManager with CoreMIDI
2. Implement OSCClient with Network framework
3. Build MessageRouter with profile support
4. Create Faderport 8 profile JSON
5. Build SwiftUI interface
6. Integration testing
7. Performance optimization

---

**Document Version:** 1.0
**Last Updated:** 2025-10-23
