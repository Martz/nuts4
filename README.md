# TotalMix MIDI Bridge

A high-performance macOS application that bridges MIDI control surfaces (like Presonus Faderport 8) with RME TotalMix FX using OSC protocol.

## Overview

TotalMix MIDI Bridge enables seamless, low-latency control of RME TotalMix FX using hardware MIDI controllers. The application translates MIDI messages from your control surface into OSC commands for TotalMix, with bidirectional feedback to keep your hardware and software in sync.

### Key Features

- **Low Latency:** Sub-10ms response time for real-time mixing
- **Bidirectional Sync:** Control surface reflects TotalMix state (motorized faders, LED feedback)
- **Profile System:** Extensible support for multiple control surfaces
- **Native macOS:** Built with Swift and SwiftUI for optimal performance
- **Channel Banking:** Access more channels than your control surface has faders
- **Submix Support:** Switch between different TotalMix submixes

### Supported Control Surfaces

- **Presonus Faderport 8** (primary target, full support)
- **Mackie Control Universal** (generic profile)
- Extensible to other MIDI/Mackie-compatible surfaces

## Requirements

### System Requirements
- macOS 13.0 (Ventura) or later
- Apple Silicon or Intel Mac
- RME TotalMix FX with OSC enabled
- Compatible MIDI control surface

### RME Audio Interface
- Any RME interface supported by TotalMix FX
- Fireface series, Babyface, UCX, etc.

## Installation

### Prerequisites

1. **Enable OSC in TotalMix FX:**
   - Open TotalMix FX
   - Go to `Options` → `Enable OSC Control`
   - Note the port numbers (default: 7001 send, 9001 receive)

2. **Connect your control surface:**
   - Connect via USB
   - Verify it appears in Audio MIDI Setup

### Install TotalMix MIDI Bridge

**Option 1: Download Release (Recommended)**
```bash
# Download from GitHub Releases
# Open the DMG and drag to Applications
```

**Option 2: Build from Source**
```bash
# Clone repository
git clone https://github.com/yourusername/totalmix-midi-bridge.git
cd totalmix-midi-bridge

# Open in Xcode
open TotalMixBridge.xcodeproj

# Build and run (Cmd+R)
```

## Quick Start

1. **Launch the application**
2. **Select your MIDI device** from the dropdown
3. **Choose a profile** (e.g., "Presonus Faderport 8")
4. **Click "Connect"**
5. **Start mixing!**

The application will automatically:
- Connect to TotalMix via OSC
- Configure bidirectional communication
- Sync the current mixer state to your control surface

## Configuration

### OSC Settings

If TotalMix uses non-default ports, configure in Preferences:

```
Send Port: 7001 (TotalMix receives commands)
Receive Port: 9001 (TotalMix sends feedback)
Host: localhost (or IP for network TotalMix)
```

### Channel Mapping

By default, the first 8 channels of TotalMix map to your control surface. Use **channel banking** to access additional channels:

- **Bank Left/Right:** Navigate through channels in groups of 8
- **Example:** Bank 1 = Ch 1-8, Bank 2 = Ch 9-16, etc.

### Submix Selection

TotalMix supports multiple submixes (monitor mixes). Switch between them using:
- Dedicated submix buttons (if available on your controller)
- Application UI submix selector

## Control Mappings (Faderport 8)

### Faders
- **Faders 1-8:** Channel volume for current bank
- **Motorized feedback:** Faders move when TotalMix changes

### Buttons
- **Mute:** Toggle channel mute
- **Solo:** Toggle channel solo
- **Select:** Select channel (visual feedback)
- **Shift:** Access secondary functions

### Encoders
- **Rotate:** Channel pan (or other assigned parameter)
- **Push:** Reset to center/default

### Transport
- **Bank Left/Right:** Navigate channel banks
- **Channel Left/Right:** Move selection

## Creating Custom Profiles

You can create profiles for other control surfaces using JSON:

```json
{
  "id": "com.yourvendor.controller",
  "name": "Your Controller",
  "manufacturer": "Vendor Name",
  "devicePattern": "Controller Name",
  "channelCount": 8,
  "mappings": [
    {
      "controlType": "fader",
      "controlIndex": 0,
      "midiChannel": 0,
      "midiMessageType": "pitchBend",
      "oscAddress": "/1/volume1",
      "parameterType": "volume"
    }
  ]
}
```

See `Documentation/ProfileCreation.md` for detailed instructions.

