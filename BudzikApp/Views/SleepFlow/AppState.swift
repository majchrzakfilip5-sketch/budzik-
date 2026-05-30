//
//  AppState.swift
//  BudzikApp
//
//  State machine for the redesigned sleep / alarm flow.
//  Three screens, switched with a smooth animation.
//

import SwiftUI
import Observation

/// The three top-level screens of the sleep flow.
enum AppState {
    case setup       // Ustawianie alarmu (wheel picker)
    case sleeping    // Tryb czuwania (zegar + księżyc)
    case waking      // Budzenie — 100 kroków (progress ring)
}

/// Drives the redesigned flow. Pure UI/demo state — no SwiftData here,
/// so the whole module can run standalone in a Preview.
@Observable
final class SleepFlowModel {

    // MARK: - Navigation
    var state: AppState = .setup

    // MARK: - Alarm config
    /// The latest time of the wake-up window (the value shown in the wheel).
    var wakeTime: Date = SleepFlowModel.defaultWakeTime

    /// Window length before `wakeTime` (smart-alarm "wake up easy between").
    let windowMinutes: Int = 30

    // MARK: - Step goal
    var steps: Int = 0
    let stepGoal: Int = 100

    /// Live clock value shown on the sleeping screen.
    var now: Date = .now

    private var clockTimer: Timer?
    private var stepTimer: Timer?

    // MARK: - Derived values

    /// Earliest moment of the wake window (`wakeTime − windowMinutes`).
    var windowStart: Date {
        Calendar.current.date(byAdding: .minute, value: -windowMinutes, to: wakeTime) ?? wakeTime
    }

    /// e.g. "06:30 - 07:00"
    var windowText: String {
        "\(Self.hhmm.string(from: windowStart)) - \(Self.hhmm.string(from: wakeTime))"
    }

    var progress: Double {
        guard stepGoal > 0 else { return 0 }
        return min(Double(steps) / Double(stepGoal), 1)
    }

    var goalReached: Bool { steps >= stepGoal }

    // MARK: - Transitions

    func start() {
        steps = 0
        withAnimation(.smooth(duration: 0.6)) { state = .sleeping }
        startClock()
    }

    /// Called from the sleeping screen "Stop ^" affordance.
    func stopSleeping() {
        stopClock()
        withAnimation(.smooth(duration: 0.6)) { state = .setup }
    }

    /// Simulate the alarm firing → user must walk 100 steps.
    func triggerWaking() {
        steps = 0
        withAnimation(.smooth(duration: 0.6)) { state = .waking }
        startStepSimulation()
    }

    /// Demo helper — add steps (e.g. a tap, or the simulation timer).
    func addSteps(_ count: Int = 1) {
        steps = min(steps + count, stepGoal)
        if goalReached { finishWaking() }
    }

    private func finishWaking() {
        stopStepSimulation()
        stopClock()
        // Brief pause so the ring can reach 100% before we dismiss.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            withAnimation(.smooth(duration: 0.7)) { self?.state = .setup }
        }
    }

    // MARK: - Timers

    private func startClock() {
        now = .now
        clockTimer?.invalidate()
        clockTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.now = .now
        }
    }

    private func stopClock() {
        clockTimer?.invalidate()
        clockTimer = nil
    }

    /// In a real build CMPedometer feeds steps; here we animate them for the demo.
    private func startStepSimulation() {
        stepTimer?.invalidate()
        stepTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
            self?.addSteps(1)
        }
    }

    private func stopStepSimulation() {
        stepTimer?.invalidate()
        stepTimer = nil
    }

    // MARK: - Helpers

    static let hhmm: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private static var defaultWakeTime: Date {
        Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: .now) ?? .now
    }
}
