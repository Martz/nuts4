# TotalMix MIDI Bridge - Development Plan

## Project Overview

**Goal:** Build a high-performance macOS application that bridges MIDI control surfaces (Presonus Faderport 8) with RME TotalMix FX using OSC protocol for low-latency, bidirectional control.

**Timeline:** 8 weeks to MVP
**Platform:** macOS 13.0+ (Ventura and later)
**Language:** Swift 5.9+
**Architecture:** SwiftUI + Combine + CoreMIDI + Network framework

---

## Phase 1: Foundation (Week 1-2)

### Objectives
- Set up project structure
- Implement core MIDI communication layer
- Implement OSC communication layer
- Create basic UI for testing

### Tasks

#### Week 1: Project Setup & MIDI Layer
- [x] Create technical specification
- [x] Design architecture
- [ ] Create Xcode project with SwiftUI app target
- [ ] Configure Swift Package Manager dependencies
- [ ] Implement `MIDIManager` class
  - [ ] CoreMIDI client initialization
  - [ ] Device enumeration and discovery
  - [ ] MIDI input port creation
  - [ ] MIDI output port for feedback
  - [ ] Hot-plug detection
- [ ] Implement `MIDIDevice` and `MIDIMessage` models
- [ ] Write unit tests for MIDI layer
- [ ] Test with real MIDI device (Faderport 8)

#### Week 2: OSC Layer
- [ ] Implement `OSCClient` class
  - [ ] UDP socket setup with Network framework
  - [ ] Send connection (to TotalMix)
  - [ ] Receive listener (for feedback)
  - [ ] Connection state management
  - [ ] Auto-reconnect logic
- [ ] Implement OSC message encoder/decoder
  - [ ] OSC message format (address + arguments)
  - [ ] OSC bundle support
  - [ ] Type tag parsing
- [ ] Implement `OSCMessage` and related models
- [ ] Write unit tests for OSC layer
- [ ] Test connection with TotalMix FX

### Deliverables
- Working MIDI device enumeration and I/O
- OSC communication with TotalMix
- Basic SwiftUI interface showing connection status
- Unit test coverage > 80%

---

## Phase 2: Message Translation (Week 3)

### Objectives
- Build routing and translation engine
- Implement bidirectional message conversion
- Create state management system

### Tasks

#### Message Router
- [ ] Implement `MessageRouter` class
  - [ ] Profile-based MIDI → OSC translation
  - [ ] OSC → MIDI feedback translation
  - [ ] Control type mapping (faders, buttons, encoders)
- [ ] Implement `ParameterMapper` utility
  - [ ] MIDI value scaling (0-127, 0-16383)
  - [ ] OSC float normalization (0.0-1.0)
  - [ ] Pan mapping (-1.0 to 1.0)
  - [ ] Decibel conversion for volume
- [ ] Handle different parameter types
  - [ ] Volume (continuous)
  - [ ] Pan (continuous)
  - [ ] Mute (toggle)
  - [ ] Solo (toggle)
  - [ ] Select (momentary)

#### State Manager
- [ ] Implement `StateManager` class
  - [ ] Channel state caching
  - [ ] Bank offset management
  - [ ] Submix selection state
  - [ ] State synchronization
- [ ] Implement `MixerState` and `Channel` models
- [ ] Implement conflict resolution
- [ ] Add state persistence (UserDefaults)

#### Integration
- [ ] Connect MIDI → Router → OSC pipeline
- [ ] Connect OSC → Router → MIDI pipeline
- [ ] Add logging and diagnostics
- [ ] Write integration tests

### Deliverables
- Complete bidirectional message flow
- State synchronization working
- Integration tests passing
- Latency < 15ms (target: < 10ms)

---

## Phase 3: Faderport 8 Profile (Week 4)

### Objectives
- Full support for Presonus Faderport 8
- All controls mapped and functional
- Bidirectional feedback working

### Tasks

#### Profile Creation
- [ ] Create `FaderPort8Profile.json`
  - [ ] 8 fader mappings (Pitch Bend → volume)
  - [ ] 8 mute button mappings (Note On → mute)
  - [ ] 8 solo button mappings (Note On → solo)
  - [ ] 8 select button mappings (Note On → select)
  - [ ] 8 encoder mappings (CC → pan)
  - [ ] Transport controls (bank left/right)
- [ ] Document Faderport 8 MIDI implementation
  - [ ] MIDI channel assignments
  - [ ] Note numbers for buttons
  - [ ] CC numbers for encoders

#### Feature Implementation
- [ ] Fader control (volume)
  - [ ] Receive pitch bend from Faderport
  - [ ] Send OSC volume command
  - [ ] Receive OSC feedback
  - [ ] Send pitch bend to move motor
