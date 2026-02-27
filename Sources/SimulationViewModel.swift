import SwiftUI
import Observation

@Observable
final class SimulationViewModel {

    // MARK: - Profile & state

    var profile: UserProfile = .adult
    var userName: String = ""
    var showOnboarding: Bool = true
    var showSplashFacts: Bool = false
    var showGRAPSplash: Bool = false
    var showInsightSheet: Bool = false
    var currentFactIndex: Int = 0

    // MARK: - Timeline blocks (the user's day — directly manipulable)

    var blocks: [RoutineBlock] = RoutineBlock.defaultRoutine()
    var selectedBlockID: UUID? = nil

    // MARK: - Protection gear (global defaults)

    var maskType: MaskType = .none
    var transportMode: TransportMode = .car
    var hasPurifier: Bool = false

    // MARK: - Results

    var result: ExposureResult?
    var previousDose: Double = 0

    // MARK: - Cached scenario comparisons

    private(set) var n95SavePercent: Double = 0
    private(set) var metroSavePercent: Double = 0
    private(set) var purifierSavePercent: Double = 0
    private(set) var protectionScore: Int = 0

    // MARK: - AQI

    let curve: AQICurveData

    init() {
        self.curve = ExposureEngine.loadAQICurve()
        applyGear()
        recalculate()
    }

    // MARK: - Selected block helpers

    var selectedBlock: RoutineBlock? {
        guard let id = selectedBlockID else { return nil }
        return blocks.first(where: { $0.id == id })
    }

    var selectedBlockDose: Double {
        guard let block = selectedBlock else { return 0 }
        return ExposureEngine.doseForBlock(block, profile: profile, curve: curve)
    }

    var selectedBlockPM25: Double {
        guard let block = selectedBlock else { return 0 }
        let mid = block.startHour + block.duration / 2
        return ExposureEngine.pm25(at: mid, curve: curve)
    }

    // MARK: - Block manipulation

