import SwiftUI

/// Clean animated exposure gauge — replaces the buggy Canvas lung view.
/// Shows a ring gauge, percentage, severity, and cigarette equivalent.
struct ExposureGaugeView: View {
    let fillLevel: Double       // 0–1
    let severity: ExposureSeverity
    let dailyCigs: Double
    let whoRatio: String

    @State private var animatedFill: Double = 0

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                // Background ring
                Circle()
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 16)

                // Fill ring — clean gradient, no angular seam
                Circle()
                    .trim(from: 0, to: animatedFill)
                    .stroke(
                        severity.color.gradient,
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                // Center content
                VStack(spacing: 4) {
                    Text(whoRatio)
                        .font(.system(size: 42, weight: .black, design: .rounded))
                        .foregroundStyle(severity.color.gradient)
                        .contentTransition(.numericText())
                        .animation(.smooth(duration: 0.4), value: whoRatio)

                    Text("WHO limit")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(1)

                    // Cigarette equivalent — emotional punch
                    HStack(spacing: 4) {
                        Image(systemName: "smoke.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.red.opacity(0.6))
                            .symbolEffect(.pulse, options: .repeating, value: dailyCigs > 3)
                        Text(cigaretteString(dailyCigs))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }
            }
            .frame(width: 200, height: 200)
            .padding(.vertical, 8)

            // Severity headline
            Text(severity.headline)
                .font(.system(size: 17, weight: .bold, design: .serif))
                .foregroundStyle(severity.color)
                .multilineTextAlignment(.center)

            Text(severity.body)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 20)
        .onAppear {
            withAnimation(.easeOut(duration: 1.2)) {
                animatedFill = min(1, fillLevel)
            }
        }
        .onChange(of: fillLevel) { _, newVal in
            withAnimation(.spring(response: 0.6)) {
                animatedFill = min(1, newVal)
            }
        }
    }
}
