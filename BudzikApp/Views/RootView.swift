import SwiftUI
import SwiftData
import UserNotifications

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var activeAlarmVM: ActiveAlarmViewModel?
    @State private var showActiveAlarm = false
    @State private var pendingAlarm: AlarmModel?

    @Query(sort: \AlarmModel.createdAt, order: .reverse) private var alarms: [AlarmModel]

    var body: some View {
        TabView {
            AlarmSetupView(onTestRun: triggerTestRun)
                .tabItem { Label("Alarm", systemImage: "alarm.fill") }

            HistoryView()
                .tabItem { Label("Historia", systemImage: "clock.arrow.circlepath") }

            SettingsView()
                .tabItem { Label("Ustawienia", systemImage: "gear") }
        }
        .fullScreenCover(isPresented: $showActiveAlarm) {
            if let vm = activeAlarmVM, let alarm = pendingAlarm {
                ActiveAlarmView(viewModel: vm, alarm: alarm, onFinish: handleSessionFinish)
            }
        }
        .onAppear {
            requestPermissionsIfNeeded()
            Task { await handleAppBecameActive() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .budzikAlarmFired)) { notif in
            handleAlarmFired(notif)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task { await handleAppBecameActive() }
            }
        }
    }

    private func requestPermissionsIfNeeded() {
        Task {
            _ = await AlarmService.shared.requestPermission()
        }
    }

    @MainActor
    private func handleAppBecameActive() async {
        if activeAlarmVM?.hasActiveSession == true {
            activeAlarmVM?.reinforceCurrentFeedback()
            showActiveAlarm = true
            return
        }

        if await recoverDeliveredAlarmIfNeeded() {
            return
        }

        await rescheduleAlarms()
    }

    @MainActor
    private func recoverDeliveredAlarmIfNeeded() async -> Bool {
        let delivered = await loadDeliveredNotifications()
        guard let notification = delivered.first(where: { notification in
            let isAlarm = notification.request.content.categoryIdentifier == Constants.NotificationCategory.alarm ||
                notification.request.content.userInfo["alarmId"] != nil
            let isRecent = Date().timeIntervalSince(notification.date) <= Constants.deliveredAlarmRecoverySeconds
            return isAlarm && isRecent
        }) else { return false }

        let alarmId = notification.request.content.userInfo["alarmId"] as? String
        guard let alarm = alarms.first(where: { $0.id.uuidString == alarmId }) ?? alarms.first(where: { $0.isActive }) else {
            return false
        }

        startSession(for: alarm)
        return true
    }

    private func loadDeliveredNotifications() async -> [UNNotification] {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getDeliveredNotifications { notifications in
                continuation.resume(returning: notifications)
            }
        }
    }

    private func rescheduleAlarms() async {
        let vm = AlarmViewModel(modelContext: modelContext)
        await vm.rescheduleAll()
    }

    private func handleAlarmFired(_ notification: Notification) {
        let alarmId = notification.userInfo?["alarmId"] as? String
        let matched = alarms.first { $0.id.uuidString == alarmId } ?? alarms.first { $0.isActive }
        guard let alarm = matched else { return }
        startSession(for: alarm)
    }

    private func triggerTestRun(_ alarm: AlarmModel) {
        startSession(for: alarm)
    }

    private func startSession(for alarm: AlarmModel) {
        if activeAlarmVM == nil {
            activeAlarmVM = ActiveAlarmViewModel(modelContext: modelContext)
        }
        pendingAlarm = alarm
        activeAlarmVM?.startSession(for: alarm)
        showActiveAlarm = true
    }

    private func handleSessionFinish() {
        activeAlarmVM?.endSession()
        showActiveAlarm = false
        pendingAlarm = nil
    }
}

extension Notification.Name {
    static let budzikAlarmFired = Notification.Name("budzikAlarmFired")
}