    func moveBlock(id: UUID, toStartHour newStart: Double) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }) else { return }
        let block = blocks[idx]
        let clamped = max(0, min(24 - block.duration, newStart))
        let snapped = (clamped * 2).rounded() / 2
        blocks[idx].startHour = snapped
        resolveOverlaps(movedIndex: idx)
        recalculate()
    }

    /// Reassign start hours to match current array order (used after drag-to-reorder).
    func reassignStartHours() {
        var cursor: Double = 0
        for i in blocks.indices {
            blocks[i].startHour = cursor
            cursor += blocks[i].duration
        }
        recalculate()
    }

    /// Smooth move without snapping (for drag gesture — frame-by-frame)
    func liveMoveBlock(id: UUID, toStartHour newStart: Double) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }) else { return }
        let clamped = max(0, min(24 - blocks[idx].duration, newStart))
        blocks[idx].startHour = clamped
        recalculate()
    }

    /// Snap to 30-min grid on drag end
    func snapBlock(id: UUID) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }) else { return }
        blocks[idx].startHour = (blocks[idx].startHour * 2).rounded() / 2
        resolveOverlaps(movedIndex: idx)
        recalculate()
    }

    func resizeBlock(id: UUID, newDuration: Double) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }) else { return }
        let maxDur: Double = blocks[idx].activity == .sleep ? 8 : 6
        let clamped = max(0.5, min(maxDur, newDuration))
        let snapped = (clamped * 2).rounded() / 2
        blocks[idx].duration = snapped
        if blocks[idx].endHour > 24 {
            blocks[idx].duration = 24 - blocks[idx].startHour
        }
        resolveOverlaps(movedIndex: idx)
        recalculate()
    }

    func changeBlockActivity(id: UUID, to activity: ActivityType) {
        guard let idx = blocks.firstIndex(where: { $0.id == id }) else { return }
        blocks[idx].activity = activity
        applyGear()
        recalculate()
    }

    func deleteBlock(id: UUID) {
        blocks.removeAll(where: { $0.id == id })
        if selectedBlockID == id { selectedBlockID = nil }
        recalculate()
    }

    func addBlock(activity: ActivityType, at hour: Double) {
        let newBlock = RoutineBlock(activity: activity, startHour: hour, duration: 1,
                                     transportMode: transportMode, mask: maskType,
                                     hasAirPurifier: hasPurifier)
        blocks.append(newBlock)
        selectedBlockID = newBlock.id
        resolveOverlaps(movedIndex: blocks.count - 1)
        applyGear()
        recalculate()
    }

    private func resolveOverlaps(movedIndex: Int) {
        let moved = blocks[movedIndex]
        for i in blocks.indices where i != movedIndex {
            let other = blocks[i]
            if moved.startHour < other.endHour && moved.endHour > other.startHour {
                if other.startHour < moved.startHour {
                    blocks[i].duration = max(0.5, moved.startHour - other.startHour)
                } else {
                    blocks[i].startHour = moved.endHour
                    if blocks[i].endHour > 24 {
                        blocks[i].duration = max(0.5, 24 - blocks[i].startHour)
                    }
                }
            }
        }
        blocks.removeAll(where: { $0.startHour >= 23.5 && $0.duration < 0.5 })
    }

    // MARK: - Apply gear to relevant blocks

    func applyGear() {
        for i in blocks.indices {
            if blocks[i].activity == .commute {
                blocks[i].transportMode = transportMode
                blocks[i].mask = maskType
            }
            if !blocks[i].activity.isIndoor && blocks[i].activity != .commute {
                blocks[i].mask = maskType
            }
            if blocks[i].activity.isIndoor {
                blocks[i].hasAirPurifier = hasPurifier
            }
        }
    }

    // MARK: - Contextual insight sentence

    var insightSentence: String {
        guard let result = result else { return "Set up your day to see your exposure." }

        if let block = selectedBlock {
            let blockDose = selectedBlockDose
            let pm = selectedBlockPM25
            let pct = (blockDose / max(1, result.totalDose)) * 100

            switch block.activity {
            case .commute:
                if pm > 300 {
                    return "Peak-hour commute — \(Int(pm)) µg/m³ right now."
                }
                if transportMode == .metro {
                    return "Underground Metro shields \(Int((1 - TransportMode.metro.exposureFactor) * 100))% of street pollution."
                }
                return "This commute is \(Int(pct))% of your daily dose."
            case .outdoor:
                if pm < 170 {
                    return "This is one of the safer windows for outdoor time today."
                }
                return "Outdoor at \(Int(pm)) µg/m³ — \(maskType == .n95 ? "N95 cutting 70%" : "an N95 would cut 70%")."
            case .exercise:
                return "Exercise = 2.5× breathing rate — \(Int(pct))% of dose in \(Int(block.duration * 60)) min."
            case .sleep:
                return hasPurifier ? "Purifier drops bedroom PM2.5 to ~12% of outdoor." : "6+ hours unfiltered — a purifier would cut this 70%."
            case .home:
                return hasPurifier ? "Purifier running. Indoor air at \(Int(ExposureEngine.purifierFactor * 100))% outdoor." : "Indoor without purifier: still \(Int(ExposureEngine.indoorFactor * 100))% of outdoor PM2.5."
            case .office:
                return "Office: \(hasPurifier ? "purified" : "unfiltered"), \(Int(pct))% of daily dose."
            }
        }

        let whoRatio = result.whoLimitRatio
        if whoRatio > 8 {
            return "\(String(format: "%.1f", whoRatio))× WHO limit. Every change matters."
        }
        if whoRatio > 4 {
            return "Serious exposure today — tap a block to see where your dose comes from."
        }
        if whoRatio > 2 {
            return "Getting better. The biggest gains are in outdoor blocks."
        }
        return "Great choices — exposure close to manageable levels."
    }

    // MARK: - Human headline (emotional core)

    var headline: String {
        if let block = selectedBlock {
            let pm = selectedBlockPM25
            let fraction = doseFractionForBlock(block)
            let pct = "\(Int(fraction * 100))%"

            switch block.activity {
            case .commute:
                if pm > 300 { return "Your commute cuts through peak smog" }
                if transportMode == .metro { return "The Metro shields you underground" }
                return "Your commute is \(pct) of today's damage"
            case .outdoor:
                if pm < 170 { return "You found a safer outdoor window" }
                if maskType == .n95 { return "Your N95 is fighting \(Int(pm)) µg/m³" }
                return "Outside right now: \(Int(pm / 15))× the safe limit"
            case .exercise:
                if pm < 170 { return "Good timing for your workout" }
                return "Heavy breathing in \(Int(pm)) µg/m³ air"
            case .sleep:
                if hasPurifier { return "Your lungs recover while you sleep" }
                return "\(Int(block.duration))h unfiltered — your lungs never rest"
            case .home:
                if hasPurifier { return "A small sanctuary with your purifier" }
                return "Even indoors, Delhi finds a way in"
            case .office:
                return hasPurifier ? "Filtered office air — a small mercy" : "Office without a filter — still \(Int(ExposureEngine.indoorFactor * 100))% outside"
            }
        }

        guard let result = result else { return "Shape your day in Delhi" }
        let who = result.whoLimitRatio
        let you = userName.isEmpty ? "you" : userName
        if who > 8 { return "Today is costing \(you) years" }
        if who > 5 { return "Your lungs are working overtime" }
        if who > 3 { return "Small changes could give \(you) hours back" }
        if who > 1.5 { return "You're breathing a little easier" }
        return "You're taking your day back"
    }

    var outcomeStatement: String {
        guard result != nil else { return "" }
        let safeHrs = safeWindows.map { $0.end - $0.start }.reduce(0, +)
        let cigs = dailyCigarettes

        if protectionScore >= 75 && safeHrs > 0 {
            return "You found \(Int(safeHrs))h of cleaner air today \u{2014} that\u{2019}s rare in Delhi"
        }
        if cigs < 0.5 { return "Smart choices \u{2014} today stays under one cigarette of damage" }
        if n95SavePercent > 20 {
            return "Just adding a mask would save \(Int(n95SavePercent))% of what you\u{2019}re breathing"
        }
        return "Every small shift today makes tomorrow a little easier"
    }

    var breathingIntensity: Double {
        guard let result = result else { return 0.3 }
        return min(1.0, result.whoLimitRatio / 10.0)
    }

    func grapLabel(at hour: Double) -> String? {
        let level = grapLevel(at: hour)
        switch level {
        case 4: return "GRAP IV"
        case 3: return "GRAP III"
        case 2: return "GRAP II"
        case 1: return "GRAP I"
        default: return nil
        }
    }

    // MARK: - Safe window detection

    var safeWindows: [(start: Double, end: Double)] {
        var windows: [(Double, Double)] = []
        var inWindow = false
        var windowStart: Double = 0

        for hour in 0..<24 {
            let pm = ExposureEngine.pm25(at: Double(hour), curve: curve)
            if pm < 170 && !inWindow {
                windowStart = Double(hour)
                inWindow = true
            } else if pm >= 170 && inWindow {
                windows.append((windowStart, Double(hour)))
                inWindow = false
            }
        }
        if inWindow { windows.append((windowStart, 24)) }
        return windows
    }

    // MARK: - GRAP level

    func grapLevel(at hour: Double) -> Int {
        let pm = ExposureEngine.pm25(at: hour, curve: curve)
        let aqi = pm * 1.5
        if aqi > 450 { return 4 }
        if aqi > 400 { return 3 }
        if aqi > 300 { return 2 }
        if aqi > 200 { return 1 }
        return 0
    }

    // MARK: - Block dose helpers

    func doseForBlock(_ block: RoutineBlock) -> Double {
        ExposureEngine.doseForBlock(block, profile: profile, curve: curve)
    }

    func doseFractionForBlock(_ block: RoutineBlock) -> Double {
        guard let total = result?.totalDose, total > 0 else { return 0 }
        return doseForBlock(block) / total
    }

    // MARK: - Recalculate

    func recalculate() {
        previousDose = result?.totalDose ?? 0
        let sorted = blocks.sorted(by: { $0.startHour < $1.startHour })
        result = ExposureEngine.calculate(routine: sorted, profile: profile, curve: curve)

        let current = result?.totalDose ?? 0

        var n95Blocks = sorted
        for i in n95Blocks.indices where !n95Blocks[i].activity.isIndoor {
            n95Blocks[i].mask = .n95
        }
        let withN95 = ExposureEngine.calculate(routine: n95Blocks, profile: profile, curve: curve).totalDose
        n95SavePercent = current > 0 ? ((current - withN95) / current) * 100 : 0

        var metroBlocks = sorted
        for i in metroBlocks.indices where metroBlocks[i].activity == .commute {
            metroBlocks[i].transportMode = .metro
        }
        let withMetro = ExposureEngine.calculate(routine: metroBlocks, profile: profile, curve: curve).totalDose
        metroSavePercent = current > 0 ? ((current - withMetro) / current) * 100 : 0

        var purBlocks = sorted
        for i in purBlocks.indices where purBlocks[i].activity.isIndoor {
            purBlocks[i].hasAirPurifier = true
        }
        let withPurifier = ExposureEngine.calculate(routine: purBlocks, profile: profile, curve: curve).totalDose
        purifierSavePercent = current > 0 ? ((current - withPurifier) / current) * 100 : 0

        var score = 5
        switch maskType { case .none: break; case .surgical: score += 12; case .n95: score += 25 }
        switch transportMode { case .walk: break; case .cycle: score += 2; case .auto: score += 4; case .car: score += 6; case .bus: score += 10; case .metro: score += 15 }
        if hasPurifier { score += 15 }
        let totalOutdoorHrs = blocks.filter { !$0.activity.isIndoor }.map(\.duration).reduce(0, +)
        let totalCommuteHrs = blocks.filter { $0.activity == .commute }.map(\.duration).reduce(0, +)
        score += Int((1.0 - min(1.0, totalOutdoorHrs / 4.0)) * 15)
        score += Int((1.0 - min(1.0, totalCommuteHrs / 3.0)) * 13)
        protectionScore = max(0, min(100, score))
    }

    func selectProfile(_ p: UserProfile) {
        profile = p
        showOnboarding = false
        showSplashFacts = true
        recalculate()
    }

    func nextFact() {
        currentFactIndex = (currentFactIndex + 1) % delhiFacts.count
    }

    // MARK: - Computed

    var severity: ExposureSeverity {
        ExposureSeverity.from(whoRatio: result?.whoLimitRatio ?? 0)
    }

    var doseReduction: Double {
        guard let res = result, previousDose > 0 else { return 0 }
        return ((previousDose - res.totalDose) / previousDose) * 100
    }

    var lungFillLevel: Double {
        guard let res = result else { return 0 }
        return min(1.0, res.whoLimitRatio / 10.0)
    }

    var totalDoseFormatted: String {
        guard let r = result else { return "—" }
        return r.totalDose > 1000
            ? String(format: "%.1f mg", r.totalDose / 1000)
            : String(format: "%.0f µg", r.totalDose)
    }

    var whoRatioFormatted: String {
        guard let r = result else { return "—" }
        return String(format: "%.1f×", r.whoLimitRatio)
    }

    var dailyCigarettes: Double {
        (result?.totalDose ?? 0) / 22.0
    }

    var yearlyCigarettes: String {
        guard let r = result else { return "—" }
        return String(format: "%.0f", r.yearlyProjection.cigaretteEquivalent)
    }

    var yearlyLifeImpact: String {
        guard let r = result else { return "—" }
        return String(format: "%.1f", r.yearlyProjection.lifeExpectancyImpact)
    }

    var currentFact: DelhiFact {
        delhiFacts[currentFactIndex % delhiFacts.count]
    }

    var greeting: String {
        userName.isEmpty ? "Your Day in Delhi" : "\(userName)'s Day"
    }

    var timeOfDayGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let name = userName.isEmpty ? "" : ", \(userName)"
        switch hour {
        case 5..<12:  return "Good morning\(name)"
        case 12..<17: return "Good afternoon\(name)"
        case 17..<22: return "Good evening\(name)"
        default:      return "Late night\(name)"
        }
    }

    var hasOutdoorExposure: Bool {
        blocks.contains(where: { !$0.activity.isIndoor })
    }

    var avgDelhiPM25: Double {
        let sum = curve.hourly.map(\.pm25).reduce(0, +)
        return sum / Double(max(1, curve.hourly.count))
    }

    // Legacy slider-compatible computed properties
    var outdoorMinutes: Double {
        blocks.filter { $0.activity == .outdoor }.map(\.duration).reduce(0, +) * 60
    }
    var commuteMinutes: Double {
        blocks.filter { $0.activity == .commute }.map(\.duration).reduce(0, +) * 60
    }
    var exerciseMinutes: Double {
        blocks.filter { $0.activity == .exercise }.map(\.duration).reduce(0, +) * 60
    }
}
