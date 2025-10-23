# TotalMix MIDI Bridge - Technical Specification

## Project Overview

**Project Name:** TotalMix MIDI Bridge
**Platform:** macOS (13.0+)
**Language:** Swift 5.9+
**Primary Framework:** SwiftUI for UI, CoreMIDI for MIDI, Network framework for OSC

### Purpose
Build a low-latency bridge application that enables hardware MIDI control surfaces (e.g., Presonus Faderport 8) to control RME TotalMix FX through OSC protocol, with bidirectional feedback for synchronized state representation.

---

## System Architecture

### High-Level Components

```
┌─────────────────────────────────────────────────────────────┐
│                    TotalMix MIDI Bridge                      │
│                                                              │
│  ┌────────────────┐         ┌─────────────────┐            │
│  │   MIDI Input   │────────▶│  Message Router │            │
│  │   (CoreMIDI)   │         │   & Translator  │            │
│  └────────────────┘         └─────────────────┘            │
│         ▲                            │                      │
│         │                            ▼                      │
│  ┌────────────────┐         ┌─────────────────┐            │
│  │  MIDI Output   │◀────────│   State Manager │            │
│  │   (Feedback)   │         │   (Sync Engine) │            │
│  └────────────────┘         └─────────────────┘            │
│                                     │                       │
│                                     ▼                       │
│                            ┌─────────────────┐             │
│                            │  OSC Client     │             │
│                            │  (UDP/TCP)      │             │
│                            └─────────────────┘             │
│                                     │                       │
│  ┌─────────────────────────────────────────────────┐       │
│  │         Profile Management System               │       │
│  │  (Faderport 8, Mackie Control, Generic MIDI)    │       │
│  └─────────────────────────────────────────────────┘       │
└─────────────────────────────────────────────────────────────┘
           │                                  ▲
           ▼                                  │
  ┌──────────────────┐              ┌──────────────────┐
  │ Control Surface  │              │  TotalMix FX     │
  │ (Faderport 8)    │              │  (OSC Server)    │
  └──────────────────┘              └──────────────────┘
```

### Core Modules

#### 1. **MIDI Communication Layer**
- **Framework:** CoreMIDI
- **Responsibilities:**
  - Enumerate and connect to MIDI devices
  - Receive MIDI messages (CC, Note On/Off, SysEx)
  - Send MIDI feedback to control surface
  - Support for Mackie Control Protocol (MCP)
  - Hot-plug detection and device reconnection

#### 2. **OSC Communication Layer**
- **Protocol:** OSC (Open Sound Control) over UDP
- **Responsibilities:**
  - Establish connection to TotalMix FX (default: localhost:7001 for send, 9001 for receive)
  - Send OSC commands for parameter changes
  - Receive OSC feedback for state synchronization
  - Handle OSC bundles for atomic updates
  - Connection monitoring and auto-reconnect

#### 3. **Message Router & Translator**
- **Responsibilities:**
  - Map MIDI messages to OSC commands based on active profile
  - Translate OSC feedback to MIDI feedback messages
  - Handle parameter scaling (MIDI 0-127 to normalized 0.0-1.0)
  - Support for different control modes (fader, pan, mute, solo, etc.)

#### 4. **State Manager**
- **Responsibilities:**
  - Maintain synchronized state between TotalMix and control surface
  - Cache current mixer state (fader positions, mute/solo states)
  - Handle state conflicts and ensure consistency
  - Support for multiple submixes
  - Channel bank switching (e.g., channels 1-8, 9-16, etc.)

#### 5. **Profile System**
- **Responsibilities:**
  - Define control surface mappings (JSON/Codable)
  - Support multiple device profiles (Faderport 8, Mackie MCU, etc.)
  - User-customizable mappings
  - Profile hot-swapping without restart

#### 6. **User Interface (SwiftUI)**
- **Responsibilities:**
  - Device selection and configuration
  - Connection status monitoring
  - Profile selection and management
  - Channel mapping visualization
  - Latency and performance metrics
  - Logging and diagnostics

---

## Technical Requirements

### 1. **macOS Requirements**
- Minimum: macOS 13.0 (Ventura)
- Target: macOS 14.0+ (Sonoma) for latest Swift features
- Architecture: Universal Binary (Apple Silicon + Intel)

### 2. **Performance Requirements**
- **Latency:** < 10ms end-to-end (MIDI → OSC → MIDI feedback)
- **CPU Usage:** < 5% on modern Apple Silicon
- **Memory:** < 50MB footprint
- **Update Rate:** 60Hz for smooth fader movements
- **Thread Safety:** All communication on dedicated threads/queues

