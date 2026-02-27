import SwiftUI

struct MainSimulationView: View {
    @Bindable var vm: SimulationViewModel
    @State private var showProfilePicker = false
    @State private var showTipsSheet = false
    @State private var breathePhase: Double = 0
    @State private var headerRingFill: Double = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            // Living atmospheric background
            atmosphericBackground.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 20) {
                    Spacer(minLength: 52)
                    headlineSection
                    aqiSparkline
                    activityRow
                    dailyCostCard
                    outcomeSection
                    protectionSection
                    grapSection
                    learnMoreSection
                    Spacer(minLength: vm.selectedBlock != nil ? 340 : 60)
                }
                .padding(.horizontal)
            }

            // Contextual floating glass sheet
            if let block = vm.selectedBlock {
                contextSheet(block)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .overlay(alignment: .top) {
            stickyHeader
                .padding(.top, 4)
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: vm.selectedBlockID)
        .sheet(isPresented: $vm.showInsightSheet) { InsightSheet(vm: vm) }
        .sheet(isPresented: $showProfilePicker) { profilePicker }
        .sheet(isPresented: $showTipsSheet) { tipsSheet }
        .fullScreenCover(isPresented: $vm.showGRAPSplash) { GRAPSplashView(vm: vm) }
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                breathePhase = 1
            }
            withAnimation(.easeOut(duration: 1)) {
                headerRingFill = min(1, vm.lungFillLevel)
            }
        }
        .onChange(of: vm.lungFillLevel) { _, v in
            withAnimation(.spring(response: 0.6)) { headerRingFill = min(1, v) }
        }
    }

    // MARK: - Atmospheric Background

    private var atmosphericBackground: some View {
        ZStack {
            Color(.systemBackground)
            LinearGradient(
                colors: vm.severity.gradientColors,
                startPoint: .top, endPoint: .bottom
            )
            .opacity(0.7 + breathePhase * 0.12 * vm.breathingIntensity)
        }
    }

    // MARK: - Header

    private var stickyHeader: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 3)
                Circle().trim(from: 0, to: headerRingFill)
                    .stroke(vm.severity.color.gradient,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 24, height: 24)

            HStack(spacing: 2) {
                Text(vm.whoRatioFormatted)
                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(vm.severity.color)
                    .contentTransition(.numericText())
                Text("WHO")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 2) {
                Text("\(vm.protectionScore)")
                    .font(.system(size: 13, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(scoreColor(vm.protectionScore))
                    .contentTransition(.numericText())
                Text("/100")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showProfilePicker = true
            } label: {
                Image(systemName: vm.profile.icon)
                    .font(.system(size: 10))
                    .foregroundStyle(.orange)
                    .padding(5)
                    .background(Color.orange.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 20)
    }

    // MARK: - Headline (emotional core)

    private var headlineSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(vm.timeOfDayGreeting)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(.tertiary)

            Text(vm.headline)
                .font(.system(size: 28, weight: .bold, design: .serif))
                .contentTransition(.interpolate)
                .animation(.easeInOut(duration: 0.25), value: vm.selectedBlockID)
                .animation(.easeInOut(duration: 0.25), value: vm.maskType)
                .animation(.easeInOut(duration: 0.25), value: vm.transportMode)
                .animation(.easeInOut(duration: 0.25), value: vm.hasPurifier)
                .fixedSize(horizontal: false, vertical: true)

            if let block = vm.selectedBlock {
                HStack(spacing: 6) {
                    Text("\(fmtHr(Int(block.startHour)))–\(fmtHr(Int(block.endHour)))")
                    if let grap = vm.grapLabel(at: block.startHour + block.duration / 2) {
                        Text("·")
                        Text(grap).foregroundStyle(.red)
                    }
                }
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .transition(.opacity)
            }

            Text(vm.insightSentence)
                .font(.system(size: 13, weight: .medium, design: .serif))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.interpolate)
                .animation(.easeInOut(duration: 0.3), value: vm.selectedBlockID)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    // MARK: - AQI Sparkline

    private var aqiSparkline: some View {
        VStack(spacing: 4) {
            Canvas { context, size in
                let maxPM: Double = 400
                let cH = Double(size.height)
                let w = Double(size.width)
                let bi = vm.breathingIntensity

                // Safe window glows
                for window in vm.safeWindows {
                    let x1 = (window.start / 24) * w
                    let x2 = (window.end / 24) * w
                    context.fill(
                        Path(roundedRect: CGRect(x: x1, y: 0, width: x2 - x1, height: cH), cornerRadius: 4),
                        with: .color(.green.opacity(0.06 + breathePhase * 0.03))
                    )
                }

                // GRAP zone tints
                let slices = 96
                let sliceW = w / Double(slices)
                for i in 0..<slices {
                    let hour = Double(i) * 24.0 / Double(slices)
                    let pm = ExposureEngine.pm25(at: hour, curve: vm.curve)
                    let aqi = pm * 1.5
                    if aqi > 200 {
                        let x = (hour / 24) * w
                        let o: Double = aqi > 450 ? 0.10 : aqi > 400 ? 0.07 : aqi > 300 ? 0.04 : 0.02
                        context.fill(
                            Path(CGRect(x: x, y: 0, width: sliceW, height: cH)),
                            with: .color(.red.opacity(o + breathePhase * 0.015 * bi))
                        )
                    }
                }

                // Selected block highlight column
                if let block = vm.selectedBlock {
                    let bx = (block.startHour / 24) * w
                    let bw = (block.duration / 24) * w
                    context.fill(
                        Path(CGRect(x: bx, y: 0, width: bw, height: cH)),
                        with: .color(block.activity.swiftUIColor.opacity(0.12))
                    )
                }

                // AQI curve
                let pts: [CGPoint] = (0...96).map { i in
                    let hour = Double(i) * 0.25
                    let pm = ExposureEngine.pm25(at: hour, curve: vm.curve)
                    let x = (hour / 24) * w
                    let y = cH - (pm / maxPM) * cH * 0.85
                    return CGPoint(x: x, y: max(2, y))
                }
                var line = Path()
                if let first = pts.first { line.move(to: first) }
                for pt in pts.dropFirst() { line.addLine(to: pt) }

                var fill = line
                fill.addLine(to: CGPoint(x: w, y: cH))
                fill.addLine(to: CGPoint(x: 0, y: cH))
                fill.closeSubpath()
                context.fill(fill, with: .linearGradient(
                    Gradient(colors: [
                        .red.opacity(0.08 + breathePhase * 0.04 * bi),
                        .orange.opacity(0.03), .clear
                    ]),
                    startPoint: .init(x: 0, y: 0),
                    endPoint: .init(x: 0, y: cH)
                ))
                context.stroke(line, with: .color(.red.opacity(0.3 + breathePhase * 0.08 * bi)),
                               style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))

                // WHO guideline
                let whoY = cH - (15 / maxPM) * cH * 0.85
                var whoLine = Path()
                whoLine.move(to: CGPoint(x: 0, y: whoY))
                whoLine.addLine(to: CGPoint(x: w, y: whoY))
                context.stroke(whoLine, with: .color(.green.opacity(0.2)),
                               style: StrokeStyle(lineWidth: 0.8, dash: [3, 4]))
            }
            .frame(height: 80)
            .allowsHitTesting(false)

            // Hour ticks
            HStack(spacing: 0) {
                ForEach([0, 6, 12, 18, 24], id: \.self) { h in
                    if h > 0 { Spacer() }
                    Text(fmtHr(h))
                        .font(.system(size: 8, weight: .medium, design: .rounded))
                        .foregroundStyle(.tertiary)
                    if h < 24 { Spacer() }
                }
            }
        }
    }

    // MARK: - Activity Row (non-overlapping icon buttons)

    private var activityRow: some View {
        let sorted = vm.blocks.sorted { $0.startHour < $1.startHour }
        return HStack(spacing: 6) {
            ForEach(sorted) { block in
                activityButton(block)
            }
        }
    }

    private func activityButton(_ block: RoutineBlock) -> some View {
        let isSelected = vm.selectedBlockID == block.id
        let fraction = vm.doseFractionForBlock(block)
        let intensity = 0.35 + min(0.65, fraction * 3.5)

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.3)) {
                vm.selectedBlockID = vm.selectedBlockID == block.id ? nil : block.id
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: block.activity.icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white)
                Text("\(Int(block.duration * 60))m")
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(block.activity.swiftUIColor.opacity(intensity))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(.white.opacity(isSelected ? 0.5 : 0), lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Daily Cost Card

    private var dailyCostCard: some View {
        HStack(spacing: 0) {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "smoke.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.red.opacity(0.6))
                    Text(String(format: "%.1f", vm.dailyCigarettes))
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                }
                Text("cigarettes/day")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity)

            Rectangle()
                .fill(.primary.opacity(0.08))
                .frame(width: 1, height: 32)

            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "heart.slash")
                        .font(.system(size: 11))
                        .foregroundStyle(.purple.opacity(0.6))
                    Text(vm.yearlyLifeImpact)
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                }
                Text("years lost")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity)

            Rectangle()
                .fill(.primary.opacity(0.08))
                .frame(width: 1, height: 32)

            VStack(spacing: 4) {
                Text(vm.totalDoseFormatted)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())
                Text("daily dose")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 14)
        .glassEffect(.regular, in: .rect(cornerRadius: 16))
    }

    // MARK: - Outcome

    @ViewBuilder
    private var outcomeSection: some View {
        if !vm.outcomeStatement.isEmpty {
            HStack(spacing: 10) {
                Image(systemName: vm.breathingIntensity < 0.4 ? "leaf.fill" : "wind")
                    .foregroundStyle(vm.breathingIntensity < 0.4 ? .green : .orange)
                Text(vm.outcomeStatement)
                    .font(.system(size: 14, weight: .medium, design: .serif))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .glassEffect(.regular, in: .rect(cornerRadius: 16))
        }
    }

    // MARK: - Protection Section

    private var protectionSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "shield.fill").font(.caption).foregroundStyle(.orange)
                Text("PROTECTION")
                    .font(.system(size: 11, weight: .bold)).foregroundStyle(.orange).tracking(1.5)
            }
            maskRow
            transportRow
            purifierRow
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))
    }

    private var maskRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Outdoor Mask").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                ForEach(MaskType.allCases) { mask in
                    let sel = vm.maskType == mask
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        vm.maskType = mask; vm.applyGear(); vm.recalculate()
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: mask == .none ? "xmark" : "facemask.fill").font(.caption)
                            Text(mask.displayName).font(.system(size: 9, weight: .medium))
                            if mask != .none {
                                Text("\u{2212}\(Int((1 - mask.passthrough) * 100))%")
                                    .font(.system(size: 8, weight: .bold)).foregroundStyle(.green)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(sel ? Color.orange.opacity(0.15) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(sel ? Color.orange : Color.primary.opacity(0.08),
                                              lineWidth: sel ? 2 : 0.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var transportRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Commute Mode").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(TransportMode.allCases) { mode in
                    let sel = vm.transportMode == mode
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        vm.transportMode = mode; vm.applyGear(); vm.recalculate()
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: mode.icon).font(.system(size: 11))
                            Text(mode.displayName).font(.system(size: 8, weight: .medium))
                            let s = Int((1 - mode.exposureFactor) * 100)
                            if s > 0 {
                                Text("\u{2212}\(s)%").font(.system(size: 7, weight: .bold)).foregroundStyle(.green)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(sel ? Color.cyan.opacity(0.15) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(sel ? Color.cyan : Color.primary.opacity(0.08),
                                              lineWidth: sel ? 2 : 0.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var purifierRow: some View {
        Toggle(isOn: Binding(
            get: { vm.hasPurifier },
            set: {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                vm.hasPurifier = $0; vm.applyGear(); vm.recalculate()
            }
        )) {
            HStack(spacing: 8) {
                Image(systemName: "air.purifier.fill").foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Air Purifier").font(.subheadline.weight(.medium))
                    Text(vm.hasPurifier
                         ? "Saves ~\(String(format: "%.0f", vm.purifierSavePercent))% total dose"
                         : "Would cut indoor PM2.5 to 12%")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .tint(.green)
    }

    // MARK: - GRAP Section

    private var grapSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(.red)
                Text("GRAP — Emergency Response")
                    .font(.system(size: 11, weight: .bold)).foregroundStyle(.red).tracking(1)
            }

            Text("Delhi\u{2019}s Graded Response Action Plan activates emergency measures when AQI crosses danger thresholds.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(grapStages) { stage in
                HStack(spacing: 10) {
                    Image(systemName: stage.icon)
                        .font(.caption).foregroundStyle(stage.color)
                        .frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(stage.stage)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(stage.color)
                            Text(stage.aqiRange)
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.tertiary)
                        }
                        Text(stage.measures.first ?? "")
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                }
            }

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                vm.showGRAPSplash = true
            } label: {
                HStack(spacing: 6) {
                    Text("See all GRAP stages in detail")
                        .font(.caption.weight(.medium))
                    Image(systemName: "chevron.right").font(.system(size: 9))
                }
                .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))
    }

    // MARK: - Learn More

    private var learnMoreSection: some View {
        VStack(spacing: 10) {
            actionButton(icon: "chart.line.text.clipboard", title: "Full Exposure Report",
                         sub: "Yearly projection, body response", color: .blue) {
                vm.showInsightSheet = true
            }
            actionButton(icon: "heart.text.clipboard", title: "Family Protection Tips",
                         sub: "8 actionable steps", color: .pink) {
                showTipsSheet = true
            }
        }
    }

    private func actionButton(icon: String, title: String, sub: String, color: Color, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.title3).foregroundStyle(color).frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(sub).font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary)
            }
            .padding(14)
            .glassEffect(.regular, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Contextual Glass Sheet

    private func contextSheet(_ block: RoutineBlock) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                // Grab bar
                Capsule().fill(Color.primary.opacity(0.15))
                    .frame(width: 36, height: 4).padding(.top, 8)

                // Header
                HStack(spacing: 10) {
                    Image(systemName: block.activity.icon)
                        .font(.title3).foregroundStyle(block.activity.swiftUIColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(block.activity.displayName).font(.subheadline.weight(.bold))
                        Text("\(fmtHr(Int(block.startHour)))–\(fmtHr(Int(block.endHour)))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation { vm.selectedBlockID = nil }
                    } label: {
                        Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(.secondary)
                    }
                }

                // Supporting metrics
                HStack(spacing: 0) {
                    sheetMetric(
                        value: String(format: "%.0f µg", vm.selectedBlockDose),
                        label: "dose", color: block.activity.swiftUIColor
                    )
                    sheetMetric(
                        value: "\(Int(vm.doseFractionForBlock(block) * 100))%",
                        label: "of day", color: .orange
                    )
                    sheetMetric(
                        value: "\(Int(vm.selectedBlockPM25))",
                        label: "µg/m³", color: .red
                    )
                }

                // Duration slider
                VStack(spacing: 6) {
                    HStack {
                        Text("Duration").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(block.duration * 60)) min")
                            .font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(block.activity.swiftUIColor)
                            .contentTransition(.numericText())
                    }
                    Slider(
                        value: Binding(
                            get: { block.duration },
                            set: { vm.resizeBlock(id: block.id, newDuration: $0) }
                        ),
                        in: 0.5...(block.activity == .sleep ? 8 : 6), step: 0.5
                    )
                    .tint(block.activity.swiftUIColor)
                }

                // Activity type switcher
                activitySwitcher(block)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .frame(maxHeight: 380)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
        .padding(.horizontal, 8)
    }

    private func activitySwitcher(_ block: RoutineBlock) -> some View {
        HStack(spacing: 0) {
            ForEach(ActivityType.allCases) { activity in
                let cur = block.activity == activity
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    vm.changeBlockActivity(id: block.id, to: activity)
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: activity.icon).font(.system(size: 11))
                        Text(activity.displayName).font(.system(size: 7, weight: .medium))
                    }
                    .foregroundStyle(cur ? activity.swiftUIColor : .secondary.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(cur ? activity.swiftUIColor.opacity(0.12) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func sheetMetric(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Profile Picker

    private var profilePicker: some View {
        NavigationStack {
            List(UserProfile.allCases) { prof in
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        vm.profile = prof; vm.recalculate()
                        showProfilePicker = false
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: prof.icon).font(.title3).frame(width: 36)
                        VStack(alignment: .leading) {
                            Text(prof.displayName).font(.subheadline.weight(.semibold))
                            Text(prof.description).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if vm.profile == prof {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.orange)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }

    // MARK: - Tips Sheet

    private var tipsSheet: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(familyTips) { tip in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: tip.icon)
                                .font(.title2).foregroundStyle(.orange).frame(width: 32)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tip.title).font(.subheadline.weight(.semibold))
                                Text(tip.detail).font(.subheadline).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 20)
            }
            .navigationTitle("Protect Your Family")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showTipsSheet = false }
                }
            }
        }
        .presentationDetents([.large])
    }

    // MARK: - Helpers

    private func fmtHr(_ hour: Int) -> String {
        let h = hour % 24
        if h == 0 { return "12a" }
        if h < 12 { return "\(h)a" }
        if h == 12 { return "12p" }
        return "\(h - 12)p"
    }
}
