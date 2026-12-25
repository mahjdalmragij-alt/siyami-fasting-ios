import SwiftUI

struct TimerView: View {
    @EnvironmentObject private var store: FastingStore
    @EnvironmentObject private var notificationManager: NotificationManager
    @Environment(\.colorScheme) private var colorScheme

    @State private var now = Date()
    @State private var showElapsed = false
    @State private var showPlanPicker = false
    @State private var showStagesSheet = false
    @State private var showEditStartSheet = false
    @State private var showEditEndSheet = false
    @State private var showCustomStartSheet = false
    @State private var showEndFastSheet = false

    @State private var tempStartDate = Date()
    @State private var tempEndDate = Date().addingTimeInterval(16 * 3600)

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    topHeaderBar

                    statusPill

                    progressRingSection

                    windowTimesCard

                    primaryActionButtons

                    if store.phase == .fasting {
                        stageBannerCard
                    }

                    waterTrackerCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .background(AppTheme.background(colorScheme).ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .onReceive(ticker) { date in
            now = date
        }
        .sheet(isPresented: $showPlanPicker) {
            PlanPickerSheet()
        }
        .sheet(isPresented: $showStagesSheet) {
            StagesSheet(elapsedSeconds: store.phase == .fasting ? store.elapsed(at: now) : 0)
        }
        .sheet(isPresented: $showEditStartSheet) {
            editStartDateSheet
        }
        .sheet(isPresented: $showEditEndSheet) {
            editEndDateSheet
        }
        .sheet(isPresented: $showCustomStartSheet) {
            customStartWindowSheet
        }
        .sheet(isPresented: $showEndFastSheet) {
            endFastConfirmationSheet
        }
    }

    // MARK: - Top Header