- [ ] Button control (mute/solo/select)
  - [ ] Receive note on/off
  - [ ] Toggle state in StateManager
  - [ ] Send OSC command
  - [ ] Send LED feedback (note on with velocity)
- [ ] Encoder control (pan)
  - [ ] Receive CC messages
  - [ ] Map to pan value
  - [ ] Send OSC pan command
- [ ] Channel banking
  - [ ] Bank left/right buttons
  - [ ] Update bank offset in StateManager
  - [ ] Refresh all fader/button states
  - [ ] Visual feedback for current bank

#### Testing with Hardware
- [ ] Connect Faderport 8
- [ ] Test all 8 faders
- [ ] Test all buttons
- [ ] Test encoders
- [ ] Test banking
- [ ] Verify motorized fader feedback
- [ ] Verify LED feedback
- [ ] Measure latency

### Deliverables
- Complete Faderport 8 support
- Profile JSON file
- Hardware testing completed
- Latency target achieved (< 10ms)

---

## Phase 4: Profile System (Week 5)

### Objectives
- Extensible profile architecture
- Profile loading and management
- Support for multiple control surfaces

### Tasks

#### Profile Manager
- [ ] Implement `ProfileManager` class
  - [ ] Load built-in profiles from bundle
  - [ ] Load user profiles from Application Support
  - [ ] Profile validation
  - [ ] Profile caching
- [ ] Implement profile file format
  - [ ] JSON schema definition
  - [ ] Codable conformance
  - [ ] Version management
- [ ] Create profile directory structure
  - [ ] Built-in profiles location
  - [ ] User profiles location
  - [ ] Profile installation

#### Additional Profiles
- [ ] Create `MackieControlProfile.json`
  - [ ] Generic Mackie Control Universal mapping
  - [ ] 8-channel fader bank
  - [ ] Standard MCU button layout
- [ ] Create `GenericMIDIProfile.json`
  - [ ] Simple CC-based control
  - [ ] No feedback support
  - [ ] 8 faders, 8 buttons

#### Profile UI
- [ ] Profile selection view
  - [ ] List available profiles
  - [ ] Show profile details
  - [ ] Select active profile
- [ ] Profile editor (basic)
  - [ ] View profile mappings
  - [ ] Edit mapping parameters
  - [ ] Save custom profiles
- [ ] Profile import/export
  - [ ] Export profile to file
  - [ ] Import profile from file
  - [ ] Share profiles

### Deliverables
- Profile system working
- 3 built-in profiles (Faderport 8, Mackie, Generic)
- Profile manager UI
- User documentation for creating profiles

---

## Phase 5: Advanced Features (Week 6)

### Objectives
- Submix support
- Enhanced UI features
- Performance optimization
- Error handling and recovery

### Tasks

#### Submix Support
- [ ] Query TotalMix for available submixes
  - [ ] OSC command to get submix count
  - [ ] Parse submix names
- [ ] Submix selection UI
  - [ ] Dropdown or segmented control
  - [ ] Current submix indicator
- [ ] Update OSC addresses for submix
  - [ ] Format: `/1/busOutput` patterns
  - [ ] Switch all controls to new submix
- [ ] Submix state persistence

#### Enhanced UI
- [ ] Connection status view
  - [ ] MIDI device status
  - [ ] OSC connection status
  - [ ] Visual indicators (green/red)
- [ ] Channel visualization
  - [ ] Show current bank channels
  - [ ] Display channel names
  - [ ] Show fader values
  - [ ] Mute/solo indicators
- [ ] Settings/Preferences
  - [ ] OSC host and port configuration
  - [ ] MIDI device selection
  - [ ] Profile selection
  - [ ] Logging level
- [ ] Menu bar app option
  - [ ] Hide dock icon
  - [ ] Menu bar status item
  - [ ] Quick access menu

#### Performance Optimization
- [ ] Profile MIDI processing
  - [ ] Measure time per message
  - [ ] Identify bottlenecks
  - [ ] Optimize hot paths
- [ ] Profile OSC processing
  - [ ] Measure network latency
  - [ ] Optimize encoding/decoding
  - [ ] Batch updates where possible
- [ ] Memory optimization
  - [ ] Check for leaks with Instruments
  - [ ] Optimize allocations
  - [ ] Use value types effectively
- [ ] Latency optimization
  - [ ] Reduce queue hopping
  - [ ] Minimize synchronization
  - [ ] Target < 10ms achieved

#### Error Handling
- [ ] Connection recovery
  - [ ] Auto-reconnect MIDI devices
  - [ ] Auto-reconnect OSC
  - [ ] Exponential backoff
