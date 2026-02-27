import SwiftUI

struct InsightSheet: View {
    let vm: SimulationViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    emotionalHeader
                    scoreSnapshotSection
                    yearlyImpactSection
                    activityBreakdownSection
                    whatsInYourLungsSection
                    bodyResponseSection
                    delhiContextSection
                    closingSection
                }
                .padding()
                .padding(.bottom, 20)
            }
            .background(Color(.systemBackground))
            .navigationTitle("Your Exposure Story")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: - Header

    private var emotionalHeader: some View {
        VStack(spacing: 10) {
            Text(vm.severity.emoji)
                .font(.system(size: 44))

            Text("If every day were like today")
                .font(.system(size: 20, weight: .bold, design: .serif))
                .multilineTextAlignment(.center)

            Text("here's what a year of breathing Delhi's air would do")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Score Snapshot

    private var scoreSnapshotSection: some View {
        HStack(spacing: 20) {
            VStack(spacing: 4) {
                Text("\(vm.protectionScore)")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(scoreColor(vm.protectionScore).gradient)
                Text("Protection Score")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.tertiary)
                    .textCase(.uppercase)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Circle().fill(vm.severity.color).frame(width: 8, height: 8)
                    Text(vm.severity.headline)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(vm.severity.color)
                }
                Text("Daily dose: \(vm.totalDoseFormatted)")
                    .font(.caption2).foregroundStyle(.secondary)
                Text("\(vm.whoRatioFormatted) WHO limit")
                    .font(.caption2).foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(18)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))

    }

    // MARK: - Yearly impact

    private var yearlyImpactSection: some View {
        VStack(spacing: 18) {
            VStack(spacing: 6) {
                HStack(spacing: 3) {
                    ForEach(0..<min(Int(vm.dailyCigarettes.rounded()), 10), id: \.self) { _ in
                        Image(systemName: "smoke.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.red.opacity(0.5))
                    }
                }
                Text(vm.yearlyCigarettes)
                    .font(.system(size: 52, weight: .black, design: .rounded))
                    .foregroundStyle(.red.gradient)
                Text("cigarettes worth of particles per year")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "heart.slash.fill").foregroundStyle(.purple)
                    Text("~\(vm.yearlyLifeImpact) years")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.purple)
                }
                Text("estimated reduction in life expectancy")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text("Based on Global Burden of Disease study — PM2.5 chronic exposure models")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }

            Divider()

            HStack(spacing: 0) {
                Spacer()
                miniStat(value: String(format: "%.1f", vm.result?.yearlyProjection.totalAnnualDose ?? 0),
                         label: "mg/year")
                Spacer()
                miniStat(value: vm.whoRatioFormatted, label: "× WHO limit", color: vm.severity.color)
                Spacer()
                miniStat(value: vm.totalDoseFormatted, label: "daily dose")
                Spacer()
            }
        }
        .padding(20)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))

    }

    // MARK: - Activity breakdown

    private var activityBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where your dose comes from")
                .font(.system(size: 17, weight: .bold, design: .serif))

            if let result = vm.result {
                let grouped = Dictionary(grouping: result.hourlyBreakdown, by: \.activity)

                ForEach(ActivityType.allCases.filter { grouped[$0] != nil }, id: \.self) { activity in
                    let dose = grouped[activity]!.map(\.dose).reduce(0, +)
                    let fraction = dose / max(result.totalDose, 1)

                    HStack(spacing: 8) {
                        Image(systemName: activity.icon)
                            .foregroundStyle(activity.swiftUIColor)
                            .frame(width: 20)
                        Text(activity.displayName)
                            .font(.caption.weight(.medium))
                            .frame(width: 52, alignment: .leading)
                        GeometryReader { geo in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(activity.swiftUIColor.gradient.opacity(0.35))
                                .frame(width: max(2, geo.size.width * fraction))
                        }
                        .frame(height: 8)
                        Text(String(format: "%.0f µg", dose))
                            .font(.system(size: 10, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 46, alignment: .trailing)
                    }
                    .frame(height: 18)
                }

                if let worst = result.hourlyBreakdown.max(by: { $0.dose < $1.dose }) {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                        Text("Your worst exposure hour: \(formatHour(worst.hour)) (\(worst.activity.displayName))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }
            }
        }
        .padding(18)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))

    }

    // MARK: - What's in your lungs

    private var whatsInYourLungsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("What's in Delhi's PM2.5", systemImage: "allergens")
                .font(.system(size: 17, weight: .bold, design: .serif))

            VStack(alignment: .leading, spacing: 8) {
                compRow(name: "Fine particles", detail: "30× smaller than a hair — pass through lungs into blood",
                        pct: 0.45, color: .red)
                compRow(name: "Black carbon (soot)", detail: "From diesel vehicles, biomass burning, industry",
                        pct: 0.25, color: .gray)
                compRow(name: "Sulfates & nitrates", detail: "Secondary pollutants from coal power & transport",
                        pct: 0.18, color: .yellow)
                compRow(name: "Organic toxics", detail: "PAHs, benzene, formaldehyde from combustion",
                        pct: 0.12, color: .purple)
            }

            Text("These particles don't just stay in your lungs — they enter your blood, reach your heart, brain, and every organ.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))

    }

    private func compRow(name: String, detail: String, pct: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(name).font(.caption.weight(.semibold))
                Spacer()
                Text("\(Int(pct * 100))%").font(.system(size: 10).monospacedDigit()).foregroundStyle(.tertiary)
            }
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 3)
                    .fill(color.opacity(0.25))
                    .frame(width: geo.size.width * pct)
            }
            .frame(height: 4)
            Text(detail).font(.system(size: 10)).foregroundStyle(.tertiary)
        }
    }

    // MARK: - Body response

    private var bodyResponseSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Your Body's Response", systemImage: vm.profile.icon)
                .font(.system(size: 17, weight: .bold, design: .serif))

            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 8) {
                GridRow {
                    Text("Profile").font(.caption).foregroundStyle(.secondary)
                    Text(vm.profile.displayName).font(.caption.weight(.bold))
                }
                GridRow {
                    Text("Breathing rate").font(.caption).foregroundStyle(.secondary)
                    Text("\(vm.profile.breathingMultiplier, specifier: "%.1f")× normal").font(.caption.weight(.semibold))
                }
                GridRow {
                    Text("PM2.5 sensitivity").font(.caption).foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Text("\(vm.profile.sensitivityMultiplier, specifier: "%.1f")×").font(.caption.weight(.semibold))
                        if vm.profile.sensitivityMultiplier > 1.2 {
                            Text("elevated").font(.system(size: 9)).foregroundStyle(.red)
                        }
                    }
                }
                GridRow {
                    Text("Lung clearance").font(.caption).foregroundStyle(.secondary)
                    Text("\(vm.profile.clearanceRate * 100, specifier: "%.0f")% per hour").font(.caption.weight(.semibold))
                }
            }

            Text("These factors multiply your effective dose compared to a healthy adult baseline.")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
        .padding(18)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))

    }

    // MARK: - Delhi context

    private var delhiContextSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Why Is Delhi's Air So Bad?", systemImage: "globe.asia.australia.fill")
                .font(.system(size: 17, weight: .bold, design: .serif))

            VStack(alignment: .leading, spacing: 10) {
                sourceRow(pct: "~30%", label: "Vehicles", detail: "Diesel trucks, 2-wheelers, old buses", icon: "car.2.fill")
                sourceRow(pct: "~25%", label: "Stubble burning", detail: "Punjab & Haryana crop residue fires", icon: "flame.fill")
                sourceRow(pct: "~20%", label: "Industry", detail: "Brick kilns, power plants, factories", icon: "building.2.fill")
                sourceRow(pct: "~10%", label: "Dust", detail: "Construction sites, unpaved roads", icon: "cloud.fill")
                sourceRow(pct: "~15%", label: "Other", detail: "Waste burning, firecrackers, cooking fuel", icon: "sparkles")
            }

            Text("In winter, cold air traps pollutants close to the ground (temperature inversion). Wind speeds drop, and smoke from crop burning in neighboring states drifts into Delhi.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))

    }

    private func sourceRow(pct: String, label: String, detail: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundStyle(.orange)
                .frame(width: 18)
            Text(pct)
                .font(.caption.weight(.bold).monospacedDigit())
                .frame(width: 36, alignment: .trailing)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.caption.weight(.semibold))
                Text(detail).font(.system(size: 9)).foregroundStyle(.tertiary)
            }
            Spacer()
        }
    }

    // MARK: - Closing

    private var closingSection: some View {
        VStack(spacing: 10) {
            Text("You can't change Delhi's air.\nBut you can change what you breathe.")
                .font(.system(size: 15, weight: .medium, design: .serif))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Text("Go back and adjust your routine.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Helpers

    private func miniStat(value: String, label: String, color: Color = .primary) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
        }
    }
}
