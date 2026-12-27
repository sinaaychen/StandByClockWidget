import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var syncManager: BatterySyncManager

    var body: some View {
        NavigationStack {
            List {
                Section("StandBy Preview") {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        standByMockupCard(date: context.date)
                    }
                    .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                    .listRowBackground(Color.clear)
                }

                Section("Synced Apple Devices") {
                    if syncManager.devices.isEmpty {
                        Text("No devices synced yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(syncManager.devices) { device in
                            HStack(spacing: 12) {
                                Image(systemName: device.kind.sfSymbol)
                                    .frame(width: 24)
                                    .foregroundStyle(device.tintColor)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(device.name)
                                        .font(.headline)
                                    Text("Updated \(device.updatedAt, style: .relative) ago")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                HStack(spacing: 4) {
                                    if device.isCharging {
                                        Image(systemName: "bolt.fill")
                                            .font(.caption)
                                            .foregroundStyle(.green)
                                    }
                                    Text("\(device.percentage)%")
                                        .font(.body.weight(.bold))
                                        .monospacedDigit()
                                }
                            }
                        }
                    }

                    Button("Refresh & Sync Now") {
                        syncManager.refresh()
                    }

                    Button("Add Sample Apple Devices (Preview)") {
                        syncManager.loadDemoDevicesForTesting()
                    }
                }

                Section("Full-Screen StandBy Live Activity") {
                    Picker("Clock Format", selection: $syncManager.selectedFormat) {
                        ForEach(TimeFormatOption.allCases, id: \.self) { option in
                            Text(option.label).tag(option)
                        }
                    }

                    Picker("Accent Color", selection: $syncManager.selectedTheme) {
                        ForEach(StandByAccentTheme.allCases, id: \.self) { theme in
                            Text(theme.label).tag(theme)
                        }
                    }

                    Button(syncManager.isLiveActivityRunning ? "Stop Full-Screen StandBy" : "Start Full-Screen StandBy") {
                        syncManager.toggleLiveActivity()
                    }
                    .foregroundStyle(syncManager.isLiveActivityRunning ? .red : .accentColor)

                    if let status = syncManager.statusMessage {
                        Text(status)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("iOS 27.3 StandBy Tips") {
                    Label(
                        "Modular Face: Place 'StandBy Big Clock' on the left and Apple's built-in 'Batteries' widget on the right to see live AirPods & Apple Watch charge.",
                        systemImage: "sparkles.rectangle.stack"
                    )
                    .font(.footnote)

                    Label(
                        "Combined Widget: Place 'StandBy Clock & Batteries' to show synced iPhone, iPad, Mac, and Watch batteries right beside the clock.",
                        systemImage: "battery.100.bolt"
                    )
                    .font(.footnote)
                }
            }
            .navigationTitle("StandBy Clock")
        }
    }

    private func standByMockupCard(date: Date) -> some View {
        let displayDevices = syncManager.devices.isEmpty
            ? DeviceBatteryInfo.previewDevices
            : syncManager.devices

        return HStack(spacing: 16) {
            VStack(alignment: .center, spacing: 2) {
                Text(ClockTextFormatter.compactDateString(for: date))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(syncManager.selectedTheme.dateColor)

                Text(ClockTextFormatter.timeString(for: date, format: syncManager.selectedFormat))
                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(syncManager.selectedTheme.clockColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity)

            Rectangle()
                .fill(Color.white.opacity(0.15))
                .frame(width: 1, height: 84)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(displayDevices.prefix(3))) { device in
                    HStack(spacing: 8) {
                        Image(systemName: device.kind.sfSymbol)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(device.tintColor)
                            .frame(width: 16)

                        Text("\(device.percentage)%")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.black)
        )
    }
}

#Preview {
    ContentView()
        .environmentObject(BatterySyncManager())
}