- [ ] Error reporting
  - [ ] User-friendly error messages
  - [ ] Logging system
  - [ ] Error recovery suggestions
- [ ] Edge case handling
  - [ ] Device unplugged during use
  - [ ] TotalMix quits unexpectedly
  - [ ] Invalid profile data
  - [ ] Conflicting MIDI messages

### Deliverables
- Submix control working
- Polished UI
- Performance targets met
- Robust error handling

---

## Phase 6: Testing & Release (Week 7-8)

### Objectives
- Comprehensive testing
- Documentation
- Release preparation
- Distribution

### Tasks

#### Week 7: Testing & Documentation

##### Testing
- [ ] Unit test coverage
  - [ ] All services tested
  - [ ] Edge cases covered
  - [ ] Mock implementations
  - [ ] Target: > 90% coverage
- [ ] Integration tests
  - [ ] Full MIDI → OSC → MIDI flow
  - [ ] Profile loading and switching
  - [ ] State synchronization
  - [ ] Error recovery
- [ ] Performance tests
  - [ ] Latency benchmarks
  - [ ] CPU usage monitoring
  - [ ] Memory leak detection
  - [ ] Load testing (rapid fader movements)
- [ ] Hardware testing
  - [ ] Test with Faderport 8
  - [ ] Test with other Mackie-compatible devices
  - [ ] Test with different RME interfaces
  - [ ] Test on Intel and Apple Silicon Macs

##### Documentation
- [ ] User Guide
  - [ ] Installation instructions
  - [ ] Quick start guide
  - [ ] Feature documentation
  - [ ] Troubleshooting
- [ ] Profile Creation Guide
  - [ ] JSON format reference
  - [ ] Mapping examples
  - [ ] Testing profiles
- [ ] API Documentation
  - [ ] Code documentation with DocC
  - [ ] Architecture overview
  - [ ] Contribution guidelines
- [ ] Video Tutorial (optional)
  - [ ] Installation and setup
  - [ ] Basic usage
  - [ ] Creating custom profiles

#### Week 8: Release Preparation

##### Code Signing & Notarization
- [ ] Create Apple Developer ID
- [ ] Configure code signing
  - [ ] Signing certificate
  - [ ] Provisioning profile
  - [ ] Entitlements configuration
- [ ] Enable Hardened Runtime
- [ ] Notarize with Apple
  - [ ] Upload to notarization service
  - [ ] Staple notarization ticket
  - [ ] Verify notarization

##### Build & Distribution
- [ ] Create Release build configuration
  - [ ] Optimization settings
  - [ ] Strip debug symbols
  - [ ] Version and build number
- [ ] Create DMG installer
  - [ ] Background image
  - [ ] Applications folder alias
  - [ ] License agreement
- [ ] Create GitHub Release
  - [ ] Tag version (v1.0.0)
  - [ ] Release notes
  - [ ] Upload DMG
  - [ ] Source code archive
- [ ] Announce release
  - [ ] GitHub Discussions
  - [ ] RME Forum
  - [ ] Reddit /r/audioengineering
  - [ ] Gearslutz/GearSpace

### Deliverables
- Production-ready application
- Complete documentation
- Notarized DMG installer
- GitHub release with binaries
- v1.0.0 shipped!

---

## Post-MVP Roadmap (v1.1+)

### Version 1.1 (Month 3)
- [ ] Additional control surface profiles
  - [ ] Icon Platform series
  - [ ] Behringer X-Touch
  - [ ] Custom MIDI Learn mode
- [ ] Advanced profile editor
  - [ ] Graphical mapping interface
  - [ ] MIDI learning
  - [ ] Test mode
- [ ] Enhanced logging and diagnostics
  - [ ] Export logs
  - [ ] Real-time message viewer
  - [ ] Performance metrics display

### Version 1.2 (Month 4)
- [ ] TotalMix snapshot integration
  - [ ] Recall snapshots from controller
  - [ ] Store snapshots
  - [ ] Snapshot navigation
- [ ] Preset system
  - [ ] Save mixer configurations
  - [ ] Recall configurations
  - [ ] Preset organization

### Version 2.0 (Month 6+)
- [ ] Multi-device support
  - [ ] Control multiple TotalMix instances
  - [ ] Device chaining
  - [ ] Cross-device synchronization
- [ ] DAW integration
  - [ ] Logic Pro control
  - [ ] Ableton Live integration
  - [ ] Pro Tools support
- [ ] Network OSC support
  - [ ] Control TotalMix over network
  - [ ] Multiple clients
  - [ ] Security/authentication
