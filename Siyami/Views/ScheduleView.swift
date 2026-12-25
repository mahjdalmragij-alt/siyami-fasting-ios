import SwiftUI
import UserNotifications

struct ScheduleView: View {
    @EnvironmentObject private var store: FastingStore
    @EnvironmentObject private var notificationManager: NotificationManager
    @Environment(\.colorScheme) private var colorScheme

    @State private var testMessage: String?
    @State private var showPlanPicker = false

    private var dailyStartBinding: Binding<Date> {
        Binding<Date>(
            get: {
                var comps = DateComponents()
                comps.hour = store.notificationSettings.dailyStartHour
                comps.minute = store.notificationSettings.dailyStartMinute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                store.notificationSettings.dailyStartHour = comps.hour ?? 20
                store.notificationSettings.dailyStartMinute = comps.minute ?? 0
            }
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    permissionStatusCard

                    dailyScheduleCard

                    sessionNotificationsCard

                    testNotificationCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .background(AppTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("الجدول والتنبيهات")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showPlanPicker) {
                PlanPickerSheet()
            }
        }
        .onAppear {
            notificationManager.refreshStatus()
        }
    }

    // MARK: - Permission Banner

    private var permissionStatusCard: some View {
        let status = notificationManager.authorizationStatus
        let isAuthorized = (status == .authorized || status == .provisional)

        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill((isAuthorized ? AppTheme.emerald : AppTheme.amber).opacity(0.16))
                    .frame(width: 44, height: 44)
                Image(systemName: isAuthorized ? "bell.badge.fill" : "bell.slash.fill")
                    .font(.title3)
                    .foregroundColor(isAuthorized ? AppTheme.emerald : AppTheme.amber)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(isAuthorized ? "التنبيهات مفعّلة" : "التنبيهات غير مفعّلة")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.primaryText(colorScheme))
                Text(
                    isAuthorized
                        ? "ستصلك إشعارات بداية ونهاية الصيام حتى لو كان التطبيق مغلقاً."
                        : "فعّل صلاحية الإشعارات حتى ننبّهك بوقت الإفطار وبداية الصيام."
                )
                .font(.caption)
                .foregroundColor(AppTheme.secondaryText(colorScheme))
            }

            Spacer()

            if !isAuthorized {
                Button {
                    if status == .denied {
                        notificationManager.openSystemSettings()
                    } else {
                        Task {
                            _ = await notificationManager.requestAuthorization()
                            store.syncAllNotifications()
                        }
                    }
                } label: {
                    Text(status == .denied ? "الإعدادات" : "تفعيل")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(AppTheme.amber)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground(colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke((isAuthorized ? AppTheme.emerald : AppTheme.amber).opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Daily Schedule Card

    private var dailyScheduleCard: some View {
        let startStr = FastingFormatters.timeFromComponents(
            hour: store.notificationSettings.dailyStartHour,
            minute: store.notificationSettings.dailyStartMinute
        )
        let endStr = store.dailyScheduleEndTimeText()

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("جدول الصيام اليومي", systemImage: "calendar.badge.clock")
                    .font(.headline.weight(.bold))
                    .foregroundColor(AppTheme.primaryText(colorScheme))
                Spacer()
                Button {
                    showPlanPicker = true
                } label: {
                    Text(store.selectedPlan.title)
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.amber)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppTheme.amber.opacity(0.15))
                        .clipShape(Capsule())
                }
            }

            // Summary visual box
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("بداية الصيام")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                    Text(startStr)
                        .font(.title3.weight(.bold))
                        .foregroundColor(AppTheme.amber)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(AppTheme.secondaryCard(colorScheme))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Image(systemName: "arrow.left")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.secondaryText(colorScheme))

                VStack(alignment: .leading, spacing: 4) {
                    Text("وقت الإفطار")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                    Text(endStr)
                        .font(.title3.weight(.bold))
                        .foregroundColor(AppTheme.emerald)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(AppTheme.secondaryCard(colorScheme))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            // 24-hour visual ratio bar
            VStack(spacing: 6) {
                GeometryReader { geo in
                    let fastFraction = min(max(store.selectedPlan.fastingHours / 24.0, 0.08), 0.96)
                    HStack(spacing: 3) {
                        Capsule()
                            .fill(AppTheme.fastingGradient)
                            .frame(width: geo.size.width * CGFloat(fastFraction))
                        Capsule()
                            .fill(AppTheme.eatingGradient)
                    }
                }
                .frame(height: 10)

                HStack {
                    Text("صيام: \(FastingFormatters.shortHoursText(store.selectedPlan.fastingHours))")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(AppTheme.amber)
                    Spacer()
                    Text("أكل: \(FastingFormatters.shortHoursText(store.selectedPlan.eatingHours))")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(AppTheme.emerald)
                }
            }

            DatePicker(
                "اختر وقت بدء الصيام اليومي",
                selection: dailyStartBinding,
                displayedComponents: .hourAndMinute
            )
            .font(.subheadline.weight(.medium))

            Divider()

            Toggle(isOn: $store.notificationSettings.dailyScheduleEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("تذكير يومي تلقائي")
                        .font(.subheadline.weight(.semibold))
                    Text("ينبّهك يومياً في وقت البداية والإفطار حتى لو ما شغّلت المؤقت")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                }
            }
            .tint(AppTheme.amber)

            if store.notificationSettings.dailyScheduleEnabled {
                VStack(spacing: 10) {
                    Toggle("تنبيه وقت بدء الصيام (\(startStr))", isOn: $store.notificationSettings.dailyNotifyStart)
                        .font(.footnote)
                        .tint(AppTheme.amber)

                    Toggle("تنبيه وقت الإفطار (\(endStr))", isOn: $store.notificationSettings.dailyNotifyEnd)
                        .font(.footnote)
                        .tint(AppTheme.emerald)
                }
                .padding(.top, 2)
            }

            Button {
                store.startFromDailySchedule()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("تشغيل المؤقت حسب هذا الجدول الآن")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(AppTheme.fastingGradient)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground(colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.border(colorScheme), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Session Notifications Card

    private var sessionNotificationsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("تنبيهات المؤقت النشط", systemImage: "bell.and.waves.left.and.right.fill")
                .font(.headline.weight(.bold))
                .foregroundColor(AppTheme.primaryText(colorScheme))

            Toggle(isOn: $store.notificationSettings.notifyFastComplete) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("تنبيه عند انتهاء الصيام")
                        .font(.subheadline.weight(.semibold))
                    Text("إشعار فوري بمجرد وصولك لوقت الإفطار")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                }
            }
            .tint(AppTheme.amber)

            Divider()

            Toggle(isOn: $store.notificationSettings.notifyBeforeFastEnds) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("تنبيه قبل انتهاء الصيام")
                        .font(.subheadline.weight(.semibold))
                    Text("تذكير تحفيزي قبل وقت الإفطار بـ \(store.notificationSettings.minutesBeforeFastEnds) دقيقة")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                }
            }
            .tint(AppTheme.amber)

            if store.notificationSettings.notifyBeforeFastEnds {
                Picker("المدة قبل الإفطار", selection: $store.notificationSettings.minutesBeforeFastEnds) {
                    Text("15 دقيقة").tag(15)
                    Text("30 دقيقة").tag(30)
                    Text("60 دقيقة").tag(60)
                }
                .pickerStyle(.segmented)
            }

            Divider()

            Toggle(isOn: $store.notificationSettings.notifyEatingComplete) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("تنبيه عند انتهاء فترة الأكل")
                        .font(.subheadline.weight(.semibold))
                    Text("ينبّهك لبدء جولة الصيام التالية")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                }
            }
            .tint(AppTheme.emerald)

            Divider()

            Toggle(isOn: $store.notificationSettings.notifyHydration) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("تذكير بشرب الماء أثناء الصيام")
                        .font(.subheadline.weight(.semibold))
                    Text("تنبيه لطيف كل \(store.notificationSettings.hydrationIntervalHours) ساعات لشرب الماء")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                }
            }
            .tint(AppTheme.sky)

            if store.notificationSettings.notifyHydration {
                Picker("تكرار تذكير الماء", selection: $store.notificationSettings.hydrationIntervalHours) {
                    Text("كل ساعتين").tag(2)
                    Text("كل 3 ساعات").tag(3)
                    Text("كل 4 ساعات").tag(4)
                }
                .pickerStyle(.segmented)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground(colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.border(colorScheme), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Test Notification Card

    private var testNotificationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                Task {
                    let ok = await notificationManager.sendTestNotification()
                    withAnimation {
                        testMessage = ok
                            ? "تمت الجدولة! سيصلك تنبيه تجريبي بعد 5 ثوانٍ 🔔"
                            : "يرجى تفعيل صلاحية الإشعارات أولاً من إعدادات الآيفون."
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "paperplane.fill")
                    Text("إرسال تنبيه تجريبي بعد 5 ثوانٍ")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundColor(AppTheme.amber)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.amber.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if let message = testMessage {
                Text(message)
                    .font(.caption.weight(.medium))
                    .foregroundColor(AppTheme.emerald)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground(colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.border(colorScheme), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
