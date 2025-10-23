//
//  StateManager.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation
import Combine

/// Protocol for managing mixer state
protocol StateManagerProtocol: AnyObject {
    /// Current mixer state
    var mixerState: AnyPublisher<MixerState, Never> { get }

    /// Initialize with channel count
    func initialize(channelCount: Int)

    /// Get channel volume
    func getChannelVolume(_ index: Int) -> Float

    /// Update channel volume
    func updateChannelVolume(_ index: Int, value: Float)

    /// Get channel pan
    func getChannelPan(_ index: Int) -> Float

    /// Update channel pan
    func updateChannelPan(_ index: Int, value: Float)

    /// Get channel mute state
    func getChannelMute(_ index: Int) -> Bool

    /// Update channel mute state
    func updateChannelMute(_ index: Int, isMuted: Bool)

    /// Get channel solo state
    func getChannelSolo(_ index: Int) -> Bool

    /// Update channel solo state
    func updateChannelSolo(_ index: Int, isSolo: Bool)

    /// Select a channel
    func selectChannel(_ index: Int)

    /// Get current bank offset
    func getCurrentBankOffset() -> Int

    /// Set bank offset
    func setBankOffset(_ offset: Int)

    /// Adjust bank offset by delta
    func adjustBankOffset(by delta: Int)

    /// Update master volume
    func updateMasterVolume(_ value: Float)

    /// Get master volume
    func getMasterVolume() -> Float
}

/// Manages the synchronized state between TotalMix and control surface
final class StateManager: StateManagerProtocol {
    // MARK: - Properties

    private let stateSubject = CurrentValueSubject<MixerState, Never>(MixerState())

    private let stateQueue = DispatchQueue(
        label: "com.totalmixbridge.state",
        qos: .userInitiated,
        attributes: .concurrent
    )

    private let bankSize = 8 // Number of channels per bank

    // MARK: - Published Properties

    var mixerState: AnyPublisher<MixerState, Never> {
        stateSubject.eraseToAnyPublisher()
    }

    // MARK: - Initialization

    init() {
        // Initialize with default 24 channels
        initialize(channelCount: 24)
    }

    // MARK: - Public Methods

    func initialize(channelCount: Int) {
        stateQueue.async(flags: .barrier) { [weak self] in
            var state = MixerState()
            state.channels = (1...channelCount).map { index in
                Channel(id: index, name: "Channel \(index)")
            }
            self?.stateSubject.send(state)

            print("🎚 State initialized with \(channelCount) channels")
        }
    }

    func getChannelVolume(_ index: Int) -> Float {
        return stateQueue.sync {
            stateSubject.value.channels[safe: index - 1]?.volume ?? 0.75
        }
    }

    func updateChannelVolume(_ index: Int, value: Float) {
        stateQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            var state = self.stateSubject.value
            if let channelIndex = state.channels.firstIndex(where: { $0.id == index }) {
                state.channels[channelIndex].volume = value
                self.stateSubject.send(state)
            }
        }
    }

    func getChannelPan(_ index: Int) -> Float {
        return stateQueue.sync {
            stateSubject.value.channels[safe: index - 1]?.pan ?? 0.0
        }
    }

    func updateChannelPan(_ index: Int, value: Float) {
        stateQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            var state = self.stateSubject.value
            if let channelIndex = state.channels.firstIndex(where: { $0.id == index }) {
                state.channels[channelIndex].pan = value
                self.stateSubject.send(state)
            }
        }
    }

    func getChannelMute(_ index: Int) -> Bool {
        return stateQueue.sync {
            stateSubject.value.channels[safe: index - 1]?.isMuted ?? false
        }
    }

    func updateChannelMute(_ index: Int, isMuted: Bool) {
        stateQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            var state = self.stateSubject.value
            if let channelIndex = state.channels.firstIndex(where: { $0.id == index }) {
                state.channels[channelIndex].isMuted = isMuted
                self.stateSubject.send(state)
            }
        }
    }

    func getChannelSolo(_ index: Int) -> Bool {
        return stateQueue.sync {
            stateSubject.value.channels[safe: index - 1]?.isSolo ?? false
        }
    }

    func updateChannelSolo(_ index: Int, isSolo: Bool) {
        stateQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            var state = self.stateSubject.value
            if let channelIndex = state.channels.firstIndex(where: { $0.id == index }) {
                state.channels[channelIndex].isSolo = isSolo
                self.stateSubject.send(state)
            }
        }
    }

    func selectChannel(_ index: Int) {
        stateQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            var state = self.stateSubject.value

            // Deselect all channels
            for i in 0..<state.channels.count {
                state.channels[i].isSelected = false
            }

            // Select the requested channel
            if let channelIndex = state.channels.firstIndex(where: { $0.id == index }) {
                state.channels[channelIndex].isSelected = true
            }

            self.stateSubject.send(state)
        }
    }

    func getCurrentBankOffset() -> Int {
        return stateQueue.sync {
            stateSubject.value.currentBankOffset
        }
    }

    func setBankOffset(_ offset: Int) {
        stateQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            var state = self.stateSubject.value

            let maxOffset = max(0, state.channels.count - self.bankSize)
            state.currentBankOffset = max(0, min(offset, maxOffset))

            self.stateSubject.send(state)

            print("🏦 Bank offset: \(state.currentBankOffset) (channels \(state.currentBankOffset + 1)-\(state.currentBankOffset + self.bankSize))")
        }
    }

    func adjustBankOffset(by delta: Int) {
        let currentOffset = getCurrentBankOffset()
        let newOffset = currentOffset + (delta * bankSize)
        setBankOffset(newOffset)
    }

    func updateMasterVolume(_ value: Float) {
        stateQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            var state = self.stateSubject.value
            state.masterVolume = value
            self.stateSubject.send(state)
        }
    }

    func getMasterVolume() -> Float {
        return stateQueue.sync {
            stateSubject.value.masterVolume
        }
    }
}