    private var topHeaderBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("صيامي")
                    .font(.title2.weight(.bold))
                    .foregroundColor(AppTheme.primaryText(colorScheme))
                Text(FastingFormatters.shortDate(now))
                    .font(.caption)
                    .foregroundColor(AppTheme.secondaryText(colorScheme))
            }

            Spacer()

            Button {
                showPlanPicker = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.caption.weight(.bold))
                    Text(store.selectedPlan.title)
                        .font(.subheadline.weight(.bold))
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                }
                .foregroundColor(store.phase == .eating ? AppTheme.emerald : AppTheme.amber)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    (store.phase == .eating ? AppTheme.emerald : AppTheme.amber)
                        .opacity(0.14)
                )
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Status Pill

    private var statusPill: some View {
        let icon: String
        let text: String
        let tint: Color

        switch store.phase {
        case .idle:
            icon = "moon.stars.fill"
            text = "جاهز لبدء الصيام • \(store.selectedPlan.subtitle)"
            tint = AppTheme.indigo
        case .fasting:
            if store.hasReachedGoal(at: now) {
                icon = "checkmark.seal.fill"
                text = "اكتمل هدف الصيام! يمكنك الإفطار الآن 🎉"
                tint = AppTheme.emerald
            } else {
                icon = "flame.fill"
                text = "أنت الآن في فترة الصيام"
                tint = AppTheme.amber
            }
        case .eating:
            if store.hasReachedGoal(at: now) {
                icon = "bell.badge.fill"
                text = "انتهت فترة الأكل — حان وقت الصيام!"
                tint = AppTheme.amber
            } else {
                icon = "fork.knife"
                text = "أنت الآن في فترة الأكل"
                tint = AppTheme.emerald
            }
        }

        return HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(tint)
            Text(text)
                .font(.footnote.weight(.semibold))
                .foregroundColor(AppTheme.primaryText(colorScheme))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(AppTheme.cardBackground(colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Circular Progress Ring

    private var progressRingSection: some View {
        let progress = store.phase == .idle ? 0.0 : store.progress(at: now)
        let elapsed = store.elapsed(at: now)
        let remaining = store.remaining(at: now)
        let goalReached = store.hasReachedGoal(at: now)
        let pct = Int((progress * 100).rounded())

        let primaryTime: String
        let label: String
        let secondaryLabel: String

        switch store.phase {
        case .idle:
            primaryTime = FastingFormatters.hms(store.selectedPlan.fastingDuration)
            label = "مدة الصيام المستهدفة"
            secondaryLabel = "اضغط ابدأ الصيام للتشغيل"
        case .fasting:
            if goalReached {
                primaryTime = FastingFormatters.hms(elapsed)
                label = "إجمالي مدة صيامك"
                secondaryLabel = "تجاوزت الهدف بـ \(FastingFormatters.hoursMinutesArabic(elapsed - store.totalTargetDuration()))"
            } else if showElapsed {
                primaryTime = FastingFormatters.hms(elapsed)
                label = "الوقت المنقضي (اضغط للتبديل)"
                secondaryLabel = "المتبقي: \(FastingFormatters.hms(remaining))"
            } else {
                primaryTime = FastingFormatters.hms(remaining)
                label = "الوقت المتبقي للإفطار"
                secondaryLabel = "مضى: \(FastingFormatters.hms(elapsed)) • اضغط للتبديل"
            }
        case .eating:
            if goalReached {
                primaryTime = "00:00:00"
                label = "انتهت فترة الأكل"
                secondaryLabel = "ابدأ جولتك الجديدة من الصيام"
            } else if showElapsed {
                primaryTime = FastingFormatters.hms(elapsed)
                label = "مضى من فترة الأكل"
                secondaryLabel = "المتبقي: \(FastingFormatters.hms(remaining))"
            } else {
                primaryTime = FastingFormatters.hms(remaining)
                label = "المتبقي على الصيام القادم"
                secondaryLabel = "مضى: \(FastingFormatters.hms(elapsed))"
            }
        }

        let currentStage = store.phase == .fasting ? FastingStage.stage(forElapsedSeconds: elapsed) : nil

        return CircularProgressView(
            progress: progress,
            primaryTimeText: primaryTime,
            subtitleLabel: label,
            secondaryTimeLabel: secondaryLabel,
            percentText: "\(pct)%",
            isFasting: store.phase == .fasting,
            isEating: store.phase == .eating,
            goalReached: goalReached,
            stage: currentStage,
            onTapCenter: {
                if store.phase != .idle {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showElapsed.toggle()
                    }
                }
            },
            onTapStage: {
                showStagesSheet = true
            }
        )
    }

    // MARK: - Window Times Card ("من كذا إلى كذا")

    private var windowTimesCard: some View {
        let previewStart = store.sessionStartDate ?? now
        let previewEnd: Date = {
            if let end = store.sessionTargetEndDate { return end }
            return now.addingTimeInterval(store.selectedPlan.fastingDuration)
        }()

        let startTitle: String
        let endTitle: String
        switch store.phase {
        case .idle:
            startTitle = "البداية (لو بدأت الآن)"
            endTitle = "الإفطار المتوقع"
        case .fasting:
            startTitle = "بدأ الصيام"
            endTitle = "وقت الإفطار"
        case .eating:
            startTitle = "بدأت فترة الأكل"
            endTitle = "الصيام القادم"
        }

        return HStack(spacing: 12) {
            timeBox(
                title: startTitle,
                date: previewStart,
                icon: "play.circle.fill",
                tint: AppTheme.amber,
                editable: store.phase != .idle
            ) {
                tempStartDate = store.sessionStartDate ?? now
                showEditStartSheet = true
            }

            timeBox(
                title: endTitle,
                date: previewEnd,
                icon: "flag.checkered.circle.fill",
                tint: AppTheme.emerald,
                editable: store.phase == .fasting
            ) {
                tempEndDate = store.sessionTargetEndDate ?? now.addingTimeInterval(store.selectedPlan.fastingDuration)
                showEditEndSheet = true
            }
        }
    }

    private func timeBox(
        title: String,
        date: Date,
        icon: String,
        tint: Color,
        editable: Bool,
        onEdit: @escaping () -> Void
    ) -> some View {
        Button {
            if editable { onEdit() }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.caption)
                        .foregroundColor(tint)
                    Text(title)
                        .font(.caption.weight(.medium))
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                        .lineLimit(1)
                    Spacer()
                    if editable {
                        Image(systemName: "pencil")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(tint)
                    }
                }

                Text(FastingFormatters.relativeDayAndTime(date))
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.primaryText(colorScheme))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.cardBackground(colorScheme))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border(colorScheme), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!editable)
    }

    // MARK: - Primary Action Buttons

    private var primaryActionButtons: some View {
        VStack(spacing: 10) {
            switch store.phase {
            case .idle, .eating:
                Button {
                    store.startFasting(from: Date())
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "flame.fill")
                            .font(.headline)
                        Text("ابدأ الصيام الآن")
                            .font(.headline.weight(.bold))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.fastingGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: AppTheme.amber.opacity(0.32), radius: 12, x: 0, y: 6)
                }

                HStack(spacing: 10) {
                    Button {
                        tempStartDate = Date()
                        tempEndDate = Date().addingTimeInterval(store.selectedPlan.fastingDuration)
                        showCustomStartSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "clock.arrow.circlepath")
                            Text("تحديد من ساعة إلى ساعة")
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(AppTheme.primaryText(colorScheme))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.cardBackground(colorScheme))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(AppTheme.border(colorScheme), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    if store.phase == .eating {
                        Button {
                            store.stopEatingWindow()
                        } label: {
                            Text("إيقاف")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(AppTheme.secondaryText(colorScheme))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(AppTheme.cardBackground(colorScheme))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(AppTheme.border(colorScheme), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }

            case .fasting:
                let reached = store.hasReachedGoal(at: now)
                Button {
                    showEndFastSheet = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: reached ? "checkmark.circle.fill" : "stop.circle.fill")
                            .font(.headline)
                        Text(reached ? "إنهاء الصيام والإفطار 🎉" : "إنهاء الصيام")
                            .font(.headline.weight(.bold))
                    }
                    .foregroundColor(reached ? .black : .white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        reached
                            ? AnyShapeStyle(AppTheme.eatingGradient)
                            : AnyShapeStyle(Color(hex: "EF4444").opacity(0.9))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(
                        color: (reached ? AppTheme.emerald : Color(hex: "EF4444")).opacity(0.28),
                        radius: 10,
                        x: 0,
                        y: 5
                    )
                }
            }
        }
    }

    // MARK: - Current Metabolic Stage Card

    private var stageBannerCard: some View {
        let stage = FastingStage.stage(forElapsedSeconds: store.elapsed(at: now))
        let stageColor = Color(hex: stage.colorHex)

        return Button {
            showStagesSheet = true
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(stageColor.opacity(0.18))
                        .frame(width: 44, height: 44)
                    Image(systemName: stage.icon)
                        .font(.title3)
                        .foregroundColor(stageColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("مرحلة جسمك الآن")
                            .font(.caption)
                            .foregroundColor(AppTheme.secondaryText(colorScheme))
                        Text("(\(stage.rangeText))")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(stageColor)
                    }
                    Text(stage.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(AppTheme.primaryText(colorScheme))
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.left")
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.secondaryText(colorScheme))
            }
            .padding(14)
            .background(AppTheme.cardBackground(colorScheme))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(stageColor.opacity(0.3), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Quick Water Tracker Card

    private var waterTrackerCard: some View {
        let ratio = store.waterLog.goal > 0
            ? min(Double(store.waterLog.cups) / Double(store.waterLog.goal), 1.0)
            : 0.0

        return VStack(spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "drop.fill")
                        .font(.headline)
                        .foregroundColor(AppTheme.sky)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("شرب الماء اليوم")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(AppTheme.primaryText(colorScheme))
                        Text("\(store.waterLog.cups) من \(store.waterLog.goal) أكواب")
                            .font(.caption)
                            .foregroundColor(AppTheme.secondaryText(colorScheme))
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        store.decrementWater()
                    } label: {
                        Image(systemName: "minus")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(AppTheme.primaryText(colorScheme))
                            .frame(width: 34, height: 34)
                            .background(AppTheme.secondaryCard(colorScheme))
                            .clipShape(Circle())
                    }

                    Button {
                        store.incrementWater()
                    } label: {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.black)
                            .frame(width: 34, height: 34)
                            .background(AppTheme.sky)
                            .clipShape(Circle())
                    }
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppTheme.secondaryCard(colorScheme))
                        .frame(height: 8)
                    Capsule()
                        .fill(AppTheme.sky)
                        .frame(width: max(0, geo.size.width * CGFloat(ratio)), height: 8)
                        .animation(.spring(response: 0.35), value: ratio)
                }
            }
            .frame(height: 8)
        }
        .padding(16)
        .background(AppTheme.cardBackground(colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.border(colorScheme), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Sheets

    private var editStartDateSheet: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("عدّل وقت بداية \(store.phase == .fasting ? "الصيام" : "فترة الأكل") إذا بدأت قبل تشغيل المؤقت.")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.secondaryText(colorScheme))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                DatePicker(
                    "وقت البداية",
                    selection: $tempStartDate,
                    in: ...Date(),
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.graphical)
                .padding(.horizontal)

                Button {
                    store.updateSessionStartDate(tempStartDate)
                    showEditStartSheet = false
                } label: {
                    Text("حفظ وقت البداية")
                        .font(.headline.weight(.bold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.fastingGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
            .navigationTitle("تعديل وقت البداية")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { showEditStartSheet = false }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var editEndDateSheet: some View {
        NavigationStack {
            let minEnd = (store.sessionStartDate ?? now).addingTimeInterval(3600)
            let maxEnd = (store.sessionStartDate ?? now).addingTimeInterval(72 * 3600)

            VStack(spacing: 20) {
                Text("اختر وقت انتهاء الصيام (الإفطار) وسنضبط التنبيه تلقائياً على هذا الوقت.")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.secondaryText(colorScheme))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                DatePicker(
                    "وقت الإفطار",
                    selection: $tempEndDate,
                    in: minEnd...maxEnd,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.graphical)
                .padding(.horizontal)

                Button {
                    store.updateSessionTargetEndDate(tempEndDate)
                    showEditEndSheet = false
                } label: {
                    Text("حفظ وقت الإفطار")
                        .font(.headline.weight(.bold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.eatingGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
            .navigationTitle("تعديل وقت الإفطار")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { showEditEndSheet = false }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var customStartWindowSheet: some View {
        NavigationStack {
            Form {
                Section("حدد فترة الصيام (من كذا إلى كذا)") {
                    DatePicker("بداية الصيام", selection: $tempStartDate, displayedComponents: [.date, .hourAndMinute])
                    DatePicker(
                        "نهاية الصيام (الإفطار)",
                        selection: $tempEndDate,
                        in: tempStartDate.addingTimeInterval(3600)...tempStartDate.addingTimeInterval(72 * 3600),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                }

                Section {
                    let duration = max(0, tempEndDate.timeIntervalSince(tempStartDate))
                    HStack {
                        Text("إجمالي مدة الصيام")
                        Spacer()
                        Text(FastingFormatters.hoursMinutesArabic(duration))
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.amber)
                    }
                }

                Section {
                    Button {
                        store.startFasting(from: tempStartDate, customEndDate: tempEndDate)
                        showCustomStartSheet = false
                    } label: {
                        HStack {
                            Spacer()
                            Text("بدء الصيام بهذه الأوقات")
                                .font(.headline.weight(.bold))
                                .foregroundColor(AppTheme.amber)
                            Spacer()
                        }
                    }
                }
            }
            .onChange(of: tempStartDate) { newStart in
                if tempEndDate <= newStart.addingTimeInterval(3600) {
                    tempEndDate = newStart.addingTimeInterval(store.selectedPlan.fastingDuration)
                }
            }
            .navigationTitle("تحديد وقت الصيام")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { showCustomStartSheet = false }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var endFastConfirmationSheet: some View {
        NavigationStack {
            let elapsed = store.elapsed(at: now)
            let reached = store.hasReachedGoal(at: now)

            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill((reached ? AppTheme.emerald : AppTheme.amber).opacity(0.16))
                        .frame(width: 78, height: 78)
                    Image(systemName: reached ? "trophy.fill" : "clock.badge.checkmark")
                        .font(.system(size: 34))
                        .foregroundColor(reached ? AppTheme.emerald : AppTheme.amber)
                }
                .padding(.top, 12)

                Text(reached ? "أحسنت! أتممت هدفك 🎉" : "إنهاء جلسة الصيام")
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.primaryText(colorScheme))

                Text("مدة صيامك الحالية: \(FastingFormatters.hoursMinutesArabic(elapsed))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.secondaryText(colorScheme))

                if let start = store.sessionStartDate {
                    HStack(spacing: 12) {
                        VStack(spacing: 4) {
                            Text("من")
                                .font(.caption)
                                .foregroundColor(AppTheme.secondaryText(colorScheme))
                            Text(FastingFormatters.relativeDayAndTime(start))
                                .font(.footnote.weight(.bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(AppTheme.secondaryCard(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(spacing: 4) {
                            Text("إلى")
                                .font(.caption)
                                .foregroundColor(AppTheme.secondaryText(colorScheme))
                            Text(FastingFormatters.relativeDayAndTime(now))
                                .font(.footnote.weight(.bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(AppTheme.secondaryCard(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.horizontal)
                }

                VStack(spacing: 10) {
                    Button {
                        store.finishFasting(saveToHistory: true, startEatingWindow: true, endDate: now)
                        showEndFastSheet = false
                    } label: {
                        Text("حفظ في السجل وبدء فترة الأكل")
                            .font(.headline.weight(.bold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(AppTheme.eatingGradient)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        store.finishFasting(saveToHistory: true, startEatingWindow: false, endDate: now)
                        showEndFastSheet = false
                    } label: {
                        Text("حفظ في السجل فقط")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.primaryText(colorScheme))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(AppTheme.secondaryCard(colorScheme))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    Button(role: .destructive) {
                        store.finishFasting(saveToHistory: false, startEatingWindow: false, endDate: now)
                        showEndFastSheet = false
                    } label: {
                        Text("إلغاء الجلسة بدون حفظ")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                }
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("إنهاء الصيام")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("تراجع") { showEndFastSheet = false }
                }
            }
        }
        .presentationDetents([.medium])
        .environment(\.layoutDirection, .rightToLeft)
    }
}