- [ ] iOS companion app
  - [ ] iPad remote control
  - [ ] Touch-based mixing
  - [ ] Wireless control

---

## Technical Milestones

### Latency Targets
- **Week 2:** < 20ms (initial implementation)
- **Week 3:** < 15ms (optimized routing)
- **Week 4:** < 10ms (production target)
- **Week 6:** < 8ms (final optimization)

### Performance Targets
- **CPU Usage:** < 5% on Apple Silicon
- **Memory:** < 50MB footprint
- **Update Rate:** 60Hz for smooth fader tracking
- **Startup Time:** < 2 seconds to fully operational

### Test Coverage Targets
- **Week 3:** > 70% unit test coverage
- **Week 5:** > 80% unit test coverage
- **Week 7:** > 90% unit test coverage
- **Integration tests:** All critical paths covered

---

## Risk Management

### Technical Risks

| Risk | Impact | Mitigation |
|------|--------|------------|
| CoreMIDI complexity | High | Early prototyping, thorough testing |
| OSC protocol variations | Medium | Reference RME documentation, testing |
| Latency requirements | High | Performance profiling from day 1 |
| Motorized fader feedback | Medium | Hardware testing, fallback modes |
| Profile system complexity | Medium | Iterative design, JSON validation |

### Project Risks

| Risk | Impact | Mitigation |
|------|--------|------------|
| Hardware availability | Medium | Emulation mode, community testing |
| Apple API changes | Low | Target stable macOS versions |
| Scope creep | Medium | Strict MVP definition, phase planning |
| Testing coverage | Medium | Automated testing, CI/CD setup |

---

## Success Criteria

### MVP (Version 1.0)
- ✅ Faderport 8 fully supported
- ✅ All 8 channels controllable
- ✅ Bidirectional feedback working
- ✅ Mute, Solo, Select functional
- ✅ Channel banking working
- ✅ Sub-10ms latency achieved
- ✅ Stable connection handling
- ✅ Native macOS app
- ✅ Notarized and distributed

### Quality Metrics
- ✅ > 90% test coverage
- ✅ Zero critical bugs
- ✅ < 5% CPU usage
- ✅ < 50MB memory
- ✅ User documentation complete
- ✅ Code documentation complete

### User Success
- ✅ 5-minute setup time
- ✅ "Just works" out of the box
- ✅ Responsive and intuitive
- ✅ Reliable and stable
- ✅ Extensible for other controllers

---

## Development Workflow

### Daily Workflow
1. Review current phase tasks
2. Pick highest priority task
3. Implement with TDD approach
4. Write/update tests
5. Run full test suite
6. Update documentation
7. Commit with descriptive message

### Weekly Workflow
1. Review phase objectives
2. Update task status
3. Test on real hardware
4. Performance profiling
5. Code review
6. Update PLAN.md progress
7. Push to branch

### Tools & Practices
- **Version Control:** Git with feature branches
- **Testing:** XCTest for unit and integration tests
- **Profiling:** Instruments for performance analysis
- **Documentation:** Inline docs + DocC
- **Code Style:** Swift standard conventions
- **CI/CD:** GitHub Actions (future)

---

## Resources

### Documentation
- [CoreMIDI Programming Guide](https://developer.apple.com/library/archive/documentation/MusicAudio/Conceptual/CoreMIDIGuide/)
- [TotalMix FX Manual](https://www.rme-audio.de/download/totmfx_e.pdf)
- [OSC 1.0 Specification](http://opensoundcontrol.org/spec-1_0)
- [Mackie Control Protocol](http://www.jlcooper.com/docs/mcu_protocol_1.pdf)
- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui)
- [Combine Framework](https://developer.apple.com/documentation/combine)

### Community
- RME Forum: https://forum.rme-audio.de/
- Presonus Forum: https://forums.presonus.com/
- Swift Forums: https://forums.swift.org/

### Tools
- Xcode 15+
- Swift 5.9+
- Instruments (performance profiling)
- Audio MIDI Setup (macOS)
- MIDI Monitor app (debugging)

---

## Current Status

**Last Updated:** 2025-10-23
**Current Phase:** Phase 1 - Foundation
**Progress:** 15% (Documentation complete, scaffolding next)

### Completed
- ✅ Technical specification
- ✅ Architecture design
- ✅ README documentation
- ✅ Project planning

### In Progress
- 🔄 Xcode project setup
- 🔄 Code scaffolding

### Next Steps
1. Create Xcode project structure
2. Implement MIDIManager skeleton
3. Implement OSCClient skeleton
4. Create basic SwiftUI views
5. Begin Phase 1 development

---

**End of Plan**
