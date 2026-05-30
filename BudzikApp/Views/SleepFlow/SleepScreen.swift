//
//  SleepScreen.swift
//  BudzikApp
//
//  Screen 2 — the night is running. Live clock, moon, alarm window,
//  and a discreet "Stop ^" affordance to cancel.
//

import SwiftUI

struct SleepScreen: View {
    @Bindable var model: SleepFlowModel

    var body: some View {
        VStack(spacing: 0) {
            SleepAidPill()
                .padding(.horizontal, 20)
                .padding(.top, 8)

            HStack {
                MoonView(size: 120)
                    .padding(.leading, 28)
                Spacer()
            }
            .padding(.top, 24)

            Spacer(minLength: 0)

            // Giant live clock.
            Text(model.now, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
                .roundedFont(120, weight: .thin)
                .foregroundStyle(NightTheme.textPrimary)
                .monospacedDigit()
                .contentTransition(.numericText())

            // Alarm window with the underlined range.
            HStack(spacing: 12) {
                Text("Alarm")
                    .roundedFont(34, weight: .light)
                    .foregroundStyle(NightTheme.textMuted)
                Text(model.windowText)
                    .roundedFont(34, weight: .light)
                    .foregroundStyle(NightTheme.textPrimary)
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(NightTheme.textMuted)
                            .frame(height: 1)
                            .offset(y: 6)
                    }
            }
            .padding(.top, 4)

            Spacer()

            // Subtle Stop with an up-chevron. Long-press to simulate the
            // alarm firing → waking flow (demo affordance).
            Button { model.stopSleeping() } label: {
                VStack(spacing: 2) {
                    Image(systemName: "chevron.up")
                        .roundedFont(22, weight: .semibold)
                    Text("Stop")
                        .roundedFont(26, weight: .regular)
                }
                .foregroundStyle(NightTheme.textMuted)
            }
            .buttonStyle(.plain)
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.6).onEnded { _ in
                    model.triggerWaking()
                }
            )
            .padding(.bottom, 48)
        }
    }
}
