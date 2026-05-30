//
//  WakingScreen.swift
//  BudzikApp
//
//  Screen 3 — the alarm is ringing. A circular progress ring tracks the
//  100-step goal. There is intentionally NO exit / stop button: the screen
//  stays "locked" until the goal is reached.
//

import SwiftUI

struct WakingScreen: View {
    @Bindable var model: SleepFlowModel

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 6) {
                Text("Keep going!")
                    .roundedFont(30, weight: .semibold)
                    .foregroundStyle(NightTheme.textPrimary)
                Text("You're almost there.")
                    .roundedFont(18, weight: .regular)
                    .foregroundStyle(NightTheme.textMuted)
            }
            .padding(.bottom, 48)

            StepProgressRing(progress: model.progress,
                             steps: model.steps,
                             goal: model.stepGoal)
                .frame(width: 280, height: 280)

            Spacer()

            // No Stop button by design — the wake screen is locked.
            // A neutral hint replaces it.
            Label("Walk around to dismiss the alarm", systemImage: "figure.walk")
                .roundedFont(16, weight: .regular)
                .foregroundStyle(NightTheme.textMuted)
                .padding(.vertical, 14)
                .padding(.horizontal, 22)
                .glass(cornerRadius: 22, fillOpacity: 0.25)
                .padding(.bottom, 56)
        }
        // Demo only: tapping anywhere simulates a step. The real build feeds
        // steps from CMPedometer; remove this in production.
        .contentShape(Rectangle())
        .onTapGesture { model.addSteps(3) }
    }
}

// MARK: - Circular progress ring

struct StepProgressRing: View {
    let progress: Double
    let steps: Int
    let goal: Int

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 18)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    AngularGradient(
                        colors: [NightTheme.tealGlow, .cyan, .purple, NightTheme.tealGlow],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 18, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: NightTheme.tealGlow.opacity(0.6), radius: 10)
                .animation(.snappy, value: progress)

            VStack(spacing: 2) {
                Text("Steps")
                    .roundedFont(18, weight: .regular)
                    .foregroundStyle(NightTheme.textMuted)
                Text("\(steps)")
                    .roundedFont(84, weight: .thin)
                    .foregroundStyle(NightTheme.textPrimary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("of \(goal)")
                    .roundedFont(20, weight: .regular)
                    .foregroundStyle(NightTheme.textMuted)
            }
        }
    }
}
