//
//  ProfileInfoView.swift
//  TotalMixBridge
//
//  Created by TotalMixBridge on 2025-10-23.
//

import SwiftUI

struct ProfileInfoView: View {
    let profile: ControlProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                Text(profile.name)
                    .font(.title2)
                    .fontWeight(.bold)

                Text(profile.manufacturer)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Divider()

            // Details
            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 8) {
                GridRow {
                    Text("Channels:")
                        .foregroundColor(.secondary)
                    Text("\(profile.channelCount)")
                }

                GridRow {
                    Text("Version:")
                        .foregroundColor(.secondary)
                    Text(profile.version)
                }

                GridRow {
                    Text("Mappings:")
                        .foregroundColor(.secondary)
                    Text("\(profile.mappings.count)")
                }
            }
            .font(.caption)

            Divider()

            // Features
            VStack(alignment: .leading, spacing: 8) {
                Text("Features")
                    .font(.headline)

                FlowLayout(spacing: 8) {
                    if profile.features.hasMotorizedFaders {
                        FeatureBadge(text: "Motorized Faders")
                    }
                    if profile.features.hasEncoders {
                        FeatureBadge(text: "Encoders")
                    }
                    if profile.features.hasScribbleStrips {
                        FeatureBadge(text: "Scribble Strips")
                    }
                    if profile.features.hasTransport {
                        FeatureBadge(text: "Transport")
                    }
                    if profile.features.supportsColors {
                        FeatureBadge(text: "Color Support")
                    }
                }
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
        .padding()
    }
}

struct FeatureBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.blue.opacity(0.2))
            .foregroundColor(.blue)
            .cornerRadius(4)
    }
}

// Simple flow layout for feature badges
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        var totalHeight: CGFloat = 0
        var totalWidth: CGFloat = 0
        var lineWidth: CGFloat = 0
        var lineHeight: CGFloat = 0

        for size in sizes {
            if lineWidth + size.width > proposal.width ?? .infinity {
                totalHeight += lineHeight + spacing
                lineWidth = size.width
                lineHeight = size.height
            } else {
                lineWidth += size.width + spacing
                lineHeight = max(lineHeight, size.height)
            }
            totalWidth = max(totalWidth, lineWidth)
        }

        totalHeight += lineHeight

        return CGSize(width: totalWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var lineX = bounds.minX
        var lineY = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if lineX + size.width > bounds.maxX {
                lineY += lineHeight + spacing
                lineHeight = 0
                lineX = bounds.minX
            }

            subview.place(
                at: CGPoint(x: lineX, y: lineY),
                proposal: ProposedViewSize(size)
            )

            lineHeight = max(lineHeight, size.height)
            lineX += size.width + spacing
        }
    }
}

#Preview {
    ProfileInfoView(
        profile: ControlProfile(
            name: "Presonus Faderport 8",
            manufacturer: "Presonus",
            devicePattern: "Faderport",
            version: "1.0",
            channelCount: 8,
            features: ProfileFeatures(
                hasMotorizedFaders: true,
                hasEncoders: true,
                hasScribbleStrips: false,
                hasTransport: true,
                supportsColors: false
            ),
            mappings: []
        )
    )
    .frame(width: 400)
}
