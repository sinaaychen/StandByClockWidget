import SwiftUI
import WidgetKit

// MARK: - Reusable Battery Components

struct BatteryRingItemView: View {
    let device: DeviceBatteryInfo
    var ringSize: CGFloat = 34
    var lineWidth: CGFloat = 3.5
    var showPercentage: Bool = true

    @Environment(\.widgetRenderingMode) private var renderingMode

    private var activeColor: Color {
        renderingMode == .accented ? .primary : device.tintColor
    }

    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: lineWidth)

                Circle()
                    .trim(from: 0, to: device.clampedLevel)
                    .stroke(
                        activeColor,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .widgetAccentable()

                Image(systemName: device.kind.sfSymbol)
                    .font(.system(size: ringSize * 0.38, weight: .semibold))
                    .foregroundStyle(.white)
                    .widgetAccentable()

                if device.isCharging {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: ringSize * 0.24, weight: .bold))
                        .foregroundStyle(activeColor)
                        .padding(2)
                        .background(Circle().fill(Color.black))
                        .offset(x: ringSize * 0.34, y: -ringSize * 0.34)
                        .widgetAccentable()
                }
            }
            .frame(width: ringSize, height: ringSize)

            if showPercentage {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(device.percentage)%")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .widgetAccentable()

                    Text(device.kind.displayName)
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                        .lineLimit(1)
                }
            }
        }
    }
}

struct BatteryCompactBarRow: View {
    let device: DeviceBatteryInfo
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var activeColor: Color {
        renderingMode == .accented ? .primary : device.tintColor
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: device.kind.sfSymbol)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .widgetAccentable()

                if device.isCharging {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(activeColor)
                        .widgetAccentable()
                }

                Spacer(minLength: 2)

                Text("\(device.percentage)%")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .widgetAccentable()
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.16))
                    Capsule()
                        .fill(activeColor)
                        .frame(width: max(4, geo.size.width * device.clampedLevel))
                        .widgetAccentable()
                }
            }
            .frame(height: 5)
        }
    }
}

// MARK: - Combined Clock + Date + Apple Device Batteries View

struct StandByClockBatteryView: View {
    let entry: StandByClockEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    private var accent: StandByAccentTheme {
        entry.configuration.accentTheme
    }

    private var timeText: String {
        ClockTextFormatter.timeString(for: entry.date, format: entry.configuration.timeFormat)
    }

    private var meridiemText: String? {
        ClockTextFormatter.meridiems(for: entry.date, format: entry.configuration.timeFormat)
    }

    private var dateText: String {
        ClockTextFormatter.compactDateString(for: entry.date)
    }

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                mediumLayout
            default:
                smallStandByLayout
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            showsBackground ? Color.black : Color.clear
        }
    }

    /// Optimized for StandBy Modular face (`systemSmall`, scaled up on screen)
    /// Small date above a big centered clock, with Apple device batteries beside the clock.
    private var smallStandByLayout: some View {
        let visibleDevices = Array(entry.devices.prefix(3))

        return HStack(spacing: 8) {
            VStack(alignment: .center, spacing: 2) {
                Text(dateText)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(accent.dateColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .widgetAccentable()

                Text(timeText)
                    .font(.system(size: 46, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(accent.clockColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .contentTransition(.numericText())
                    .widgetAccentable()

                if let meridiem = meridiemText {
                    Text(meridiem)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(accent.dateColor)
                        .widgetAccentable()
                }
            }
            .frame(maxWidth: .infinity)

            if !visibleDevices.isEmpty {
                Divider()
                    .overlay(Color.white.opacity(0.14))
                    .padding(.vertical, 12)

                VStack(spacing: 7) {
                    ForEach(visibleDevices) { device in
                        if entry.configuration.batteryStyle == .rings {
                            BatteryRingItemView(
                                device: device,
                                ringSize: 28,
                                lineWidth: 3,
                                showPercentage: false
                            )
                        } else {
                            BatteryCompactBarRow(device: device)
                                .frame(width: 44)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    /// Wide layout (`systemMedium`): Small date above giant centered clock,
    /// with a detailed Apple device battery column right beside the clock.
    private var mediumLayout: some View {
        let visibleDevices = Array(entry.devices.prefix(4))

        return HStack(spacing: 14) {
            VStack(alignment: .center, spacing: 2) {
                Text(dateText)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(accent.dateColor)
                    .lineLimit(1)
                    .widgetAccentable()

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(timeText)
                        .font(.system(size: 68, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accent.clockColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText())
                        .widgetAccentable()

                    if let meridiem = meridiemText {
                        Text(meridiem)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(accent.dateColor)
                            .widgetAccentable()
                    }
                }
            }
            .frame(maxWidth: .infinity)

            if !visibleDevices.isEmpty {
                Rectangle()
                    .fill(Color.white.opacity(0.14))
                    .frame(width: 1)
                    .padding(.vertical, 14)

                VStack(alignment: .leading, spacing: entry.configuration.batteryStyle == .rings ? 8 : 10) {
                    ForEach(visibleDevices) { device in
                        if entry.configuration.batteryStyle == .rings {
                            BatteryRingItemView(
                                device: device,
                                ringSize: 30,
                                lineWidth: 3.2,
                                showPercentage: true
                            )
                        } else {
                            BatteryCompactBarRow(device: device)
                                .frame(width: 88)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }
}

// MARK: - Clock-Only StandBy Widget (Pairs Beside Apple's Built-in Batteries Widget)

struct StandByClockOnlyView: View {
    let entry: StandByClockEntry

    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    private var accent: StandByAccentTheme {
        entry.configuration.accentTheme
    }

    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            Text(ClockTextFormatter.compactDateString(for: entry.date))
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .tracking(1.5)
                .foregroundStyle(accent.dateColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .widgetAccentable()

            Text(ClockTextFormatter.timeString(for: entry.date, format: entry.configuration.timeFormat))
                .font(.system(size: 64, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(accent.clockColor)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .contentTransition(.numericText())
                .widgetAccentable()

            if let meridiem = ClockTextFormatter.meridiems(for: entry.date, format: entry.configuration.timeFormat) {
                Text(meridiem)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(1.0)
                    .foregroundStyle(accent.dateColor)
                    .widgetAccentable()
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            showsBackground ? Color.black : Color.clear
        }
    }
}
