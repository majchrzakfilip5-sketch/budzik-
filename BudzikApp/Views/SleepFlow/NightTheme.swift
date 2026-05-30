//
//  NightTheme.swift
//  BudzikApp
//
//  Shared visual language for the sleep flow: the night-sky background,
//  the glassmorphism surface style, and palette constants.
//

import SwiftUI

enum NightTheme {

    // Palette sampled from the reference screens.
    static let skyTop      = Color(red: 0.10, green: 0.05, blue: 0.07)   // near-black, warm tint
    static let skyMid      = Color(red: 0.05, green: 0.13, blue: 0.16)
    static let skyBottom   = Color(red: 0.04, green: 0.27, blue: 0.30)   // deep teal
    static let tealGlow    = Color(red: 0.20, green: 0.55, blue: 0.58)
    static let glassStroke = Color.white.opacity(0.18)
    static let textPrimary = Color.white.opacity(0.92)
    static let textMuted   = Color.white.opacity(0.55)
}

// MARK: - Background

/// Deep, dark night-sky gradient with a soft nebula glow and scattered stars.
/// Uses `MeshGradient` on iOS 18+, falling back to layered gradients on iOS 17.
struct NightSkyBackground: View {
    var body: some View {
        ZStack {
            baseGradient
            // Soft teal nebula glow rising from the bottom.
            RadialGradient(
                colors: [NightTheme.tealGlow.opacity(0.45), .clear],
                center: .init(x: 0.5, y: 0.95),
                startRadius: 10,
                endRadius: 520
            )
            .blendMode(.screen)

            StarField(count: 60)
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var baseGradient: some View {
        if #available(iOS 18.0, *) {
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.5], [0.5, 0.5], [1, 0.5],
                    [0, 1], [0.5, 1], [1, 1]
                ],
                colors: [
                    NightTheme.skyTop, NightTheme.skyTop, NightTheme.skyTop,
                    NightTheme.skyMid, NightTheme.skyMid, NightTheme.skyMid,
                    NightTheme.skyBottom, NightTheme.tealGlow, NightTheme.skyBottom
                ]
            )
        } else {
            LinearGradient(
                colors: [NightTheme.skyTop, NightTheme.skyMid, NightTheme.skyBottom],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}

/// A deterministic scatter of faint stars.
struct StarField: View {
    let count: Int

    var body: some View {
        Canvas { context, size in
            var rng = SeededGenerator(seed: 42)
            for _ in 0..<count {
                let x = CGFloat.random(in: 0...size.width, using: &rng)
                let y = CGFloat.random(in: 0...(size.height * 0.7), using: &rng)
                let r = CGFloat.random(in: 0.5...1.6, using: &rng)
                let opacity = Double.random(in: 0.15...0.8, using: &rng)
                let rect = CGRect(x: x, y: y, width: r * 2, height: r * 2)
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(opacity)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Tiny reproducible RNG so the stars don't jump every redraw.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}

// MARK: - Glassmorphism

/// Translucent black surface with a hairline white border — the core UI material.
struct GlassSurface: ViewModifier {
    var cornerRadius: CGFloat = 28
    var fillOpacity: Double = 0.28

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.black.opacity(fillOpacity))
                    .background(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(.ultraThinMaterial.opacity(0.4))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(NightTheme.glassStroke, lineWidth: 1)
            )
    }
}

extension View {
    func glass(cornerRadius: CGFloat = 28, fillOpacity: Double = 0.28) -> some View {
        modifier(GlassSurface(cornerRadius: cornerRadius, fillOpacity: fillOpacity))
    }

    /// Rounded system font, matching the reference typography.
    func roundedFont(_ size: CGFloat, weight: Font.Weight = .regular) -> some View {
        font(.system(size: size, weight: weight, design: .rounded))
    }
}
