import AppIntents
import SwiftUI
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

// MARK: - Widget Configuration Intent (Customizable Directly in StandBy / Home Screen)

struct StandByClockBatteryIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "StandBy Clock Settings" }
    static var description: IntentDescription {
        IntentDescription("Customize clock format, color theme, and battery layout.")
    }

    @Parameter(title: "Clock Format", default: .system)
    var timeFormat: TimeFormatOption

    @Parameter(title: "Accent Color", default: .iceWhite)
    var accentTheme: StandByAccentTheme

    @Parameter(title: "Battery Style", default: .rings)
    var batteryStyle: BatteryVisualStyle
}

// MARK: - Timeline Entry & Provider

struct StandByClockEntry: TimelineEntry {
    let date: Date
    let devices: [DeviceBatteryInfo]
    let configuration: StandByClockBatteryIntent
}

struct StandByClockProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> StandByClockEntry {
        StandByClockEntry(
            date: .now,
            devices: DeviceBatteryInfo.previewDevices,
            configuration: StandByClockBatteryIntent()
        )
    }

    func snapshot(
        for configuration: StandByClockBatteryIntent,
        in context: Context
    ) async -> StandByClockEntry {
        let devices = context.isPreview
            ? DeviceBatteryInfo.previewDevices
            : await MainActor.run { StandBySharedStore.refreshAndLoadDevices() }

        return StandByClockEntry(
            date: .now,
            devices: devices.isEmpty ? DeviceBatteryInfo.previewDevices : devices,
            configuration: configuration
        )
    }

    func timeline(
        for configuration: StandByClockBatteryIntent,
        in context: Context
    ) async -> Timeline<StandByClockEntry> {
        let now = Date.now
        let devices = await MainActor.run { StandBySharedStore.refreshAndLoadDevices() }
        let resolvedDevices = devices.isEmpty ? DeviceBatteryInfo.previewDevices : devices

        // Precompute 60 minute-aligned entries so the clock updates every minute
        // cleanly on StandBy while only consuming 1 timeline reload per hour.
        let calendar = Calendar.current
        let currentMinuteStart = calendar.dateInterval(of: .minute, for: now)?.start ?? now

        var entries: [StandByClockEntry] = []
        entries.reserveCapacity(60)

        for minuteOffset in 0..<60 {
            if let entryDate = calendar.date(byAdding: .minute, value: minuteOffset, to: currentMinuteStart) {
                entries.append(
                    StandByClockEntry(
                        date: entryDate,
                        devices: resolvedDevices,
                        configuration: configuration
                    )
                )
            }
        }

        return Timeline(entries: entries, policy: .atEnd)
    }
}

// MARK: - Widget 1: Combined Clock + Date + Synced Apple Device Batteries

struct StandByClockBatteryWidget: Widget {
    let kind: String = "StandByClockBatteryWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: StandByClockBatteryIntent.self,
            provider: StandByClockProvider()
        ) { entry in
            StandByClockBatteryView(entry: entry)
        }
        .configurationDisplayName("StandBy Clock & Batteries")
        .description("Big clock with date above and your Apple device batteries right beside it.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

// MARK: - Widget 2: Oversized Clock + Date (Pair Beside Apple's Built-in Batteries Widget)

struct StandByClockOnlyWidget: Widget {
    let kind: String = "StandByClockOnlyWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: StandByClockBatteryIntent.self,
            provider: StandByClockProvider()
        ) { entry in
            StandByClockOnlyView(entry: entry)
        }
        .configurationDisplayName("StandBy Big Clock")
        .description("Large centered clock with small date above—ideal beside Apple's built-in Batteries widget in StandBy.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

// MARK: - Widget 3: Full-Screen StandBy Live Activity (Edge-to-Edge Landscape Layout)

#if canImport(ActivityKit)
struct StandByFullScreenLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StandByClockAttributes.self) { context in
            StandByLiveActivityLockScreenView(state: context.state)
                .activityBackgroundTint(.black)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(ClockTextFormatter.compactDateString(for: context.state.referenceDate))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(context.state.accentTheme.dateColor)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let first = context.state.devices.first {
                        Label("\(first.percentage)%", systemImage: first.kind.sfSymbol)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(first.tintColor)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    LiveTickingClockText(
                        referenceDate: context.state.referenceDate,
                        format: context.state.timeFormat
                    )
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(context.state.accentTheme.clockColor)
                }
            } compactLeading: {
                Image(systemName: "clock.fill")
                    .foregroundStyle(context.state.accentTheme.clockColor)
            } compactTrailing: {
                if let first = context.state.devices.first {
                    Text("\(first.percentage)%")
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(first.tintColor)
                }
            } minimal: {
                Image(systemName: "clock.fill")
                    .foregroundStyle(context.state.accentTheme.clockColor)
            }
        }
    }
}

