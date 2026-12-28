import ActivityKit
import Combine
import SwiftUI
import UIKit
import WidgetKit

@main
struct StandByClockApp: App {
    @StateObject private var syncManager = BatterySyncManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(syncManager)
        }
    }
}

@MainActor
final class BatterySyncManager: ObservableObject {
    @Published var devices: [DeviceBatteryInfo] = []
    @Published var selectedTheme: StandByAccentTheme = .iceWhite
    @Published var selectedFormat: TimeFormatOption = .system
    @Published var isLiveActivityRunning: Bool = false
    @Published var statusMessage: String?

    private var cancellables: Set<AnyCancellable> = []

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        refresh()
        observeSystemEvents()
        syncLiveActivityState()
    }

    func refresh() {
        devices = StandBySharedStore.refreshAndLoadDevices()
        WidgetCenter.shared.reloadAllTimelines()
        updateLiveActivityIfNeeded()
    }

    func loadDemoDevicesForTesting() {
        var current = StandBySharedStore.refreshAndLoadDevices()
        let existingKinds = Set(current.map(\.kind))
        for sample in DeviceBatteryInfo.previewDevices where !existingKinds.contains(sample.kind) {
            current.append(sample)
        }
        StandBySharedStore.saveDevices(current, syncToCloud: false)
        devices = current
        WidgetCenter.shared.reloadAllTimelines()
        updateLiveActivityIfNeeded()
        statusMessage = "Loaded sample Apple devices for previewing."
    }

    func toggleLiveActivity() {
        if isLiveActivityRunning {
            stopLiveActivity()
        } else {
            startLiveActivity()
        }
    }

    private func startLiveActivity() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            statusMessage = "Enable Live Activities in Settings > StandBy Clock."
            return
        }

        let attributes = StandByClockAttributes(sessionID: UUID().uuidString)
        let state = StandByClockAttributes.ContentState(
            devices: devices.isEmpty ? DeviceBatteryInfo.previewDevices : devices,
            accentTheme: selectedTheme,
            timeFormat: selectedFormat,
            referenceDate: .now
        )

        do {
            _ = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
            isLiveActivityRunning = true
            statusMessage = "Full-screen StandBy Live Activity started."
        } catch {
            statusMessage = "Could not start Live Activity: \(error.localizedDescription)"
        }
    }

    private func stopLiveActivity() {
        Task {
            for activity in Activity<StandByClockAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            isLiveActivityRunning = false
            statusMessage = "StandBy Live Activity stopped."
        }
    }

    private func updateLiveActivityIfNeeded() {
        let currentActivities = Activity<StandByClockAttributes>.activities
        guard !currentActivities.isEmpty else {
            isLiveActivityRunning = false
            return
        }
        let state = StandByClockAttributes.ContentState(
            devices: devices.isEmpty ? DeviceBatteryInfo.previewDevices : devices,
            accentTheme: selectedTheme,
            timeFormat: selectedFormat,
            referenceDate: .now
        )
        Task {
            for activity in currentActivities {
                await activity.update(ActivityContent(state: state, staleDate: nil))
            }
        }
    }

    private func syncLiveActivityState() {
        isLiveActivityRunning = !Activity<StandByClockAttributes>.activities.isEmpty
    }

    private func observeSystemEvents() {
        let nc = NotificationCenter.default
        let names: [Notification.Name] = [
            UIDevice.batteryLevelDidChangeNotification,
            UIDevice.batteryStateDidChangeNotification,
            NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            UIApplication.willEnterForegroundNotification
        ]

        for name in names {
            nc.publisher(for: name)
                .receive(on: RunLoop.main)
                .sink { [weak self] _ in
                    guard let self else { return }
                    Task { @MainActor in
                        self.refresh()
                    }
                }
                .store(in: &cancellables)
        }
    }
}
