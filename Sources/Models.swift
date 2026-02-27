import Foundation

// MARK: - User Profile

enum UserProfile: String, CaseIterable, Identifiable, Codable {
    case adult, child, elderly, asthma

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .adult:   return "Adult"
        case .child:   return "Child"
        case .elderly: return "Elderly"
        case .asthma:  return "Asthma"
        }
    }

    var icon: String {
        switch self {
        case .adult:   return "figure.stand"
        case .child:   return "figure.and.child.holdinghands"
        case .elderly: return "figure.stand.line.dotted.figure.stand"
        case .asthma:  return "lungs"
        }
    }

    /// Breathing rate multiplier relative to a healthy adult
    var breathingMultiplier: Double {
        switch self {
        case .adult:   return 1.0
        case .child:   return 1.3   // higher per kg body weight
        case .elderly: return 0.85
        case .asthma:  return 1.15
        }
    }

    /// Sensitivity multiplier – how much damage per unit dose
    var sensitivityMultiplier: Double {
        switch self {
        case .adult:   return 1.0
        case .child:   return 1.6
        case .elderly: return 1.4
        case .asthma:  return 1.8
        }
    }

    /// Lung clearance speed (0-1 per hour at rest in clean air)
    var clearanceRate: Double {
        switch self {
        case .adult:   return 0.12
        case .child:   return 0.15
        case .elderly: return 0.07
        case .asthma:  return 0.05
        }
    }

    var description: String {
        switch self {
        case .adult:   return "Healthy adult with normal lung function"
        case .child:   return "Developing lungs absorb more per kg"
        case .elderly: return "Reduced clearance, higher sensitivity"
        case .asthma:  return "Inflamed airways, very high sensitivity"
        }
    }
}

// MARK: - Activity Type

enum ActivityType: String, CaseIterable, Identifiable, Codable {
    case sleep, home, office, commute, outdoor, exercise

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sleep:    return "Sleep"
        case .home:     return "Home"
        case .office:   return "Office"
        case .commute:  return "Commute"
        case .outdoor:  return "Outdoor"
        case .exercise: return "Exercise"
        }
    }

    var icon: String {
        switch self {
        case .sleep:    return "bed.double.fill"
        case .home:     return "house.fill"
        case .office:   return "building.2.fill"
        case .commute:  return "car.fill"
        case .outdoor:  return "tree.fill"
        case .exercise: return "figure.run"
        }
    }

    var color: String {
        switch self {
        case .sleep:    return "indigo"
        case .home:     return "blue"
        case .office:   return "cyan"
        case .commute:  return "orange"
        case .outdoor:  return "red"
        case .exercise: return "pink"
        }
    }

    /// Whether this is an indoor activity
    var isIndoor: Bool {
        switch self {
        case .sleep, .home, .office: return true
        case .commute, .outdoor, .exercise: return false
        }
    }

    /// Breathing rate multiplier for activity intensity
    var exertionMultiplier: Double {
        switch self {
        case .sleep:    return 0.5
        case .home:     return 0.8
        case .office:   return 0.9
        case .commute:  return 1.0
        case .outdoor:  return 1.2
        case .exercise: return 2.5
        }
    }
}

// MARK: - Transport Mode

enum TransportMode: String, CaseIterable, Identifiable, Codable {
    case walk, cycle, auto, bus, metro, car

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .walk:  return "Walk"
        case .cycle: return "Cycle"
        case .auto:  return "Auto"
        case .bus:   return "Bus"
        case .metro: return "Metro"
        case .car:   return "Car (AC)"
        }
    }

    var icon: String {
        switch self {
        case .walk:  return "figure.walk"
        case .cycle: return "bicycle"
        case .auto:  return "auto.trianglebadge.exclamationmark"
        case .bus:   return "bus.fill"
        case .metro: return "tram.fill"
        case .car:   return "car.fill"
        }
    }

    /// Exposure factor – 1.0 = full ambient, <1 = some shielding
    var exposureFactor: Double {
        switch self {
        case .walk:  return 1.0
        case .cycle: return 1.1  // higher breathing rate offsets
        case .auto:  return 0.85
        case .bus:   return 0.75
        case .metro: return 0.35
        case .car:   return 0.55
        }
    }

    var breathingMultiplier: Double {
        switch self {
        case .walk:  return 1.3
        case .cycle: return 2.2
        case .auto:  return 1.0
        case .bus:   return 1.0
        case .metro: return 1.0
        case .car:   return 1.0
        }
    }
}

