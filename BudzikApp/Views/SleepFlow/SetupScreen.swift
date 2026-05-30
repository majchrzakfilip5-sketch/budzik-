//
//  SetupScreen.swift
//  BudzikApp
//
//  Screen 1 — set the wake-up time with a 5-minute wheel picker,
//  then start the night with the glowing "Start" button.
//

import SwiftUI

struct SetupScreen: View {
    @Bindable var model: SleepFlowModel

    var body: some View {
        VStack(spacing: 0) {
            SleepAidPill()
                .padding(.horizontal, 20)
                .padding(.top, 8)

            Spacer(minLength: 0)

            // Wheel picker inside a glass oval (the selection frame).
            ZStack {
                WheelTimePicker(selection: $model.wakeTime)
                    .frame(height: 216)
                    .padding(.horizontal, 24)

                // The highlighted selection row, drawn on top of the wheel.
                Capsule()
                    .stroke(NightTheme.glassStroke, lineWidth: 1)
                    .background(Capsule().fill(.white.opacity(0.04)))
                    .frame(width: 300, height: 76)
                    .allowsHitTesting(false)
            }

            VStack(spacing: 4) {
                Text("Wake up easy between")
                    .roundedFont(22, weight: .regular)
                Text(model.windowText)
                    .roundedFont(22, weight: .regular)
            }
            .foregroundStyle(NightTheme.textPrimary)
            .padding(.top, 26)

            Spacer(minLength: 0)

            StartButton { model.start() }
                .padding(.horizontal, 36)

            Spacer(minLength: 0)

            PageDots(count: 3, current: 0)
                .padding(.bottom, 24)

            BottomNavBar()
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
    }
}

// MARK: - Start button (wide pill, dark fill, outer glow)

struct StartButton: View {
    var action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            Text("Start")
                .roundedFont(26, weight: .medium)
                .foregroundStyle(NightTheme.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 96)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.10), Color.black],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay(
                    Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1)
                )
                // The bright outer glow from the reference.
                .shadow(color: NightTheme.tealGlow.opacity(0.9), radius: 28)
                .shadow(color: .white.opacity(0.35), radius: 12)
                .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in withAnimation(.snappy) { pressed = true } }
                .onEnded { _ in withAnimation(.snappy) { pressed = false } }
        )
    }
}
