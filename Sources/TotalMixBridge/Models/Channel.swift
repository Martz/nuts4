//
//  Channel.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import Foundation

/// Represents a channel in the TotalMix mixer
struct Channel: Identifiable, Codable, Equatable {
    /// Unique channel identifier (1-based index)
    let id: Int

    /// Channel name
    var name: String

    /// Volume level (0.0 - 1.0)
    var volume: Float

    /// Pan position (-1.0 to 1.0, 0.0 is center)
    var pan: Float

    /// Mute state
    var isMuted: Bool

    /// Solo state
    var isSolo: Bool

    /// Channel type
    var channelType: ChannelType

    /// Is this channel selected
    var isSelected: Bool

    init(
        id: Int,
        name: String = "Channel \(id)",
        volume: Float = 0.75,
        pan: Float = 0.0,
        isMuted: Bool = false,
        isSolo: Bool = false,
        channelType: ChannelType = .input,
        isSelected: Bool = false
    ) {
        self.id = id
        self.name = name
        self.volume = volume
        self.pan = pan
        self.isMuted = isMuted
        self.isSolo = isSolo
        self.channelType = channelType
        self.isSelected = isSelected
    }
}

// MARK: - Channel Type

/// Type of channel in TotalMix
enum ChannelType: String, Codable {
    case input      // Hardware input
    case playback   // Software playback
    case output     // Hardware output
}

// MARK: - Mixer State

/// Represents the complete state of the TotalMix mixer
struct MixerState: Codable, Equatable {
    /// All channels in the mixer
    var channels: [Channel]

    /// Current bank offset (for channel banking)
    var currentBankOffset: Int

    /// Selected submix/bus
    var selectedSubmix: Int

    /// Master volume
    var masterVolume: Float

    init(
        channels: [Channel] = [],
        currentBankOffset: Int = 0,
        selectedSubmix: Int = 0,
        masterVolume: Float = 0.75
    ) {
        self.channels = channels
        self.currentBankOffset = currentBankOffset
        self.selectedSubmix = selectedSubmix
        self.masterVolume = masterVolume
    }

    /// Get channels for current bank (8 channels at a time)
    func getChannelsForCurrentBank(bankSize: Int = 8) -> [Channel] {
        let startIndex = currentBankOffset
        let endIndex = min(startIndex + bankSize, channels.count)

        guard startIndex < channels.count else {
            return []
        }

        return Array(channels[startIndex..<endIndex])
    }

    /// Total number of banks
    func totalBanks(bankSize: Int = 8) -> Int {
        guard !channels.isEmpty else { return 0 }
        return (channels.count + bankSize - 1) / bankSize
    }

    /// Current bank number (1-based)
    func currentBankNumber(bankSize: Int = 8) -> Int {
        guard bankSize > 0 else { return 0 }
        return (currentBankOffset / bankSize) + 1
    }
}

// MARK: - Safe Array Access

extension Array {
    /// Safe subscript that returns optional
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
