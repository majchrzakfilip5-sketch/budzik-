import Foundation
import SwiftData
import Observation

enum AlarmState {
    case idle
    case ringing
    case walking
    case dismissed
}

@Observable
@MainActor
final class ActiveAlarmViewModel {
    // Live state surfaced to views.
    private(set) var state: AlarmState = .idle
    private(set) var stepCount: Int = 0
    private(set) var displayedStepCount: Int = 0
    private(set) var motionPermissionDenied: Bool = false
    var cheatWarning: String?

    let pedometer = PedometerService()
    let antiCheat = AntiCheatService()

    private let audio = AudioService.shared
    private let vibration = VibrationService.shared
    private var modelContext: ModelContext

    private(set) var alarm: AlarmModel?
    private var alarmStartedAt: Date?
    private var movementStartedAt: Date?
    private var lastStepSeenAt: Date?
    private var pedometerObservation: Task<Void, Never>?
    private var cheatObservation: Task<Void, Never>?
    private var displayStepAnimation: Task<Void, Never>?

    var stepGoal: Int { alarm?.stepGoal ?? Constants.stepGoal }
    var stepsRemaining: Int { max(0, stepGoal - stepCount) }
    var hasActiveSession: Bool {
        state == .ringing || state == .walking
    }

    var progress: Double {
        guard stepGoal > 0 else { return 0 }
        return min(1.0, Double(displayedStepCount) / Double(stepGoal))
    }

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Session lifecycle

    func startSession(for alarm: AlarmModel) {
        guard state == .idle else { return }
        self.alarm = alarm
        let startedAt = Date()
        alarmStartedAt = startedAt
        movementStartedAt = nil
        lastStepSeenAt = nil
        // Explicit pedometer reset before every new session — guards against stale state.
        pedometer.stopCounting()
        stepCount = 0
        displayedStepCount = 0
        state = .ringing
        motionPermissionDenied = (PedometerService().authorizationStatus == .denied)
        pedometer.startCounting(from: startedAt)
        antiCheat.startMonitoring()

        audio.playAlarm()
        AnalyticsService.log(.alarmStarted, properties: ["alarmId": alarm.id.uuidString])

        startObservers()
    }

    /// User pressed "Wstań i idź" — or the first real step was detected.
    func beginWalking() {
        guard state == .ringing else { return }
        switchToWalkingFeedback()
        AnalyticsService.log(.stepsStarted)
    }

    private func switchToWalkingFeedback() {
        guard state == .ringing else { return }
        let now = Date()
        movementStartedAt = now
        lastStepSeenAt = now
        state = .walking
        audio.stopAlarm()
        vibration.startWalkingPulse()
    }

    private func switchToRingingFeedback() {
        guard state == .walking else { return }
        movementStartedAt = nil
        lastStepSeenAt = nil
        state = .ringing
        vibration.stopWalkingPulse()
        audio.playAlarm()
        AnalyticsService.log(.cheatDetected, properties: ["reason": "noMovement"])
    }

    func reinforceCurrentFeedback() {
        switch state {
        case .ringing:
            vibration.stopWalkingPulse()
            audio.playAlarm()
        case .walking:
            audio.stopAlarm()
            vibration.startWalkingPulse()
        case .idle, .dismissed:
            break
        }
    }

    func confirmManualGoal() {
        guard state == .walking else { return }
        pedometer.manuallyConfirmGoal(stepGoal)
        // Manual confirmation triggers goal check via observer on next tick.
        stepCount = stepGoal
        displayedStepCount = stepGoal
        onStepGoalReached()
    }

    private func onStepGoalReached() {
        guard let alarm, let alarmStartedAt, state == .walking else { return }
        state = .dismissed
        alarm.isActive = false
        AlarmService.shared.cancelAlarm(alarm)
        AnalyticsService.log(.stepsCompleted, properties: ["steps": stepCount])

        let dismissedAt = Date()
        let record = WakeRecord(
            alarmTime: alarmFireDate(for: alarm),
            alarmStartedAt: alarmStartedAt,
            movementStartedAt: movementStartedAt,
            dismissedAt: dismissedAt,
            stepsTaken: stepCount,
            morningScore: 0
        )
        record.morningScore = MorningScoreCalculator.calculate(record: record)
        save(record: record)

        cleanup()
        AnalyticsService.log(.alarmDismissed, properties: ["score": record.morningScore])
    }

