import Foundation

enum FastingFormatters {
    private static let arabicLocale = Locale(identifier: "ar_SA")
    private static let westernLocale = Locale(identifier: "en_US_POSIX")

    static func clockTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = arabicLocale
        formatter.dateFormat = "h:mm a"
        let raw = formatter.string(from: date)
        return toWesternDigits(raw)
    }

    static func relativeDayAndTime(_ date: Date) -> String {
        let calendar = Calendar.current
        let timeStr = clockTime(date)
        if calendar.isDateInToday(date) {
            return "اليوم \(timeStr)"
        } else if calendar.isDateInTomorrow(date) {
            return "غداً \(timeStr)"
        } else if calendar.isDateInYesterday(date) {
            return "أمس \(timeStr)"
        } else {
            let df = DateFormatter()
            df.locale = arabicLocale
            df.dateFormat = "E d MMM"
            let dayStr = toWesternDigits(df.string(from: date))
            return "\(dayStr) • \(timeStr)"
        }
    }

    static func shortDate(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = arabicLocale
        df.dateFormat = "EEEE d MMM"
        return toWesternDigits(df.string(from: date))
    }

    static func weekdayShort(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = arabicLocale
        df.dateFormat = "EEE"
        return df.string(from: date)
    }

    static func dayKey(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = westernLocale
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: date)
    }

    static func hms(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    static func hoursMinutesArabic(_ interval: TimeInterval) -> String {
        let totalMinutes = max(0, Int(interval) / 60)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours == 0 {
            return "\(minutes) دقيقة"
        } else if minutes == 0 {
            return "\(hours) ساعة"
        } else {
            return "\(hours) س و \(minutes) د"
        }
    }

    static func shortHoursText(_ hours: Double) -> String {
        let whole = Int(hours)
        let mins = Int(((hours - Double(whole)) * 60).rounded())
        if mins == 0 {
            return "\(whole) س"
        }
        return "\(whole) س \(mins) د"
    }

    static func timeFromComponents(hour: Int, minute: Int) -> String {
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let date = Calendar.current.date(from: comps) ?? Date()
        return clockTime(date)
    }

    static func toWesternDigits(_ string: String) -> String {
        let arabicDigits: [Character: Character] = [
            "٠": "0", "١": "1", "٢": "2", "٣": "3", "٤": "4",
            "٥": "5", "٦": "6", "٧": "7", "٨": "8", "٩": "9"
        ]
        return String(string.map { arabicDigits[$0] ?? $0 })
    }
}