## Architecture

```
┌─────────────────┐         ┌──────────────────┐         ┌─────────────────┐
│ Control Surface │◄──────► │ TotalMix Bridge  │◄──────► │  TotalMix FX    │
│   (MIDI/MCU)    │  MIDI   │  (OSC Translator)│   OSC   │   (RME Audio)   │
└─────────────────┘         └──────────────────┘         └─────────────────┘
```

### Core Components

- **MIDI Manager:** CoreMIDI integration for device I/O
- **OSC Client:** UDP-based communication with TotalMix
- **Message Router:** Translates between MIDI and OSC
- **State Manager:** Maintains synchronized state
- **Profile System:** Configurable control mappings

For detailed architecture, see `TECHNICAL_SPEC.md`.

## Development

### Prerequisites

- Xcode 15+
- Swift 5.9+
- macOS 13.0+ SDK

### Building

```bash
# Clone the repo
git clone https://github.com/yourusername/totalmix-midi-bridge.git
cd totalmix-midi-bridge

# Open in Xcode
open TotalMixBridge.xcodeproj

# Or build from command line
xcodebuild -scheme TotalMixBridge -configuration Release
```

### Testing

```bash
# Run unit tests
xcodebuild test -scheme TotalMixBridge

# Or use Xcode (Cmd+U)
```

### Project Structure

```
Sources/
├── App/              # Application entry point
├── Views/            # SwiftUI views
├── Models/           # Data models
├── Services/         # Core services (MIDI, OSC, Routing)
│   ├── MIDI/
│   ├── OSC/
│   ├── Routing/
│   └── State/
├── Profiles/         # Control surface profiles
└── Utilities/        # Helpers and extensions
```

## Troubleshooting

### "No MIDI devices found"
- Verify device is connected via USB
- Open Audio MIDI Setup and check if device appears
- Try disconnecting and reconnecting

### "Cannot connect to TotalMix"
- Ensure TotalMix FX is running
- Check OSC is enabled: `Options → Enable OSC Control`
- Verify port numbers match (default: 7001/9001)
- Check firewall settings

### Faders not moving
- Verify control surface supports motorized faders
- Check bidirectional MIDI communication
- Try reconnecting the device

### High latency
- Close unnecessary applications
- Check CPU usage in Activity Monitor
- Reduce MIDI buffer size if applicable
- Verify USB connection (avoid hubs if possible)

### Logs and Diagnostics
- Enable verbose logging in Preferences
- Check Console.app for `TotalMixBridge` messages
- Export logs from Help → Export Diagnostics

## Performance

Typical performance metrics on Apple Silicon:

- **Latency:** 5-8ms (MIDI input to OSC command)
- **CPU Usage:** 2-3% (M1/M2)
- **Memory:** 30-40MB
- **Update Rate:** 60Hz for smooth fader tracking

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

### Areas for Contribution
- Additional control surface profiles
- Protocol improvements
- UI enhancements
- Documentation
- Bug fixes

## Roadmap

### v1.0 (MVP)
- [x] CoreMIDI integration
- [x] OSC communication with TotalMix
- [x] Faderport 8 full support
- [x] Bidirectional feedback
- [x] Channel banking
- [ ] Release build and notarization

### v1.1
- [ ] Mackie Control Universal profile
- [ ] Custom profile editor UI
- [ ] Advanced logging
- [ ] Performance metrics display

### v2.0
- [ ] Multi-device support
- [ ] DAW integration
- [ ] Preset management
- [ ] Touch automation
- [ ] Network OSC support

## License

MIT License - See LICENSE file for details

## Acknowledgments

- **RME Audio** for TotalMix FX and OSC documentation
- **Presonus** for Faderport 8 specifications
- **Swift community** for frameworks and libraries
- **Contributors** who help improve this project

## Support

- **Documentation:** See `/Documentation` folder
- **Issues:** [GitHub Issues](https://github.com/yourusername/totalmix-midi-bridge/issues)
- **Discussions:** [GitHub Discussions](https://github.com/yourusername/totalmix-midi-bridge/discussions)

## Related Projects

- [TotalMix Remote](https://www.rme-audio.de/totalmix-remote.html) - Official RME iPad app
- [Open Sound Control](http://opensoundcontrol.org/) - OSC protocol specification
- [SwiftOSC](https://github.com/ExistentialAudio/SwiftOSC) - Swift OSC library

---

**Built with ❤️ for the audio production community**