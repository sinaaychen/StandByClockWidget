import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
#if canImport(ActivityKit)
import ActivityKit
#endif
#if canImport(AppIntents)
import AppIntents
#endif

// MARK: - App Group & Sync Configuration

enum StandByConfig {
    /// Update this App Group identifier to match your Apple Developer Team in Xcode.
    static let appGroupID = "group.com.sinaaychen.standbyclock"
    static let batteryStorageKey = "standby.syncedDeviceBatteries.v1"
    static let preferencesStorageKey = "standby.clockPreferences.v1"
}

// MARK: - Device Battery Models

enum AppleDeviceKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case iPhone
    case appleWatch
    case airPods
    case iPad
    case mac

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .iPhone: return "iPhone"
        case .appleWatch: return "Watch"
        case .airPods: return "AirPods"
        case .iPad: return "iPad"
        case .mac: return "Mac"
        }
    }

    var sfSymbol: String {
        switch self {
        case .iPhone: return "iphone"
        case .appleWatch: return "applewatch"
        case .airPods: return "airpodspro"
        case .iPad: return "ipad"
        case .mac: return "macbook"
        }
    }
}

struct DeviceBatteryInfo: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var name: String
    var kind: AppleDeviceKind
    /// Normalized battery level in the range 0.0 ... 1.0
    var level: Double
    var isCharging: Bool
    var updatedAt: Date

    var clampedLevel: Double {
        min(max(level, 0.0), 1.0)
    }

    var percentage: Int {
        Int((clampedLevel * 100).rounded())
    }

    var tintColor: Color {
        if isCharging {
            return .green
        }
        if clampedLevel <= 0.20 {
            return .red
        }
        if clampedLevel <= 0.40 {
            return .yellow
        }
        return .green
    }

    static let previewDevices: [DeviceBatteryInfo] = [
        DeviceBatteryInfo(
            id: "preview-iphone",
            name: "iPhone",
            kind: .iPhone,
            level: 0.92,
            isCharging: true,
            updatedAt: .now
        ),
        DeviceBatteryInfo(
            id: "preview-watch",
            name: "Apple Watch",
            kind: .appleWatch,
            level: 0.78,
            isCharging: false,
            updatedAt: .now
        ),
        DeviceBatteryInfo(
            id: "preview-ipad",
            name: "iPad",
            kind: .iPad,
            level: 0.64,
            isCharging: false,
            updatedAt: .now
        ),
        DeviceBatteryInfo(
            id: "preview-mac",
            name: "MacBook",
            kind: .mac,
            level: 0.35,
            isCharging: false,
            updatedAt: .now
        )
    ]
}

// MARK: - Widget Appearance Options (AppEnum for Widget Configuration)

enum TimeFormatOption: String, Codable, CaseIterable, Sendable {
    case system
    case twelveHour
    case twentyFourHour

    var label: String {
        switch self {
        case .system: return "System Default"
        case .twelveHour: return "12-Hour"
        case .twentyFourHour: return "24-Hour"
        }
    }
}

enum StandByAccentTheme: String, Codable, CaseIterable, Sendable {
    case iceWhite
    case warmAmber
    case electricBlue
    case mintGreen

    var label: String {
        switch self {
        case .iceWhite: return "Ice White"
        case .warmAmber: return "Warm Amber"
        case .electricBlue: return "Electric Blue"
        case .mintGreen: return "Mint Green"
        }
    }

    var clockColor: Color {
        switch self {
        case .iceWhite: return .white
        case .warmAmber: return Color(red: 1.0, green: 0.76, blue: 0.38)
        case .electricBlue: return Color(red: 0.42, green: 0.78, blue: 1.0)
        case .mintGreen: return Color(red: 0.45, green: 0.94, blue: 0.72)
        }
    }

    var dateColor: Color {
        switch self {
        case .iceWhite: return Color.white.opacity(0.68)
        case .warmAmber: return Color(red: 1.0, green: 0.62, blue: 0.25).opacity(0.85)
        case .electricBlue: return Color(red: 0.42, green: 0.78, blue: 1.0).opacity(0.75)
        case .mintGreen: return Color(red: 0.45, green: 0.94, blue: 0.72).opacity(0.75)
        }
    }
}

enum BatteryVisualStyle: String, Codable, CaseIterable, Sendable {
    case rings
    case bars

    var label: String {
        switch self {
        case .rings: return "Battery Rings"
        case .bars: return "Compact Bars"
        }
    }
}

#if canImport(AppIntents)
extension TimeFormatOption: AppEnum {
    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "Clock Format"
    }

    static var caseDisplayRepresentations: [TimeFormatOption: DisplayRepresentation] {
        [
            .system: "System Default",
            .twelveHour: "12-Hour",
            .twentyFourHour: "24-Hour"
        ]
    }
}

extension StandByAccentTheme: AppEnum {
    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "Accent Theme"
    }

    static var caseDisplayRepresentations: [StandByAccentTheme: DisplayRepresentation] {
        [
            .iceWhite: "Ice White",
            .warmAmber: "Warm Amber",
            .electricBlue: "Electric Blue",
            .mintGreen: "Mint Green"
        ]
    }
}

extension BatteryVisualStyle: AppEnum {
    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "Battery Style"
    }

    static var caseDisplayRepresentations: [BatteryVisualStyle: DisplayRepresentation] {
        [
            .rings: "Battery Rings",
            .bars: "Compact Bars"
        ]
    }
}
#endif

