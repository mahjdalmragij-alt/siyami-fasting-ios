import SwiftUI

struct CircularProgressView: View {
    let progress: Double
    let primaryTimeText: String
    let subtitleLabel: String
    let secondaryTimeLabel: String
    let percentText: String
    let isFasting: Bool
    let isEating: Bool
    let goalReached: Bool
    let stage: FastingStage?
    let onTapCenter: () -> Void
    let onTapStage: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var activeColor: Color {
        if goalReached && isFasting { return AppTheme.emerald }
        if isEating { return AppTheme.emerald }
        return AppTheme.amber
    }

    private var ringGradient: AngularGradient {
        if isEating || (goalReached && isFasting) {
            return AngularGradient(
                gradient: Gradient(colors: [AppTheme.emeraldDeep, AppTheme.emerald, AppTheme.emeraldBright, AppTheme.emeraldDeep]),
                center: .center,
                startAngle: .degrees(0),
                endAngle: .degrees(360)
            )
        } else {
            return AngularGradient(
                gradient: Gradient(colors: [AppTheme.amberDeep, AppTheme.amber, AppTheme.amberBright, Color(hex: "FB923C"), AppTheme.amberDeep]),
                center: .center,
                startAngle: .degrees(0),
                endAngle: .degrees(360)
            )
        }
    }

    var body: some View {
        ZStack {
            // Subtle ambient glow
            Circle()
                .fill(activeColor.opacity(colorScheme == .dark ? 0.12 : 0.08))
                .frame(width: 280, height: 280)
                .blur(radius: 28)

            // Track ring
            Circle()
                .stroke(
                    colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.07),
                    style: StrokeStyle(lineWidth: 20, lineCap: .round)
                )
                .frame(width: 254, height: 254)

            // Progress arc
            Circle()
                .trim(from: 0, to: CGFloat(max(0.004, min(progress, 1.0))))
                .stroke(
                    ringGradient,
                    style: StrokeStyle(lineWidth: 20, lineCap: .round)
                )
                .frame(width: 254, height: 254)
                .rotationEffect(.degrees(-90))
                .shadow(color: activeColor.opacity(0.35), radius: 10, x: 0, y: 0)
                .animation(.easeInOut(duration: 0.5), value: progress)

            // Inner card content
            VStack(spacing: 8) {
                Text(subtitleLabel)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.secondaryText(colorScheme))

                Text(primaryTimeText)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(AppTheme.primaryText(colorScheme))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                Text(secondaryTimeLabel)
                    .font(.caption.weight(.medium))
                    .foregroundColor(AppTheme.secondaryText(colorScheme))

                HStack(spacing: 6) {
                    Text(percentText)
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundColor(activeColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(activeColor.opacity(0.16))
                        .clipShape(Capsule())

                    if let stage = stage, isFasting {
                        Button(action: onTapStage) {
                            HStack(spacing: 4) {
                                Image(systemName: stage.icon)
                                    .font(.caption2)
                                Text(stage.shortTitle)
                                    .font(.caption.weight(.semibold))
                            }
                            .foregroundColor(Color(hex: stage.colorHex))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color(hex: stage.colorHex).opacity(0.16))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 24)
            .contentShape(Circle())
            .onTapGesture(perform: onTapCenter)
        }
        .frame(height: 290)
    }
}