    // MARK: - Observers

    private func startObservers() {
        pedometerObservation?.cancel()
        cheatObservation?.cancel()

        pedometerObservation = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let newCount = self.pedometer.stepCount
                if newCount != self.stepCount {
                    self.stepCount = newCount
                    self.animateDisplayedSteps(to: newCount)
                    self.lastStepSeenAt = Date()
                    if self.state == .ringing && newCount > 0 {
                        self.switchToWalkingFeedback()
                        AnalyticsService.log(.stepsStarted)
                    }
                    self.checkCheatBySpeed()
                    if self.state == .walking && self.stepCount >= self.stepGoal {
                        self.onStepGoalReached()
                        return
                    }
                } else {
                    self.checkNoMovement()
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }

        cheatObservation = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.antiCheat.cheatDetected {
                    self.handleCheatDetected(reason: "Wykryto potrząsanie — zacznij od nowa")
                    self.antiCheat.reset()
                }
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
        }
    }

    private func animateDisplayedSteps(to target: Int) {
        guard target != displayedStepCount else { return }
        displayStepAnimation?.cancel()
        displayStepAnimation = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.displayedStepCount == target { return }
                if self.displayedStepCount < target {
                    self.displayedStepCount += 1
                } else {
                    self.displayedStepCount = target
                }
                try? await Task.sleep(nanoseconds: 90_000_000)
            }
        }
    }

    private func checkNoMovement() {
        guard state == .walking, let lastStepSeenAt else { return }
        let elapsed = Date().timeIntervalSince(lastStepSeenAt)
        if elapsed >= Constants.noMovementAlarmDelay {
            switchToRingingFeedback()
        }
    }

    private func checkCheatBySpeed() {
        guard state == .walking, let movementStartedAt else { return }
        let elapsed = Date().timeIntervalSince(movementStartedAt)
        if stepCount >= stepGoal && elapsed < Constants.minStepTimeSeconds {
            handleCheatDetected(reason: "Zbyt szybko — to niemożliwe pieszo. Zacznij od nowa.")
        }
    }

    private func handleCheatDetected(reason: String) {
        guard state == .walking || state == .ringing else { return }
        AnalyticsService.log(.cheatDetected, properties: ["reason": reason])
        cheatWarning = reason
        stepCount = 0
        displayedStepCount = 0
        movementStartedAt = nil
        lastStepSeenAt = nil
        state = .ringing
        vibration.stopWalkingPulse()
        audio.playAlarm()
        pedometer.reset(from: Date())
    }

    // MARK: - Cleanup

    func dismissCheatWarning() {
        cheatWarning = nil
    }

    func endSession() {
        cleanup()
        state = .idle
        alarm = nil
        stepCount = 0
        displayedStepCount = 0
        movementStartedAt = nil
        lastStepSeenAt = nil
        alarmStartedAt = nil
    }

    private func cleanup() {
        audio.stopAlarm()
        vibration.stopWalkingPulse()
        displayStepAnimation?.cancel()
        pedometer.stopCounting()
        antiCheat.stopMonitoring()
        pedometerObservation?.cancel()
        cheatObservation?.cancel()
    }

    private func save(record: WakeRecord) {
        modelContext.insert(record)
        do {
            try modelContext.save()
        } catch {
            print("[ActiveAlarmViewModel] Save wake record failed: \(error)")
        }
    }

    private func alarmFireDate(for alarm: AlarmModel) -> Date {
        let calendar = Calendar.current
        let now = Date()
        var components = calendar.dateComponents([.year, .month, .day], from: now)
        components.hour = alarm.hour
        components.minute = alarm.minute
        return calendar.date(from: components) ?? now
    }
}