### 3. **Protocols & Standards**

#### OSC Protocol (TotalMix FX)
TotalMix FX supports OSC with the following structure:

**Command Format:**
```
/1/mastervolume <float>           # Master fader (0.0 - 1.0)
/1/busOutput <int> <float>        # Submix output level
/1/volume<channel> <float>        # Individual channel volume
/1/mute<channel> <0|1>            # Mute state
/1/solo<channel> <0|1>            # Solo state
/1/pan<channel> <float>           # Pan (-1.0 to 1.0)
```

**Connection:**
- Send Port: 7001 (default, configurable)
- Receive Port: 9001 (default, configurable)
- Transport: UDP
- Enable in TotalMix: Options → Enable OSC

#### MIDI/Mackie Control Protocol
**Supported Messages:**
- **Faders:** Pitch Bend (0x00-0x3FFF, 14-bit)
- **Buttons:** Note On/Off (0x90/0x80)
- **Encoders:** Control Change (relative or absolute)
- **Motorized Fader Feedback:** Pitch Bend messages
- **LED Feedback:** Note On with velocity for brightness

**Faderport 8 Specifics:**
- 8 motorized faders (Ch 1-8)
- 8 encoders with push
- Transport controls
- Select, Mute, Solo buttons per channel
- Native and Mackie Control modes

### 4. **Data Models**

#### Channel Model
```swift
struct Channel: Identifiable, Codable {
    let id: Int
    var name: String
    var volume: Float      // 0.0 - 1.0
    var pan: Float         // -1.0 - 1.0
    var isMuted: Bool
    var isSolo: Bool
    var channelType: ChannelType // input, playback, output
}

enum ChannelType {
    case input
    case playback
    case output
}
```

#### Control Surface Profile
```swift
struct ControlProfile: Codable {
    let id: UUID
    let name: String
    let manufacturer: String
    let devicePattern: String  // MIDI device name matching
    let channelCount: Int
    let mappings: [ControlMapping]
    let features: ProfileFeatures
}

struct ControlMapping: Codable {
    let controlType: ControlType
    let midiChannel: UInt8
    let midiCC: UInt8?
    let oscAddress: String
    let parameterType: ParameterType
}

enum ControlType {
    case fader(index: Int)
    case rotary(index: Int)
    case button(index: Int)
    case transport(TransportButton)
}

enum ParameterType {
    case volume
    case pan
    case mute
    case solo
    case select
}
```

---

## Development Roadmap

### Phase 1: Foundation (Week 1-2)
**Objective:** Set up project structure and core communication layers

- [x] Create Xcode project with modern Swift structure
- [ ] Implement CoreMIDI wrapper/manager
  - Device enumeration
  - MIDI input handling
  - MIDI output for feedback
- [ ] Implement OSC client using Network framework
  - UDP socket management
  - OSC message encoding/decoding
  - Connection management
- [ ] Create basic SwiftUI interface
  - Device selection
  - Connection status
- [ ] Unit tests for MIDI and OSC layers

### Phase 2: Message Translation (Week 3)
**Objective:** Build the routing and translation engine

- [ ] Implement message router architecture
- [ ] MIDI → OSC translation
- [ ] OSC → MIDI feedback translation
- [ ] Parameter scaling and normalization
- [ ] State manager with caching
- [ ] Integration tests

### Phase 3: Faderport 8 Profile (Week 4)
**Objective:** Full support for Presonus Faderport 8

- [ ] Create Faderport 8 control profile
- [ ] Implement fader control (8 channels)
- [ ] Implement mute/solo/select buttons
- [ ] Implement motorized fader feedback
- [ ] LED feedback for button states
- [ ] Channel banking (navigate through channels)
- [ ] Test with real hardware

### Phase 4: Profile System (Week 5)
**Objective:** Extensible profile architecture

- [ ] Profile loading from JSON
- [ ] Profile editor UI
- [ ] Generic Mackie Control Universal profile
- [ ] Profile validation and error handling
- [ ] Profile export/import
- [ ] Documentation for creating custom profiles

### Phase 5: Advanced Features (Week 6)
**Objective:** Polish and additional functionality

- [ ] Submix selection and control
- [ ] TotalMix snapshot integration
- [ ] Performance monitoring and metrics
- [ ] Advanced logging system
- [ ] Preferences and persistence
- [ ] Auto-reconnection logic
- [ ] Error recovery mechanisms

