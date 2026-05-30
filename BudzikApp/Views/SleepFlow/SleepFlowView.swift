//
//  SleepFlowView.swift
//  BudzikApp
//
//  Root coordinator for the redesigned sleep flow. Owns the state model
//  and switches between the three screens with a smooth animation.
//

import SwiftUI

struct SleepFlowView: View {
    @State private var model = SleepFlowModel()

    var body: some View {
        ZStack {
            NightSkyBackground()

            // Smooth cross-fade + slide between the three states.
            Group {
                switch model.state {
                case .setup:
                    SetupScreen(model: model)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                case .sleeping:
                    SleepScreen(model: model)
                        .transition(.opacity)
                case .waking:
                    WakingScreen(model: model)
                        .transition(.scale(scale: 1.05).combined(with: .opacity))
                }
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(false)
    }
}

#Preview("Sleep Flow") {
    SleepFlowView()
}
