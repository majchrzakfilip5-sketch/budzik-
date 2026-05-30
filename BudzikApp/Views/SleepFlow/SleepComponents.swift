//
//  SleepComponents.swift
//  BudzikApp
//
//  Reusable building blocks shared by the setup and sleeping screens:
//  the "Sleep Aid" player pill, the moon graphic, and the bottom nav bar.
//

import SwiftUI

// MARK: - Sleep Aid player pill (Dynamic-Island-like)

struct SleepAidPill: View {
    @State private var isPlaying = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "music.note")
                .roundedFont(18, weight: .medium)
                .foregroundStyle(NightTheme.textPrimary)

            Text("Sleep Aid")
                .roundedFont(20, weight: .medium)
                .foregroundStyle(NightTheme.textPrimary)

            Spacer()

            Button {
                withAnimation(.snappy) { isPlaying.toggle() }
            } label: {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .roundedFont(20, weight: .semibold)
                    .foregroundStyle(NightTheme.textPrimary)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .glass(cornerRadius: 32, fillOpacity: 0.35)
    }
}

// MARK: - Moon

/// A soft, stylised full moon rendered with gradients + faint craters,
/// so no image asset is required.
struct MoonView: View {
    var size: CGFloat = 120

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        Color(white: 0.92),
                        Color(white: 0.74),
                        Color(white: 0.55)
                    ],
                    center: .init(x: 0.38, y: 0.34),
                    startRadius: 2,
                    endRadius: size * 0.75
                )
            )
            .overlay(craters)
            .overlay(
                Circle().stroke(Color.white.opacity(0.15), lineWidth: 1)
            )
            .frame(width: size, height: size)
            .shadow(color: .white.opacity(0.25), radius: 24)
    }

    private var craters: some View {
        ZStack {
            crater(d: 0.22, x: 0.30, y: 0.62)
            crater(d: 0.14, x: 0.62, y: 0.30)
            crater(d: 0.10, x: 0.70, y: 0.66)
            crater(d: 0.08, x: 0.46, y: 0.46)
        }
    }

    private func crater(d: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(Color.black.opacity(0.10))
            .frame(width: size * d, height: size * d)
            .position(x: size * x, y: size * y)
    }
}

// MARK: - Bottom navigation bar

struct BottomNavItem: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    var badge: Bool = false
}

struct BottomNavBar: View {
    @State private var selected = 0

    private let items: [BottomNavItem] = [
        .init(title: "Sleep",      icon: "moon.fill"),
        .init(title: "Programs",   icon: "triangle"),
        .init(title: "Journal",    icon: "book.closed.fill"),
        .init(title: "Statistics", icon: "chart.bar.fill"),
        .init(title: "Profile",    icon: "person.crop.circle.fill", badge: true)
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Button {
                    withAnimation(.snappy) { selected = index }
                } label: {
                    navItem(item, isSelected: index == selected)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .glass(cornerRadius: 34, fillOpacity: 0.30)
        .overlay(
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .stroke(NightTheme.tealGlow.opacity(0.35), lineWidth: 1)
        )
    }

    private func navItem(_ item: BottomNavItem, isSelected: Bool) -> some View {
        VStack(spacing: 5) {
            Image(systemName: item.icon)
                .roundedFont(20, weight: .medium)
                .overlay(alignment: .topTrailing) {
                    if item.badge {
                        Circle()
                            .fill(.red)
                            .frame(width: 8, height: 8)
                            .offset(x: 6, y: -2)
                    }
                }
            Text(item.title)
                .roundedFont(12, weight: .medium)
        }
        .foregroundStyle(isSelected ? NightTheme.textPrimary : NightTheme.textMuted)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(
            Capsule()
                .fill(isSelected ? NightTheme.tealGlow.opacity(0.25) : .clear)
        )
    }
}

// MARK: - Page indicator dots

struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(i == current ? Color.white : Color.white.opacity(0.3))
                    .frame(width: 8, height: 8)
            }
        }
    }
}