### Phase 6: Testing & Release (Week 7-8)
**Objective:** Production-ready release

- [ ] Comprehensive testing with TotalMix
- [ ] Latency benchmarking and optimization
- [ ] Memory leak detection and profiling
- [ ] User documentation
- [ ] Code signing and notarization
- [ ] DMG installer creation
- [ ] GitHub release with binaries

---

## Technology Stack

### Core Frameworks
- **SwiftUI:** Modern declarative UI
- **Combine:** Reactive data flow
- **CoreMIDI:** MIDI device communication
- **Network:** UDP sockets for OSC
- **os.log:** Unified logging system

### Third-Party Libraries (Recommended)
- **SwiftOSC:** OSC protocol implementation
  - Alternative: Implement custom OSC encoder/decoder
- **MIDIKit:** Enhanced MIDI abstractions (optional)

### Development Tools
- **Xcode 15+:** IDE
- **Swift Package Manager:** Dependency management
- **XCTest:** Unit testing
- **Instruments:** Performance profiling
- **Git:** Version control

### Build Configuration
```swift
// Recommended Package.swift structure
// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "TotalMixBridge",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "TotalMixBridge", targets: ["TotalMixBridge"])
    ],
    dependencies: [
        .package(url: "https://github.com/ExistentialAudio/SwiftOSC.git", from: "1.3.0")
    ],
    targets: [
        .executableTarget(
            name: "TotalMixBridge",
            dependencies: ["SwiftOSC"]
        ),
        .testTarget(
            name: "TotalMixBridgeTests",
            dependencies: ["TotalMixBridge"]
        )
    ]
)
```

---

## Project Structure

```
TotalMixBridge/
├── TotalMixBridge.xcodeproj
├── Sources/
│   ├── App/
│   │   ├── TotalMixBridgeApp.swift
│   │   ├── AppDelegate.swift
│   │   └── AppState.swift
│   ├── Views/
│   │   ├── MainView.swift
│   │   ├── DeviceSelectionView.swift
│   │   ├── ProfileEditorView.swift
│   │   └── StatusView.swift
│   ├── Models/
│   │   ├── Channel.swift
│   │   ├── ControlProfile.swift
│   │   ├── MIDIMessage.swift
│   │   └── OSCMessage.swift
│   ├── Services/
│   │   ├── MIDI/
│   │   │   ├── MIDIManager.swift
│   │   │   ├── MIDIDevice.swift
│   │   │   └── MackieControlProtocol.swift
│   │   ├── OSC/
│   │   │   ├── OSCClient.swift
│   │   │   ├── TotalMixOSCProtocol.swift
│   │   │   └── OSCMessageBuilder.swift
│   │   ├── Routing/
│   │   │   ├── MessageRouter.swift
│   │   │   ├── MessageTranslator.swift
│   │   │   └── ParameterMapper.swift
│   │   └── State/
│   │       ├── StateManager.swift
│   │       └── MixerState.swift
│   ├── Profiles/
│   │   ├── ProfileManager.swift
│   │   ├── FaderPort8Profile.json
│   │   └── MackieControlProfile.json
│   └── Utilities/
│       ├── Logger.swift
│       ├── PerformanceMonitor.swift
│       └── Extensions/
├── Tests/
│   ├── MIDITests/
│   ├── OSCTests/
│   └── IntegrationTests/
├── Resources/
│   ├── Assets.xcassets
│   └── Info.plist
├── Profiles/ (User profiles directory)
├── Documentation/
│   ├── UserGuide.md
│   ├── ProfileCreation.md
│   └── TroubleShooting.md
└── README.md
```

---

## Key Implementation Details

### 1. Low-Latency Architecture

**Threading Model:**
```swift
class BridgeEngine {
    private let midiQueue = DispatchQueue(
        label: "com.totalmixbridge.midi",
        qos: .userInteractive
    )

    private let oscQueue = DispatchQueue(
        label: "com.totalmixbridge.osc",
        qos: .userInteractive
    )

    private let stateQueue = DispatchQueue(
        label: "com.totalmixbridge.state",
        qos: .userInitiated
    )
}
```

**Performance Optimizations:**
- Use dedicated high-priority queues for MIDI/OSC
- Minimize locks and synchronization points
- Batch OSC updates when possible
- Cache frequently accessed state
- Use value types (structs) to avoid heap allocation

### 2. Connection Management

