//
//  DateFormattingUtility.swift
//  ClientFlow
//
//  Created by Assistant on 2025-01-09.
//

import Foundation

class DateFormattingUtility {
    static let shared = DateFormattingUtility()

    private let iso8601Formatter = ISO8601DateFormatter()

    // UserDefaults key for timezone preference
    private let timezonePreferenceKey = "com.clientflow.timezone"

    // MARK: - Timezone Management

    var selectedTimeZone: TimeZone {
        get {
            if let timezoneName = UserDefaults.standard.string(forKey: timezonePreferenceKey),
               let tz = TimeZone(identifier: timezoneName) {
                return tz
            }
            return TimeZone.current
        }
        set {
            UserDefaults.standard.set(newValue.identifier, forKey: timezonePreferenceKey)
        }
    }

    var allTimeZones: [TimeZone] {
        TimeZone.knownTimeZoneIdentifiers.compactMap { TimeZone(identifier: $0) }
            .sorted { ($0.abbreviation() ?? "") < ($1.abbreviation() ?? "") }
    }

    var timeZoneDisplayNames: [(TimeZone, String)] {
        allTimeZones.map { tz in
            let offset = Double(tz.secondsFromGMT()) / 3600
            let offsetStr = String(format: "%+.1f", offset).replacingOccurrences(of: ".0", with: "")
            let abbrev = tz.abbreviation() ?? "UTC"
            let displayName = "\(tz.identifier) (UTC\(offsetStr), \(abbrev))"
            return (tz, displayName)
        }
    }

    // MARK: - Friendly Date Formatting

    /// Format date as relative friendly string (e.g., "Today at 2:30 PM", "Yesterday", "3 days ago", "Jan 5, 2025")
    func friendlyDate(from dateString: String) -> String {
        guard let date = iso8601Formatter.date(from: dateString) else {
            return dateString
        }
        return friendlyDate(date)
    }

    /// Format date as relative friendly string
    func friendlyDate(_ date: Date) -> String {
        let calendar = Calendar.current
        let now = Date()
        let tz = selectedTimeZone

        // Create date components in the selected timezone
        var calendar = calendar
        calendar.timeZone = tz

        let nowComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: now)
        let dateComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)

        let daysDiff = calendar.dateComponents([.day], from: date, to: now).day ?? 0

        // Today
        if daysDiff == 0 && nowComponents.day == dateComponents.day {
            return "Today at \(timeString(date))"
        }

        // Yesterday
        if daysDiff == 1 && nowComponents.month == dateComponents.month {
            return "Yesterday at \(timeString(date))"
        }

        // Last 7 days
        if daysDiff > 0 && daysDiff <= 7 {
            return "\(daysDiff) days ago"
        }

        // Same year
        if nowComponents.year == dateComponents.year {
            let dateFormatter = DateFormatter()
            dateFormatter.timeZone = tz
            dateFormatter.dateFormat = "MMM d"
            return dateFormatter.string(from: date)
        }

        // Different year
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = tz
        dateFormatter.dateFormat = "MMM d, yyyy"
        return dateFormatter.string(from: date)
    }

    /// Format date with time (e.g., "Jan 5, 2025 2:30 PM")
    func fullDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = selectedTimeZone
        formatter.dateFormat = "MMM d, yyyy h:mm a"
        return formatter.string(from: date)
    }

    /// Format date with time from ISO string
    func fullDateTime(from dateString: String) -> String {
        guard let date = iso8601Formatter.date(from: dateString) else {
            return dateString
        }
        return fullDateTime(date)
    }

    /// Format just the time (e.g., "2:30 PM")
    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = selectedTimeZone
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }

    /// Format short date and time (e.g., "Jan 5 2:30 PM")
    func shortDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = selectedTimeZone
        formatter.dateFormat = "MMM d h:mm a"
        return formatter.string(from: date)
    }

    /// Format short date and time from ISO string
    func shortDateTime(from dateString: String) -> String {
        guard let date = iso8601Formatter.date(from: dateString) else {
            return dateString
        }
        return shortDateTime(date)
    }

    /// Format just date (e.g., "Jan 5, 2025")
    func dateOnly(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = selectedTimeZone
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }

    /// Format just date from ISO string
    func dateOnly(from dateString: String) -> String {
        guard let date = iso8601Formatter.date(from: dateString) else {
            return dateString
        }
        return dateOnly(date)
    }
}
