import Foundation
import SwiftUI
import UIKit

@MainActor
final class FastingStore: ObservableObject {
    @Published var selectedPlan: FastingPlan {
        didSet { saveState() }
    }
    @Published var phase: TimerPhase {
        didSet { saveState() }
    }
    @Published var sessionStartDate: Date? {
        didSet { saveState() }
    }
    @Published var sessionTargetEndDate: Date? {
        didSet { saveState() }
    }
    @Published var records: [FastingRecord] {
        didSet { saveRecords() }
    }
    @Published var notificationSettings: NotificationSettings {
        didSet {
            saveSettings()
            syncAllNotifications()
        }
    }
    @Published var themeMode: AppThemeMode {
        didSet {
            UserDefaults.standard.set(themeMode.rawValue, forKey: Keys.themeMode)
        }
    }
    @Published var waterLog: WaterLog {
        didSet { saveWater() }
    }

    private enum Keys {
        static let plan = "siyami.plan"
        static let phase = "siyami.phase"
        static let startDate = "siyami.startDate"
        static let targetEndDate = "siyami.targetEndDate"
        static let records = "siyami.records"
        static let settings = "siyami.notificationSettings"
        static let themeMode = "siyami.themeMode"
        static let waterLog = "siyami.waterLog"
    }

    private let defaults = UserDefaults.standard
    private let notifications = NotificationManager.shared

    init() {
        // Load plan
        if let data = defaults.data(forKey: Keys.plan),
           let decoded = try? JSONDecoder().decode(FastingPlan.self, from: data) {
            self.selectedPlan = decoded
        } else {
            self.selectedPlan = FastingPlan.presets[2] // 16:8 default
        }

        // Load phase
        if let raw = defaults.string(forKey: Keys.phase),
           let decoded = TimerPhase(rawValue: raw) {
            self.phase = decoded
        } else {
            self.phase = .idle
        }

        self.sessionStartDate = defaults.object(forKey: Keys.startDate) as? Date
        self.sessionTargetEndDate = defaults.object(forKey: Keys.targetEndDate) as? Date

        // Load history
        if let data = defaults.data(forKey: Keys.records),
           let decoded = try? JSONDecoder().decode([FastingRecord].self, from: data) {
            self.records = decoded.sorted { $0.startDate > $1.startDate }
        } else {
            self.records = []
        }

        // Load notification settings
        if let data = defaults.data(forKey: Keys.settings),
           let decoded = try? JSONDecoder().decode(NotificationSettings.self, from: data) {
            self.notificationSettings = decoded
        } else {
            self.notificationSettings = NotificationSettings()
        }

        // Load theme
        if let raw = defaults.string(forKey: Keys.themeMode),
           let decoded = AppThemeMode(rawValue: raw) {
            self.themeMode = decoded
        } else {
            self.themeMode = .dark
        }

        // Load water log
        let today = FastingFormatters.dayKey(Date())
        if let data = defaults.data(forKey: Keys.waterLog),
           let decoded = try? JSONDecoder().decode(WaterLog.self, from: data),
           decoded.dayKey == today {
            self.waterLog = decoded
        } else {
            self.waterLog = WaterLog(dayKey: today, cups: 0, goal: 8)
        }
    }

    // MARK: - Session Actions

    func selectPlan(_ plan: FastingPlan) {
        selectedPlan = plan
        if phase == .fasting, let start = sessionStartDate {
            sessionTargetEndDate = start.addingTimeInterval(plan.fastingDuration)
            syncSessionNotifications()
        } else if phase == .eating, let start = sessionStartDate {
            sessionTargetEndDate = start.addingTimeInterval(plan.eatingDuration)
            syncSessionNotifications()
        }
        notifications.rescheduleDailyNotifications(settings: notificationSettings, plan: plan)
        hapticLight()
    }

    func startFasting(from startDate: Date = Date(), customEndDate: Date? = nil) {
        let targetEnd: Date
        if let customEnd = customEndDate, customEnd > startDate.addingTimeInterval(600) {
            targetEnd = customEnd
            let customHours = targetEnd.timeIntervalSince(startDate) / 3600
            if abs(customHours - selectedPlan.fastingHours) > 0.05 {
                selectedPlan = FastingPlan.custom(fastingHours: customHours)
            }
        } else {
            targetEnd = startDate.addingTimeInterval(selectedPlan.fastingDuration)
        }

        sessionStartDate = startDate
        sessionTargetEndDate = targetEnd
        phase = .fasting

        Task {
            if notifications.authorizationStatus == .notDetermined {
                _ = await notifications.requestAuthorization()
            }
            syncSessionNotifications()
        }
        hapticSuccess()
    }