**Auto-Discovery:**
```swift
class ConnectionManager: ObservableObject {
    @Published var midiDevices: [MIDIDevice] = []
    @Published var oscConnectionState: ConnectionState = .disconnected

    func scanForDevices() {
        // Enumerate MIDI devices
        // Attempt OSC connection to TotalMix
    }

    func reconnect() {
        // Intelligent reconnection with exponential backoff
    }
}
```

### 3. Profile Example (Faderport 8)

```json
{
  "id": "com.presonus.faderport8",
  "name": "Presonus Faderport 8",
  "manufacturer": "PreSonus",
  "devicePattern": "Faderport8",
  "channelCount": 8,
  "features": {
    "hasMotorizedFaders": true,
    "hasEncoders": true,
    "hasTransport": true,
    "hasScribbleStrips": false
  },
  "mappings": [
    {
      "controlType": "fader",
      "controlIndex": 0,
      "midiChannel": 0,
      "midiMessageType": "pitchBend",
      "oscAddress": "/1/volume1",
      "parameterType": "volume",
      "range": [0.0, 1.0]
    },
    {
      "controlType": "button",
      "controlIndex": 0,
      "midiChannel": 0,
      "midiNote": 16,
      "oscAddress": "/1/mute1",
      "parameterType": "mute",
      "feedbackType": "led"
    }
  ]
}
```

---

## Testing Strategy

### Unit Tests
- MIDI message parsing and generation
- OSC message encoding/decoding
- Parameter scaling functions
- Profile loading and validation

### Integration Tests
- MIDI → OSC → MIDI round-trip
- State synchronization
- Profile switching
- Error recovery

### Manual Testing Checklist
- [ ] Connect Faderport 8 and verify detection
- [ ] Move fader and verify TotalMix responds
- [ ] Change TotalMix and verify fader moves
- [ ] Test all buttons (mute, solo, select)
- [ ] Test channel banking
- [ ] Test submix switching
- [ ] Disconnect/reconnect devices
- [ ] CPU and memory usage under load
- [ ] Latency measurement

---

## Security & Permissions

**Required Entitlements:**
```xml
<key>com.apple.security.device.audio-input</key>
<true/>
<key>com.apple.security.network.client</key>
<true/>
```

**Info.plist Additions:**
```xml
<key>NSMicrophoneUsageDescription</key>
<string>Access to MIDI devices for control surface integration</string>
```

---

## Distribution

### Code Signing
- Apple Developer ID Application certificate
- Hardened Runtime enabled
- Notarization through Apple

### Installer
- DMG with drag-to-Applications
- First-run setup assistant
- Check for TotalMix FX installation

---

## Future Enhancements (Post-MVP)

1. **Multi-Device Support:** Control multiple TotalMix instances
2. **MIDI Learn:** Click-and-learn mapping system
3. **Presets:** Save/recall mixer configurations
4. **Touch Automation:** Record fader movements
5. **DAW Integration:** Sync with Logic Pro/Ableton
6. **Network OSC:** Control TotalMix on remote machines
7. **Plugin Version:** Audio Unit plugin for DAW control
8. **iOS Companion App:** iPad/iPhone remote control

---

## Success Criteria

**MVP Definition:**
- ✅ Faderport 8 controls 8 channels of TotalMix
- ✅ Bidirectional feedback (faders and LEDs)
- ✅ Mute, Solo, Select functionality
- ✅ Channel banking for > 8 channels
- ✅ Sub-10ms latency
- ✅ Stable connection handling
- ✅ Native macOS app with modern UI

---

## Resources & References

### Documentation
- [CoreMIDI Programming Guide](https://developer.apple.com/library/archive/documentation/MusicAudio/Conceptual/CoreMIDIGuide/)
- [TotalMix FX Manual](https://www.rme-audio.de/download/totmfx_e.pdf) - See OSC section
- [OSC 1.0 Specification](http://opensoundcontrol.org/spec-1_0)
- [Mackie Control Universal Protocol](http://www.jlcooper.com/docs/mcu_protocol_1.pdf)

### Community
- [RME Forum](https://forum.rme-audio.de/)
- [Presonus Forum](https://forums.presonus.com/)
- Swift Forums for macOS development questions

---

## Contact & Support

- GitHub Issues: Bug reports and feature requests
- Discussions: Architecture and implementation questions
- Wiki: User-contributed profiles and tips

---

**Document Version:** 1.0
**Last Updated:** 2025-10-23
**Author:** Technical Specification for TotalMix MIDI Bridge
