import SwiftUI

struct PlanPickerSheet: View {
    @EnvironmentObject private var store: FastingStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @State private var customHours: Double = 16

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(FastingPlan.presets) { plan in
                        planCard(plan)
                    }

                    customPlanCard
                }
                .padding(16)
            }
            .background(AppTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("اختر نظام الصيام")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
            .onAppear {
                customHours = max(1, min(48, store.selectedPlan.fastingHours))
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func planCard(_ plan: FastingPlan) -> some View {
        let isSelected = store.selectedPlan.planID == plan.planID

        return Button {
            store.selectPlan(plan)
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(plan.title)
                        .font(.title3.weight(.bold))
                        .foregroundColor(AppTheme.primaryText(colorScheme))

                    Text(plan.badge)
                        .font(.caption.weight(.bold))
                        .foregroundColor(isSelected ? .black : AppTheme.amber)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(isSelected ? AppTheme.amber : AppTheme.amber.opacity(0.15))
                        .clipShape(Capsule())

                    Spacer()

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(AppTheme.amber)
                    }
                }

                Text(plan.subtitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.amber)

                Text(plan.descriptionText)
                    .font(.caption)
                    .foregroundColor(AppTheme.secondaryText(colorScheme))
                    .multilineTextAlignment(.leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.cardBackground(colorScheme))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? AppTheme.amber : AppTheme.border(colorScheme), lineWidth: isSelected ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var customPlanCard: some View {
        let isSelected = store.selectedPlan.planID == .custom

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("نظام مخصص")
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.primaryText(colorScheme))
                Spacer()
                Text("\(Int(customHours)) ساعة صيام")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.amber)
            }

            Slider(value: $customHours, in: 1...48, step: 1)
                .tint(AppTheme.amber)

            HStack {
                Text("1 ساعة")
                    .font(.caption2)
                    .foregroundColor(AppTheme.secondaryText(colorScheme))
                Spacer()
                let eating = customHours < 24 ? Int(max(1, 24 - customHours)) : 8
                Text("فترة الأكل: \(eating) ساعات")
                    .font(.caption.weight(.medium))
                    .foregroundColor(AppTheme.emerald)
                Spacer()
                Text("48 ساعة")
                    .font(.caption2)
                    .foregroundColor(AppTheme.secondaryText(colorScheme))
            }

            Button {
                store.selectPlan(FastingPlan.custom(fastingHours: customHours))
                dismiss()
            } label: {
                Text("اعتماد \(Int(customHours)) ساعة صيام")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(AppTheme.fastingGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground(colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isSelected ? AppTheme.amber : AppTheme.border(colorScheme), lineWidth: isSelected ? 2 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