// MARK: - Formatting Helpers

enum ClockTextFormatter {
    static func timeString(for date: Date, format: TimeFormatOption) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        switch format {
        case .system:
            formatter.setLocalizedDateFormatFromTemplate("jm")
            // Strip AM/PM marker for oversized StandBy clock typography while keeping locale 12/24h hours.
            let uses24h = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .autoupdatingCurrent)?
                .contains("a") == false
            formatter.dateFormat = uses24h ? "HH:mm" : "h:mm"
        case .twelveHour:
            formatter.dateFormat = "h:mm"
        case .twentyFourHour:
            formatter.dateFormat = "HH:mm"
        }
        return formatter.string(from: date)
    }

    static func meridiems(for date: Date, format: TimeFormatOption) -> String? {
        switch format {
        case .twentyFourHour:
            return nil
        case .twelveHour:
            let formatter = DateFormatter()
            formatter.dateFormat = "a"
            return formatter.string(from: date)
        case .system:
            let uses24h = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .autoupdatingCurrent)?
                .contains("a") == false
            if uses24h { return nil }
            let formatter = DateFormatter()
            formatter.dateFormat = "a"
            return formatter.string(from: date)
        }
    }

    static func compactDateString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.setLocalizedDateFormatFromTemplate("EEEMMMd")
        return formatter.string(from: date).uppercased()
    }
}

// MARK: - Shared App Group + iCloud KVS Battery Store

enum StandBySharedStore {
    private static var defaults: UserDefaults {
        UserDefaults(suiteName: StandByConfig.appGroupID) ?? .standard
    }

    /// Reads the current iPhone's live battery level (5% increments per iOS privacy rules)
    /// and merges it with any iCloud-synced Apple devices (iPad, Mac, Apple Watch).
    @MainActor
    static func refreshAndLoadDevices() -> [DeviceBatteryInfo] {
        var devices = loadStoredDevices()

        #if canImport(UIKit)
        UIDevice.current.isBatteryMonitoringEnabled = true
        let rawLevel = UIDevice.current.batteryLevel
        let state = UIDevice.current.batteryState

        // On Simulator, batteryLevel is -1.0; fall back to a clean sample value when running in Simulator.
        let level: Double = rawLevel >= 0 ? Double(rawLevel) : 0.85
        let isCharging: Bool = (state == .charging || state == .full)
        let currentKind: AppleDeviceKind = UIDevice.current.userInterfaceIdiom == .pad ? .iPad : .iPhone
        let currentID = "local-\(currentKind.rawValue)"

        let localDevice = DeviceBatteryInfo(
            id: currentID,
            name: UIDevice.current.name,
            kind: currentKind,
            level: level,
            isCharging: isCharging,
            updatedAt: .now
        )

        if let index = devices.firstIndex(where: { $0.id == currentID }) {
            devices[index] = localDevice
        } else {
            devices.insert(localDevice, at: 0)
        }

        saveDevices(devices, syncToCloud: true)
        #endif

        return sortedDevices(devices)
    }

    static func loadStoredDevices() -> [DeviceBatteryInfo] {
        // Pull latest iCloud Key-Value Store snapshot if available.
        let kvs = NSUbiquitousKeyValueStore.default
        kvs.synchronize()

        var merged: [String: DeviceBatteryInfo] = [:]

        if let localData = defaults.data(forKey: StandByConfig.batteryStorageKey),
           let localDevices = try? JSONDecoder().decode([DeviceBatteryInfo].self, from: localData) {
            for device in localDevices {
                merged[device.id] = device
            }
        }

        if let cloudData = kvs.data(forKey: StandByConfig.batteryStorageKey),
           let cloudDevices = try? JSONDecoder().decode([DeviceBatteryInfo].self, from: cloudData) {
            for device in cloudDevices {
                if let existing = merged[device.id] {
                    if device.updatedAt > existing.updatedAt {
                        merged[device.id] = device
                    }
                } else {
                    merged[device.id] = device
                }
            }
        }

        return sortedDevices(Array(merged.values))
    }

    static func saveDevices(_ devices: [DeviceBatteryInfo], syncToCloud: Bool) {
        guard let encoded = try? JSONEncoder().encode(devices) else { return }
        defaults.set(encoded, forKey: StandByConfig.batteryStorageKey)
        if syncToCloud {
            let kvs = NSUbiquitousKeyValueStore.default
            kvs.set(encoded, forKey: StandByConfig.batteryStorageKey)
            kvs.synchronize()
        }
    }

    private static func sortedDevices(_ devices: [DeviceBatteryInfo]) -> [DeviceBatteryInfo] {
        let priority: [AppleDeviceKind: Int] = [
            .iPhone: 0,
            .appleWatch: 1,
            .airPods: 2,
            .iPad: 3,
            .mac: 4
        ]
        return devices.sorted { lhs, rhs in
            let p1 = priority[lhs.kind] ?? 99
            let p2 = priority[rhs.kind] ?? 99
            if p1 != p2 { return p1 < p2 }
            return lhs.name < rhs.name
        }
    }
}

// MARK: - Live Activity Attributes (Full-Screen StandBy Option)

#if canImport(ActivityKit)
struct StandByClockAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable, Sendable {
        var devices: [DeviceBatteryInfo]
        var accentTheme: StandByAccentTheme
        var timeFormat: TimeFormatOption
        var referenceDate: Date
    }

    var sessionID: String
}
#endif
