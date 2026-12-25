import Foundation
import UserNotifications
import UIKit

@MainActor
final class NotificationManager: NSObject, ObservableObject {
    static let shared = NotificationManager()

    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()

    private enum Identifier {
        static let fastComplete = "siyami.fast.complete"
        static let fastBeforeEnd = "siyami.fast.before_end"
        static let eatingComplete = "siyami.eating.complete"
        static let hydrationPrefix = "siyami.fast.hydration."
        static let dailyStart = "siyami.daily.start"
        static let dailyEnd = "siyami.daily.end"
        static let test = "siyami.test"
    }

    private override init() {
        super.init()
        center.delegate = self
        refreshStatus()
    }

    func refreshStatus() {
        center.getNotificationSettings { [weak self] settings in
            Task { @MainActor in
                self?.authorizationStatus = settings.authorizationStatus
            }
        }
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            refreshStatus()
            return granted
        } catch {
            refreshStatus()
            return false
        }
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }

    func cancelSessionNotifications() {
        var ids = [
            Identifier.fastComplete,
            Identifier.fastBeforeEnd,
            Identifier.eatingComplete
        ]
        for i in 1...12 {
            ids.append("\(Identifier.hydrationPrefix)\(i)")
        }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func cancelDailyNotifications() {
        center.removePendingNotificationRequests(withIdentifiers: [
            Identifier.dailyStart,
            Identifier.dailyEnd
        ])
    }

    func scheduleFastingNotifications(
        startDate: Date,
        targetEndDate: Date,
        planTitle: String,
        settings: NotificationSettings
    ) {
        cancelSessionNotifications()

        let now = Date()

        // 1. Fast completion notification
        if settings.notifyFastComplete && targetEndDate > now {
            let content = UNMutableNotificationContent()
            content.title = "🎉 اكتمل صيامك بنجاح!"
            content.body = "أتممت هدفك (\(planTitle)) — حان وقت الإفطار الآن، بالعافية عليك!"
            content.sound = .default

            let interval = max(1, targetEndDate.timeIntervalSince(now))
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            let req = UNNotificationRequest(identifier: Identifier.fastComplete, content: content, trigger: trigger)
            center.add(req)
        }

        // 2. Reminder before fast ends
        if settings.notifyBeforeFastEnds {
            let leadSeconds = TimeInterval(max(5, settings.minutesBeforeFastEnds) * 60)
            let reminderDate = targetEndDate.addingTimeInterval(-leadSeconds)
            if reminderDate > now {
                let content = UNMutableNotificationContent()
                content.title = "⏳ اقترب وقت الإفطار"
                content.body = "تبقى \(settings.minutesBeforeFastEnds) دقيقة فقط على انتهاء صيامك. استمر!"
                content.sound = .default

                let interval = max(1, reminderDate.timeIntervalSince(now))
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                let req = UNNotificationRequest(identifier: Identifier.fastBeforeEnd, content: content, trigger: trigger)
                center.add(req)
            }
        }

        // 3. Hydration reminders during fasting
        if settings.notifyHydration {
            let stepSeconds = TimeInterval(max(1, settings.hydrationIntervalHours) * 3600)
            var nextTime = max(startDate, now).addingTimeInterval(stepSeconds)
            var index = 1
            while nextTime < targetEndDate.addingTimeInterval(-900) && index <= 10 {
                let content = UNMutableNotificationContent()
                content.title = "💧 تذكير بشرب الماء"
                content.body = "اشرب كوب ماء للحفاظ على نشاطك وترطيب جسمك أثناء الصيام."
                content.sound = .default

                let interval = max(1, nextTime.timeIntervalSince(now))
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                let req = UNNotificationRequest(
                    identifier: "\(Identifier.hydrationPrefix)\(index)",
                    content: content,
                    trigger: trigger
                )
                center.add(req)

                nextTime = nextTime.addingTimeInterval(stepSeconds)
                index += 1
            }
        }
    }

    func scheduleEatingWindowNotification(
        eatingEndDate: Date,
        settings: NotificationSettings
    ) {
        cancelSessionNotifications()

        let now = Date()
        guard settings.notifyEatingComplete && eatingEndDate > now else { return }

        let content = UNMutableNotificationContent()
        content.title = "🌙 حان وقت بدء الصيام"
        content.body = "انتهت فترة الأكل الآن. افتح التطبيق وابدأ جولتك الجديدة من الصيام!"
        content.sound = .default

        let interval = max(1, eatingEndDate.timeIntervalSince(now))
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let req = UNNotificationRequest(identifier: Identifier.eatingComplete, content: content, trigger: trigger)
        center.add(req)
    }

    func rescheduleDailyNotifications(
        settings: NotificationSettings,
        plan: FastingPlan
    ) {
        cancelDailyNotifications()
        guard settings.dailyScheduleEnabled else { return }

        // Daily start reminder
        if settings.dailyNotifyStart {
            var comps = DateComponents()
            comps.hour = settings.dailyStartHour
            comps.minute = settings.dailyStartMinute

            let content = UNMutableNotificationContent()
            content.title = "🌙 موعد بدء صيامك اليومي"
            content.body = "حان وقت البدء حسب جدولك اليومي (\(plan.title)). ابدأ المؤقت الآن!"
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let req = UNNotificationRequest(identifier: Identifier.dailyStart, content: content, trigger: trigger)
            center.add(req)
        }

        // Daily end reminder
        if settings.dailyNotifyEnd {
            let totalStartMinutes = settings.dailyStartHour * 60 + settings.dailyStartMinute
            let fastingMinutes = Int((plan.fastingHours * 60).rounded())
            let totalEndMinutes = (totalStartMinutes + fastingMinutes) % (24 * 60)

            var comps = DateComponents()
            comps.hour = totalEndMinutes / 60
            comps.minute = totalEndMinutes % 60

            let content = UNMutableNotificationContent()
            content.title = "☀️ موعد إفطارك حسب الجدول"
            content.body = "وصلت لنهاية فترة الصيام اليومية. بالعافية!"
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let req = UNNotificationRequest(identifier: Identifier.dailyEnd, content: content, trigger: trigger)
            center.add(req)
        }
    }

    func sendTestNotification() async -> Bool {
        if authorizationStatus == .notDetermined {
            let granted = await requestAuthorization()
            if !granted { return false }
        } else if authorizationStatus == .denied {
            return false
        }

        let content = UNMutableNotificationContent()
        content.title = "✅ التنبيهات تعمل بنجاح!"
        content.body = "ستصلك تنبيهات تطبيق صيامي في موعد بداية ونهاية الصيام بدقة."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let req = UNNotificationRequest(identifier: Identifier.test, content: content, trigger: trigger)
        do {
            try await center.add(req)
            return true
        } catch {
            return false
        }
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }
}