    func updateSessionStartDate(_ newStart: Date) {
        guard phase == .fasting || phase == .eating else { return }
        sessionStartDate = newStart
        if phase == .fasting {
            sessionTargetEndDate = newStart.addingTimeInterval(selectedPlan.fastingDuration)
        } else {
            sessionTargetEndDate = newStart.addingTimeInterval(selectedPlan.eatingDuration)
        }
        syncSessionNotifications()
        hapticLight()
    }

    func updateSessionTargetEndDate(_ newEnd: Date) {
        guard let start = sessionStartDate, newEnd > start.addingTimeInterval(300) else { return }
        sessionTargetEndDate = newEnd
        if phase == .fasting {
            let newHours = newEnd.timeIntervalSince(start) / 3600
            selectedPlan = FastingPlan.custom(fastingHours: newHours)
        }
        syncSessionNotifications()
        hapticLight()
    }

    func finishFasting(saveToHistory: Bool, startEatingWindow: Bool, endDate: Date = Date()) {
        if saveToHistory, let start = sessionStartDate {
            let safeEnd = max(endDate, start.addingTimeInterval(60))
            let targetDuration: TimeInterval
            if let targetEnd = sessionTargetEndDate {
                targetDuration = max(60, targetEnd.timeIntervalSince(start))
            } else {
                targetDuration = selectedPlan.fastingDuration
            }

            let record = FastingRecord(
                startDate: start,
                endDate: safeEnd,
                targetDuration: targetDuration,
                planTitle: selectedPlan.title
            )
            records.insert(record, at: 0)
            records.sort { $0.startDate > $1.startDate }
        }

        if startEatingWindow {
            sessionStartDate = endDate
            sessionTargetEndDate = endDate.addingTimeInterval(selectedPlan.eatingDuration)
            phase = .eating
            syncSessionNotifications()
        } else {
            sessionStartDate = nil
            sessionTargetEndDate = nil
            phase = .idle
            notifications.cancelSessionNotifications()
        }
        hapticSuccess()
    }

    func stopEatingWindow() {
        sessionStartDate = nil
        sessionTargetEndDate = nil
        phase = .idle
        notifications.cancelSessionNotifications()
        hapticLight()
    }

    func startFromDailySchedule() {
        let cal = Calendar.current
        let now = Date()
        var comps = cal.dateComponents([.year, .month, .day], from: now)
        comps.hour = notificationSettings.dailyStartHour
        comps.minute = notificationSettings.dailyStartMinute
        comps.second = 0

        guard var scheduledStart = cal.date(from: comps) else {
            startFasting()
            return
        }

        // If today's scheduled start is in the future, check if yesterday's fast is still active
        if scheduledStart > now {
            if let yesterdayStart = cal.date(byAdding: .day, value: -1, to: scheduledStart) {
                let yesterdayEnd = yesterdayStart.addingTimeInterval(selectedPlan.fastingDuration)
                if yesterdayEnd > now {
                    scheduledStart = yesterdayStart
                } else {
                    scheduledStart = now
                }
            }
        }

        let targetEnd = scheduledStart.addingTimeInterval(selectedPlan.fastingDuration)
        if targetEnd <= now {
            startFasting(from: now)
        } else {
            startFasting(from: scheduledStart, customEndDate: targetEnd)
        }
    }

    // MARK: - History Actions

    func addManualRecord(startDate: Date, endDate: Date, plan: FastingPlan) {
        guard endDate > startDate else { return }
        let record = FastingRecord(
            startDate: startDate,
            endDate: endDate,
            targetDuration: plan.fastingDuration,
            planTitle: plan.title
        )
        records.insert(record, at: 0)
        records.sort { $0.startDate > $1.startDate }
        hapticSuccess()
    }

    func deleteRecord(_ record: FastingRecord) {
        records.removeAll { $0.id == record.id }
        hapticLight()
    }

    func clearAllRecords() {
        records = []
        hapticLight()
    }

    // MARK: - Water Tracker

    func refreshWaterDayIfNeeded() {
        let today = FastingFormatters.dayKey(Date())
        if waterLog.dayKey != today {
            waterLog = WaterLog(dayKey: today, cups: 0, goal: waterLog.goal)
        }
    }

    func incrementWater() {
        refreshWaterDayIfNeeded()
        waterLog.cups = min(30, waterLog.cups + 1)
        hapticLight()
    }

    func decrementWater() {
        refreshWaterDayIfNeeded()
        waterLog.cups = max(0, waterLog.cups - 1)
        hapticLight()
    }

    func updateWaterGoal(_ goal: Int) {
        waterLog.goal = min(max(goal, 4), 20)
    }

    // MARK: - Live Calculations

    func elapsed(at now: Date) -> TimeInterval {
        guard let start = sessionStartDate else { return 0 }
        return max(0, now.timeIntervalSince(start))
    }

