import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: FastingStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var showManualAddSheet = false
    @State private var manualStart = Date().addingTimeInterval(-16 * 3600)
    @State private var manualEnd = Date()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    statsGrid

                    weeklyChartCard

                    recordsListCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .background(AppTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("سجلي وإحصائياتي")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        manualEnd = Date()
                        manualStart = Date().addingTimeInterval(-store.selectedPlan.fastingDuration)
                        showManualAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundColor(AppTheme.amber)
                    }
                }
            }
            .sheet(isPresented: $showManualAddSheet) {
                manualAddSheet
            }
        }
    }

    // MARK: - Stats Grid

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            statTile(
                title: "السلسلة الحالية",
                value: "\(store.currentStreak) يوم",
                icon: "flame.fill",
                tint: AppTheme.amber
            )
            statTile(
                title: "جلسات مكتملة",
                value: "\(store.completedRecordsCount)",
                icon: "checkmark.seal.fill",
                tint: AppTheme.emerald
            )
            statTile(
                title: "إجمالي الساعات",
                value: String(format: "%.1f س", store.totalFastingHours),
                icon: "clock.fill",
                tint: AppTheme.sky
            )
            statTile(
                title: "أطول صيام",
                value: store.longestFastDuration > 0
                    ? FastingFormatters.hoursMinutesArabic(store.longestFastDuration)
                    : "—",
                icon: "trophy.fill",
                tint: AppTheme.indigo
            )
        }
    }

    private func statTile(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(tint)
                Spacer()
            }

            Text(value)
                .font(.title3.weight(.bold))
                .foregroundColor(AppTheme.primaryText(colorScheme))
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.secondaryText(colorScheme))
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

    // MARK: - Weekly Chart Card

    private var weeklyChartCard: some View {
        let days = store.last7DaysSummary
        let targetHours = store.selectedPlan.fastingHours
        let maxHours = max(targetHours, days.map { $0.hours }.max() ?? 16, 12)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("آخر 7 أيام")
                    .font(.headline.weight(.bold))
                    .foregroundColor(AppTheme.primaryText(colorScheme))
                Spacer()
                Text("الهدف: \(Int(targetHours)) ساعة")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.amber)
            }

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(days.indices, id: \.self) { idx in
                    let item = days[idx]
                    let ratio = min(item.hours / maxHours, 1.0)
                    let reached = item.hours >= targetHours * 0.95

                    VStack(spacing: 6) {
                        Text(item.hours > 0 ? String(format: "%.0f", item.hours) : "")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(reached ? AppTheme.emerald : AppTheme.secondaryText(colorScheme))
                            .frame(height: 14)

                        ZStack(alignment: .bottom) {
                            Capsule()
                                .fill(AppTheme.secondaryCard(colorScheme))
                                .frame(width: 24, height: 110)

                            if item.hours > 0 {
                                Capsule()
                                    .fill(reached ? AppTheme.eatingGradient : AppTheme.fastingGradient)
                                    .frame(width: 24, height: max(12, CGFloat(ratio) * 110))
                            }
                        }

                        Text(FastingFormatters.weekdayShort(item.date))
                            .font(.caption2)
                            .foregroundColor(AppTheme.secondaryText(colorScheme))
                    }
                    .frame(maxWidth: .infinity)
                }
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

    // MARK: - Records List

    private var recordsListCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("جلسات الصيام السابقة")
                    .font(.headline.weight(.bold))
                    .foregroundColor(AppTheme.primaryText(colorScheme))
                Spacer()
                if !store.records.isEmpty {
                    Text("\(store.records.count) جلسة")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                }
            }

            if store.records.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "clock.badge.questionmark")
                        .font(.system(size: 36))
                        .foregroundColor(AppTheme.secondaryText(colorScheme).opacity(0.6))
                    Text("لا يوجد سجل صيام حتى الآن")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.primaryText(colorScheme))
                    Text("ابدأ أول جلسة صيام من تبويب المؤقت، أو أضف جلسة سابقة من علامة + بالأعلى.")
                        .font(.caption)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
            } else {
                ForEach(store.records) { record in
                    recordRow(record)
                }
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

    private func recordRow(_ record: FastingRecord) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill((record.reachedGoal ? AppTheme.emerald : AppTheme.amber).opacity(0.15))
                    .frame(width: 42, height: 42)
                Image(systemName: record.reachedGoal ? "checkmark.circle.fill" : "clock.fill")
                    .font(.headline)
                    .foregroundColor(record.reachedGoal ? AppTheme.emerald : AppTheme.amber)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(FastingFormatters.hoursMinutesArabic(record.actualDuration))
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(AppTheme.primaryText(colorScheme))

                    Text(record.planTitle)
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.amber)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(AppTheme.amber.opacity(0.14))
                        .clipShape(Capsule())
                }

                Text("من \(FastingFormatters.clockTime(record.startDate)) إلى \(FastingFormatters.clockTime(record.endDate))")
                    .font(.caption)
                    .foregroundColor(AppTheme.secondaryText(colorScheme))

                Text(FastingFormatters.shortDate(record.endDate))
                    .font(.caption2)
                    .foregroundColor(AppTheme.secondaryText(colorScheme).opacity(0.8))
            }

            Spacer()

            Button(role: .destructive) {
                withAnimation {
                    store.deleteRecord(record)
                }
            } label: {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundColor(AppTheme.rose.opacity(0.85))
                    .padding(8)
                    .background(AppTheme.rose.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(AppTheme.secondaryCard(colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Manual Add Sheet

    private var manualAddSheet: some View {
        NavigationStack {
            let nowDate = Date()
            let maxStart = nowDate.addingTimeInterval(-600)
            let minEnd = manualStart.addingTimeInterval(600)
            let maxEnd = max(nowDate, minEnd)

            Form {
                Section("تفاصيل الجلسة السابقة") {
                    DatePicker("بداية الصيام", selection: $manualStart, in: ...maxStart)
                    DatePicker("نهاية الصيام", selection: $manualEnd, in: minEnd...maxEnd)
                }
                .onChange(of: manualStart) { newStart in
                    if manualEnd < newStart.addingTimeInterval(600) {
                        manualEnd = min(Date(), newStart.addingTimeInterval(3600))
                    }
                }

                Section {
                    HStack {
                        Text("المدة المحسوبة")
                        Spacer()
                        Text(FastingFormatters.hoursMinutesArabic(max(0, manualEnd.timeIntervalSince(manualStart))))
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.amber)
                    }
                }

                Section {
                    Button {
                        store.addManualRecord(startDate: manualStart, endDate: manualEnd, plan: store.selectedPlan)
                        showManualAddSheet = false
                    } label: {
                        HStack {
                            Spacer()
                            Text("حفظ الجلسة في السجل")
                                .font(.headline.weight(.bold))
                                .foregroundColor(AppTheme.amber)
                            Spacer()
                        }
                    }
                    .disabled(manualEnd <= manualStart)
                }
            }
            .navigationTitle("إضافة صيام يدوياً")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { showManualAddSheet = false }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