// MARK: - Mask Type

enum MaskType: String, CaseIterable, Identifiable, Codable {
    case none, surgical, n95

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none:     return "No Mask"
        case .surgical: return "Surgical"
        case .n95:      return "N95"
        }
    }

    var icon: String {
        switch self {
        case .none:     return "face.dashed"
        case .surgical: return "medical.thermometer"
        case .n95:      return "theatermask.and.paintbrush"
        }
    }

    /// Fraction of PM2.5 that passes through (1.0 = all, 0.3 = 70% filtered)
    var passthrough: Double {
        switch self {
        case .none:     return 1.0
        case .surgical: return 0.7
        case .n95:      return 0.3
        }
    }
}

// MARK: - Routine Block

struct RoutineBlock: Identifiable, Equatable {
    let id: UUID
    var activity: ActivityType
    var startHour: Double     // 0.0 – 24.0
    var duration: Double      // hours
    var transportMode: TransportMode
    var mask: MaskType
    var hasAirPurifier: Bool  // indoor protection

    var endHour: Double { min(startHour + duration, 24.0) }

    init(
        id: UUID = UUID(),
        activity: ActivityType,
        startHour: Double,
        duration: Double,
        transportMode: TransportMode = .car,
        mask: MaskType = .none,
        hasAirPurifier: Bool = false
    ) {
        self.id = id
        self.activity = activity
        self.startHour = startHour
        self.duration = duration
        self.transportMode = transportMode
        self.mask = mask
        self.hasAirPurifier = hasAirPurifier
    }

    static func defaultRoutine() -> [RoutineBlock] {
        [
            RoutineBlock(activity: .sleep,    startHour: 0,  duration: 7),
            RoutineBlock(activity: .home,     startHour: 7,  duration: 1),
            RoutineBlock(activity: .commute,  startHour: 8,  duration: 1, transportMode: .car),
            RoutineBlock(activity: .office,   startHour: 9,  duration: 4),
            RoutineBlock(activity: .outdoor,  startHour: 13, duration: 1),
            RoutineBlock(activity: .office,   startHour: 14, duration: 4),
            RoutineBlock(activity: .commute,  startHour: 18, duration: 1, transportMode: .car),
            RoutineBlock(activity: .home,     startHour: 19, duration: 3),
            RoutineBlock(activity: .sleep,    startHour: 22, duration: 2),
        ]
    }
}

// MARK: - AQI Curve

struct AQIDataPoint: Codable {
    let hour: Int
    let pm25: Double
}

struct AQICurveData: Codable {
    let description: String
    let season: String
    let unit: String
    let hourly: [AQIDataPoint]
    let who_24h_guideline: Double
    let india_naaqs_24h: Double
}

// MARK: - Exposure Result

struct HourlyExposure: Identifiable {
    let id = UUID()
    let hour: Double
    let pm25Ambient: Double
    let pm25Effective: Double  // after mask, indoor, etc.
    let dose: Double           // µg inhaled
    let activity: ActivityType
    let cumulative: Double
}

struct ExposureResult {
    let hourlyBreakdown: [HourlyExposure]
    let totalDose: Double          // µg
    let whoLimitRatio: Double      // vs WHO 24h guideline
    let worstBlockID: UUID?
    let worstBlockDose: Double
    let suggestedShift: String
    let yearlyProjection: YearlyProjection
}

struct YearlyProjection {
    let totalAnnualDose: Double        // mg
    let cigaretteEquivalent: Double    // ~22µg PM2.5 per cigarette
    let lifeExpectancyImpact: Double   // years reduced (rough estimate)
}