/// Live-updating wall clock for Live Activities using an interval anchored to midnight (or noon for 12h).
/// Keeps ticking in StandBy without background CPU or push updates.
private struct LiveTickingClockText: View {
    let referenceDate: Date
    let format: TimeFormatOption

    private var clockRange: ClosedRange<Date> {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: referenceDate)
        let hour = calendar.component(.hour, from: referenceDate)

        let use12Hour: Bool = switch format {
        case .twelveHour:
            true
        case .twentyFourHour:
            false
        case .system:
            DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .autoupdatingCurrent)?
                .contains("a") == true
        }

        if use12Hour && hour >= 13 {
            let noon = calendar.date(byAdding: .hour, value: 12, to: startOfDay) ?? startOfDay
            let end = calendar.date(byAdding: .hour, value: 12, to: noon) ?? noon.addingTimeInterval(43_200)
            return noon...end
        } else {
            let end = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay.addingTimeInterval(86_400)
            return startOfDay...end
        }
    }

    var body: some View {
        Text(timerInterval: clockRange, pauseTime: nil, countsDown: false, showsHours: true)
            .monospacedDigit()
    }
}

private struct StandByLiveActivityLockScreenView: View {
    let state: StandByClockAttributes.ContentState

    var body: some View {
        HStack(spacing: 16) {
            // Left spacer balances the right battery column so the big clock stays visually centered.
            Color.clear
                .frame(width: 68)

            VStack(alignment: .center, spacing: 4) {
                Text(ClockTextFormatter.compactDateString(for: state.referenceDate))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .tracking(1.6)
                    .foregroundStyle(state.accentTheme.dateColor)

                LiveTickingClockText(
                    referenceDate: state.referenceDate,
                    format: state.timeFormat
                )
                .font(.system(size: 56, weight: .heavy, design: .rounded))
                .foregroundStyle(state.accentTheme.clockColor)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(state.devices.prefix(4))) { device in
                    BatteryRingItemView(
                        device: device,
                        ringSize: 28,
                        lineWidth: 3,
                        showPercentage: true
                    )
                }
            }
            .frame(width: 82, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.black)
    }
}
#endif

// MARK: - Widget Bundle Entry Point

@main
struct StandByClockWidgetBundle: WidgetBundle {
    var body: some Widget {
        StandByClockBatteryWidget()
        StandByClockOnlyWidget()
        #if canImport(ActivityKit)
        StandByFullScreenLiveActivity()
        #endif
    }
}

// MARK: - Xcode Previews

#Preview("StandBy Small", as: .systemSmall) {
    StandByClockBatteryWidget()
} timeline: {
    StandByClockEntry(
        date: .now,
        devices: DeviceBatteryInfo.previewDevices,
        configuration: StandByClockBatteryIntent()
    )
}

#Preview("StandBy Medium", as: .systemMedium) {
    StandByClockBatteryWidget()
} timeline: {
    StandByClockEntry(
        date: .now,
        devices: DeviceBatteryInfo.previewDevices,
        configuration: StandByClockBatteryIntent()
    )
}
