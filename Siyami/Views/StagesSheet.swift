import SwiftUI

struct StagesSheet: View {
    let elapsedSeconds: TimeInterval

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private var elapsedHours: Double {
        elapsedSeconds / 3600.0
    }

    private var currentStage: FastingStage {
        FastingStage.stage(forElapsedSeconds: elapsedSeconds)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Text("تعرّف على ما يحدث داخل جسمك مع تقدم ساعات الصيام المتقطع:")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.secondaryText(colorScheme))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)

                    ForEach(FastingStage.allStages) { stage in
                        stageRow(stage)
                    }
                }
                .padding(16)
            }
            .background(AppTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("مراحل الصيام في الجسم")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { dismiss() }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func stageRow(_ stage: FastingStage) -> some View {
        let isCurrent = stage.id == currentStage.id && elapsedSeconds > 0
        let isPassed = elapsedHours >= (stage.endHour ?? 999)
        let tint = Color(hex: stage.colorHex)

        return HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(tint.opacity(isCurrent ? 0.25 : 0.14))
                    .frame(width: 46, height: 46)
                Image(systemName: isPassed ? "checkmark" : stage.icon)
                    .font(.headline.weight(.bold))
                    .foregroundColor(tint)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(stage.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(AppTheme.primaryText(colorScheme))
                    Spacer()
                    Text(stage.rangeText)
                        .font(.caption.weight(.bold))
                        .foregroundColor(tint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(tint.opacity(0.14))
                        .clipShape(Capsule())
                }

                Text(stage.summary)
                    .font(.caption)
                    .foregroundColor(AppTheme.secondaryText(colorScheme))
                    .fixedSize(horizontal: false, vertical: true)

                if isCurrent {
                    Text("● أنت في هذه المرحلة حالياً")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(tint)
                        .padding(.top, 2)
                }
            }
        }
        .padding(14)
        .background(AppTheme.cardBackground(colorScheme))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isCurrent ? tint : AppTheme.border(colorScheme), lineWidth: isCurrent ? 2 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