    func totalTargetDuration() -> TimeInterval {
        if let start = sessionStartDate, let end = sessionTargetEndDate {
            return max(60, end.timeIntervalSince(start))
        }
        return phase == .eating ? selectedPlan.eatingDuration : selectedPlan.fastingDuration
    }

    func remaining(at now: Date) -> TimeInterval {
        guard let end = sessionTargetEndDate else { return totalTargetDuration() }
        return max(0, end.timeIntervalSince(now))
    }

    func progress(at now: Date) -> Double {
        let total = totalTargetDuration()
        guard total > 0 else { return 0 }
        return min(max(elapsed(at: now) / total, 0), 1.0)
    }

    func hasReachedGoal(at now: Date) -> Bool {
        guard let end = sessionTargetEndDate else { return false }
        return now >= end
    }

    func dailyScheduleEndTimeText() -> String {
        let startMinutes = notificationSettings.dailyStartHour * 60 + notificationSettings.dailyStartMinute
        let durationMinutes = Int((selectedPlan.fastingHours * 60).rounded())
        let endMinutes = (startMinutes + durationMinutes) % (24 * 60)
        return FastingFormatters.timeFromComponents(hour: endMinutes / 60, minute: endMinutes % 60)
    }

    // MARK: - Statistics

    var completedRecordsCount: Int {
        records.filter { $0.reachedGoal }.count
    }

    var totalFastingHours: Double {
        records.reduce(0) { $0 + $1.actualDuration / 3600.0 }
    }

    var longestFastDuration: TimeInterval {
        records.map { $0.actualDuration }.max() ?? 0
    }

    var averageFastDuration: TimeInterval {
        guard !records.isEmpty else { return 0 }
        let total = records.reduce(0) { $0 + $1.actualDuration }
        return total / Double(records.count)
    }

    var currentStreak: Int {
        let cal = Calendar.current
        let uniqueDays = Set(records.map { cal.startOfDay(for: $0.endDate) })
        guard !uniqueDays.isEmpty else { return 0 }

        var streak = 0
        var day = cal.startOfDay(for: Date())

        if !uniqueDays.contains(day) {
            guard let yesterday = cal.date(byAdding: .day, value: -1, to: day),
                  uniqueDays.contains(yesterday) else {
                return 0
            }
            day = yesterday
        }

        while uniqueDays.contains(day) {
            streak += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }

    var last7DaysSummary: [(date: Date, hours: Double)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let hours = records
                .filter { cal.isDate($0.endDate, inSameDayAs: day) }
                .reduce(0.0) { $0 + $1.actualDuration / 3600.0 }
            return (date: day, hours: hours)
        }
    }

    // MARK: - Notifications Sync

    func syncSessionNotifications() {
        switch phase {
        case .idle:
            notifications.cancelSessionNotifications()
        case .fasting:
            if let start = sessionStartDate, let end = sessionTargetEndDate {
                notifications.scheduleFastingNotifications(
                    startDate: start,
                    targetEndDate: end,
                    planTitle: selectedPlan.title,
                    settings: notificationSettings
                )
            }
        case .eating:
            if let end = sessionTargetEndDate {
                notifications.scheduleEatingWindowNotification(
                    eatingEndDate: end,
                    settings: notificationSettings
                )
            }
        }
    }

    func syncAllNotifications() {
        syncSessionNotifications()
        notifications.rescheduleDailyNotifications(
            settings: notificationSettings,
            plan: selectedPlan
        )
    }

    // MARK: - Persistence

    private func saveState() {
        if let data = try? JSONEncoder().encode(selectedPlan) {
            defaults.set(data, forKey: Keys.plan)
        }
        defaults.set(phase.rawValue, forKey: Keys.phase)
        if let start = sessionStartDate {
            defaults.set(start, forKey: Keys.startDate)
        } else {
            defaults.removeObject(forKey: Keys.startDate)
        }
        if let end = sessionTargetEndDate {
            defaults.set(end, forKey: Keys.targetEndDate)
        } else {
            defaults.removeObject(forKey: Keys.targetEndDate)
        }
    }

    private func saveRecords() {
        if let data = try? JSONEncoder().encode(records) {
            defaults.set(data, forKey: Keys.records)
        }
    }

    private func saveSettings() {
        if let data = try? JSONEncoder().encode(notificationSettings) {
            defaults.set(data, forKey: Keys.settings)
        }
    }

    private func saveWater() {
        if let data = try? JSONEncoder().encode(waterLog) {
            defaults.set(data, forKey: Keys.waterLog)
        }
    }

    // MARK: - Haptics

    private func hapticLight() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
    }

    private func hapticSuccess() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
    }
}
