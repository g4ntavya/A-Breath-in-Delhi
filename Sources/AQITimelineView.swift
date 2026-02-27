import SwiftUI

/// 24-hour AQI curve with educational context about Delhi's pollution pattern.
struct AQITimelineView: View {
    let vm: SimulationViewModel

    private let curveHeight: CGFloat = 160
    @State private var curveReveal: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Delhi's Pollution Cycle")
                        .font(.system(size: 17, weight: .bold, design: .serif))
                    Text("PM2.5 levels across a typical winter day")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                // Mini legend
                HStack(spacing: 10) {
                    HStack(spacing: 3) {
                        Circle().fill(.orange).frame(width: 6, height: 6)
                        Text("PM2.5").font(.system(size: 8)).foregroundStyle(.secondary)
                    }
                    HStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 1).fill(.green).frame(width: 10, height: 2)
                        Text("WHO").font(.system(size: 8)).foregroundStyle(.secondary)
                    }
                }
            }

            // Graph area
            ZStack(alignment: .topLeading) {
                Canvas { ctx, size in
                    drawCurve(ctx: ctx, size: size)
                }
                .frame(height: curveHeight)
                .accessibilityLabel("AQI curve showing peaks at 8 AM and 7 PM")
            }
            .padding(.vertical, 4)
            .onAppear {
                withAnimation(.easeOut(duration: 1.5).delay(0.3)) {
                    curveReveal = 1
                }
            }

            // Hour labels
            HStack {
                ForEach(["12 AM", "6 AM", "12 PM", "6 PM", "11 PM"], id: \.self) { label in
                    if label != "12 AM" { Spacer() }
                    Text(label)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.tertiary)
                }
            }

            // Stats row
            statsRow

            // Educational context
            VStack(alignment: .leading, spacing: 8) {
                factRow(icon: "sunrise.fill", color: .orange,
                        text: "Morning spike (7–9 AM): trapped emissions + cold air inversions")
                factRow(icon: "sunset.fill", color: .red,
                        text: "Evening peak (6–8 PM): rush hour + stubble burning smoke settling")
                factRow(icon: "wind", color: .green,
                        text: "Safest window: 1–4 PM when mixing height is highest")
            }
        }
    }

    // MARK: - Curve

    private func drawCurve(ctx: GraphicsContext, size: CGSize) {
        let maxPM = vm.curve.hourly.map(\.pm25).max() ?? 400
        let pts: [CGPoint] = vm.curve.hourly.map { dp in
            CGPoint(
                x: (CGFloat(dp.hour) / 23.0) * size.width,
                y: size.height - (CGFloat(dp.pm25 / maxPM) * size.height * 0.88) - 6
            )
        }

        // Subtle horizontal grid lines at 100, 200, 300
        for level in [100.0, 200.0, 300.0] {
            let y = size.height - (CGFloat(level / maxPM) * size.height * 0.88) - 6
            ctx.stroke(
                Path { p in
                    p.move(to: CGPoint(x: 0, y: y))
                    p.addLine(to: CGPoint(x: size.width, y: y))
                },
                with: .color(.primary.opacity(0.04)),
                style: StrokeStyle(lineWidth: 0.5, dash: [4, 4])
            )
            ctx.draw(
                Text("\(Int(level))").font(.system(size: 7)).foregroundStyle(.quaternary),
                at: CGPoint(x: size.width - 12, y: y - 6)
            )
        }

        // Smooth curve path builder
        func curvePath() -> Path {
            var p = Path()
            p.move(to: pts[0])
            for i in 1..<pts.count {
                let c1 = CGPoint(x: (pts[i-1].x + pts[i].x) / 2, y: pts[i-1].y)
                let c2 = CGPoint(x: (pts[i-1].x + pts[i].x) / 2, y: pts[i].y)
                p.addCurve(to: pts[i], control1: c1, control2: c2)
            }
            return p
        }

        // Area fill — multi-stop gradient
        var area = Path()
        area.move(to: CGPoint(x: 0, y: size.height))
        area.addLine(to: pts[0])
        for i in 1..<pts.count {
            let c1 = CGPoint(x: (pts[i-1].x + pts[i].x) / 2, y: pts[i-1].y)
            let c2 = CGPoint(x: (pts[i-1].x + pts[i].x) / 2, y: pts[i].y)
            area.addCurve(to: pts[i], control1: c1, control2: c2)
        }
        area.addLine(to: CGPoint(x: size.width, y: size.height))
        area.closeSubpath()

        ctx.fill(area, with: .linearGradient(
            Gradient(stops: [
                .init(color: Color.red.opacity(0.25), location: 0),
                .init(color: Color.orange.opacity(0.15), location: 0.3),
                .init(color: Color.yellow.opacity(0.06), location: 0.6),
                .init(color: Color.clear, location: 1.0)
            ]),
            startPoint: .init(x: 0, y: 0), endPoint: .init(x: 0, y: size.height)))

        let line = curvePath()

        // Glow effect — wide blurred stroke underneath
        ctx.stroke(line, with: .color(.orange.opacity(0.25)),
                   style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))

        // Crisp curve stroke
        ctx.stroke(line, with: .color(.orange),
                   style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

        // WHO line
        let whoY = size.height - (CGFloat(vm.curve.who_24h_guideline / maxPM) * size.height * 0.88) - 6
        ctx.stroke(
            Path { p in
                p.move(to: CGPoint(x: 0, y: whoY))
                p.addLine(to: CGPoint(x: size.width, y: whoY))
            },
            with: .color(.green.opacity(0.5)),
            style: StrokeStyle(lineWidth: 1, dash: [6, 4])
        )
        ctx.draw(
            Text("WHO safe: 15 µg/m³").font(.system(size: 8, weight: .semibold)).foregroundStyle(.green.opacity(0.8)),
            at: CGPoint(x: 60, y: whoY - 8)
        )

        // Lowest point marker
        if let low = vm.curve.hourly.min(by: { $0.pm25 < $1.pm25 }) {
            let pt = pts[low.hour]
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 5, y: pt.y - 5, width: 10, height: 10)),
                     with: .color(.green.opacity(0.15)))
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 3, y: pt.y - 3, width: 6, height: 6)),
                     with: .color(.green))
        }

        // Peak marker with glow halo
        if let peak = vm.curve.hourly.max(by: { $0.pm25 < $1.pm25 }) {
            let pt = pts[peak.hour]
            // Outer glow
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 10, y: pt.y - 10, width: 20, height: 20)),
                     with: .color(.red.opacity(0.15)))
            // Mid ring
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 6, y: pt.y - 6, width: 12, height: 12)),
                     with: .color(.red.opacity(0.5)))
            // Core dot
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 3, y: pt.y - 3, width: 6, height: 6)),
                     with: .color(.white))
            // Label
            ctx.draw(
                Text("\(Int(peak.pm25))").font(.system(size: 10, weight: .black, design: .rounded)).foregroundStyle(.red),
                at: CGPoint(x: pt.x, y: pt.y - 16)
            )
        }
    }

    // MARK: - Stats

    private var statsRow: some View {
        HStack(spacing: 0) {
            if let peak = vm.curve.hourly.max(by: { $0.pm25 < $1.pm25 }) {
                statCell(label: "PEAK", value: "\(Int(peak.pm25))", unit: "µg/m³",
                         sub: formatHour(Double(peak.hour)), color: .red)
            }
            Spacer()
            if let low = vm.curve.hourly.min(by: { $0.pm25 < $1.pm25 }) {
                statCell(label: "LOWEST", value: "\(Int(low.pm25))", unit: "µg/m³",
                         sub: formatHour(Double(low.hour)), color: .green)
            }
            Spacer()
            statCell(label: "AVERAGE", value: "\(Int(vm.avgDelhiPM25))", unit: "µg/m³",
                     sub: "\(Int(vm.avgDelhiPM25 / 15))× WHO", color: .orange)
        }
    }

    private func statCell(label: String, value: String, unit: String, sub: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.tertiary)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
            Text(sub)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
    }

    private func factRow(icon: String, color: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundStyle(color)
                .frame(width: 16)
            Text(text)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
