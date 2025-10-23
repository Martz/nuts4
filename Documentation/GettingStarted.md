# Getting Started with TotalMix MIDI Bridge

## Prerequisites

### System Requirements
- macOS 13.0 (Ventura) or later
- Xcode 15.0 or later
- Swift 5.9 or later

### Hardware Requirements
- MIDI control surface (e.g., Presonus Faderport 8)
- RME audio interface with TotalMix FX
- USB connection for MIDI device

## Building the Project

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/totalmix-midi-bridge.git
cd totalmix-midi-bridge
```

### 2. Open in Xcode

```bash
open Package.swift
```

Or use Xcode's File → Open and select `Package.swift`.

### 3. Resolve Dependencies

Xcode will automatically resolve Swift Package Manager dependencies:
- SwiftOSC (for OSC protocol implementation)

### 4. Build and Run

1. Select the "TotalMixBridge" scheme
2. Choose your target device (Mac)
3. Press `Cmd+R` to build and run

## Configuration

### Enable OSC in TotalMix FX

1. Open TotalMix FX
2. Go to `Options` → `Enable OSC Control`
3. Note the port numbers (default: 7001 for send, 9001 for receive)

### Connect Your MIDI Device

1. Connect your MIDI control surface via USB
2. Verify it appears in **Audio MIDI Setup** (`/Applications/Utilities/`)
3. Make sure the device is recognized by macOS

## First Launch

### 1. Launch the Application

Run the app from Xcode or from the Applications folder.

### 2. Select MIDI Device

1. In the sidebar, locate the "MIDI Device" section
2. Click "Scan" to detect available devices
3. Select your device from the dropdown
4. Click "Connect"

### 3. Select Control Profile

1. In the "Control Profile" section
2. Select the appropriate profile for your device
   - For Faderport 8: Choose "Presonus Faderport 8"
   - For other Mackie-compatible devices: Choose "Mackie Control Universal"

### 4. Configure OSC Connection

1. In the "OSC Configuration" section
2. Verify the settings match TotalMix:
   - **Host:** `127.0.0.1` (for local TotalMix)
   - **Send Port:** `7001`
   - **Receive Port:** `9001`
3. Click "Connect"

### 5. Verify Connection

Check the status indicators in the toolbar:
- **MIDI:** Should show green (connected)
- **OSC:** Should show green (connected)

## Testing the Setup

### Test Fader Control

1. Move a fader on your control surface
2. Watch the corresponding channel in TotalMix FX
3. The volume should change in real-time

### Test Bidirectional Feedback

1. Move a fader in TotalMix FX manually
2. The motorized fader on your control surface should move
3. LED feedback should update for mute/solo buttons

### Test Mute/Solo Buttons

1. Press the Mute button for a channel
2. The channel should mute in TotalMix
3. The LED should light up on your controller

## Troubleshooting

### MIDI Device Not Detected

- Disconnect and reconnect the USB cable
- Click "Scan" again
- Check **Audio MIDI Setup** to verify the device is recognized
- Try a different USB port

### OSC Connection Failed

- Verify TotalMix FX is running
- Check that OSC is enabled in TotalMix: `Options → Enable OSC Control`
- Verify port numbers match
- Check macOS firewall settings

### Faders Not Moving

- Ensure your control surface supports motorized faders
- Check that bidirectional MIDI is working
- Try reconnecting the MIDI device
- Verify the correct profile is selected

### High Latency

- Close unnecessary applications
- Check CPU usage in Activity Monitor
- Reduce update rate in Settings
- Use a direct USB connection (not a hub)

## Next Steps

- Explore [Profile Creation Guide](ProfileCreation.md) to create custom profiles
- Read the [Architecture Documentation](../ARCHITECTURE.md) to understand the system
- Check out [Advanced Features](AdvancedFeatures.md) for more capabilities

## Getting Help

- **GitHub Issues:** [Report bugs and request features](https://github.com/yourusername/totalmix-midi-bridge/issues)
- **Discussions:** [Ask questions and share tips](https://github.com/yourusername/totalmix-midi-bridge/discussions)
- **RME Forum:** [Community support](https://forum.rme-audio.de/)

## Keyboard Shortcuts

- `Cmd+,` - Open Settings
- `Cmd+R` - Reconnect devices
- `Cmd+D` - Toggle debug logging
- `Cmd+Q` - Quit application

---

**Happy mixing! 🎚️**
