import SwiftUI

// MARK: - Activity colors

extension ActivityType {
    var swiftUIColor: Color {
        switch self {
        case .sleep:    return .indigo
        case .home:     return .blue
        case .office:   return .cyan
        case .commute:  return .orange
        case .outdoor:  return .red
        case .exercise: return .pink
        }
    }
}

// MARK: - AQI severity color

extension Double {
    var aqiColor: Color {
        switch self {
        case ..<50:  return .green
        case ..<100: return .yellow
        case ..<150: return .orange
        case ..<200: return .red
        case ..<300: return .purple
        default:     return Color(red: 0.4, green: 0, blue: 0.15)
        }
    }
}

// MARK: - Severity system

struct ExposureSeverity {
    let level: Level
    let color: Color
    let emoji: String
    let headline: String
    let body: String

    enum Level: Int, Comparable {
        case safe, moderate, unhealthy, dangerous, hazardous
        static func < (lhs: Level, rhs: Level) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    static func from(whoRatio: Double) -> ExposureSeverity {
        switch whoRatio {
        case ..<1.5:
            return ExposureSeverity(level: .safe, color: .green, emoji: "🌿",
                headline: "Breathing easy",
                body: "Near WHO limits. This is rare in Delhi — protect this routine.")
        case ..<3:
            return ExposureSeverity(level: .moderate, color: .yellow, emoji: "😐",
                headline: "Manageable, but not safe",
                body: "Your lungs are filtering more than they should. Room to improve.")
        case ..<6:
            return ExposureSeverity(level: .unhealthy, color: .orange, emoji: "😷",
                headline: "Real stress on your body",
                body: "Inflammation builds in your airways. Small changes make a big difference.")
        case ..<10:
            return ExposureSeverity(level: .dangerous, color: .red, emoji: "🫁",
                headline: "This is costing you years",
                body: "Dangerous PM2.5 levels are entering your bloodstream today.")
        default:
            return ExposureSeverity(level: .hazardous, color: Color(red: 0.6, green: 0, blue: 0.15), emoji: "💔",
                headline: "Your body can't handle this",
                body: "Lasting damage to lungs, heart, and brain at this exposure.")
        }
    }

    /// Gradient colors for full-screen dynamic background
    var gradientColors: [Color] {
        switch level {
        case .safe:      return [.green.opacity(0.25), .teal.opacity(0.10), .clear]
        case .moderate:  return [.yellow.opacity(0.20), .green.opacity(0.08), .clear]
        case .unhealthy: return [.orange.opacity(0.25), .yellow.opacity(0.10), .clear]
        case .dangerous: return [.red.opacity(0.25), .orange.opacity(0.10), .clear]
        case .hazardous: return [Color(red: 0.4, green: 0, blue: 0.2).opacity(0.30), .red.opacity(0.12), .clear]
        }
    }
}

// MARK: - Delhi facts (rotated for education — updated 2025)

struct DelhiFact: Identifiable {
    let id = UUID()
    let icon: String
    let text: String
    let source: String
}

let delhiFacts: [DelhiFact] = [
    DelhiFact(icon: "flame.fill", text: "In November 2025, stubble fires in Punjab & Haryana pushed Delhi's PM2.5 past 900 µg/m³ — 60× the WHO safe limit.", source: "SAFAR-India 2025"),
    DelhiFact(icon: "aqi.medium", text: "Anand Vihar recorded AQI 1,067 in November 2025 — the sensor's upper limit. The real number was likely higher.", source: "CPCB live data"),
    DelhiFact(icon: "car.2.fill", text: "Vehicles contribute ~30% of Delhi's PM2.5. Over 13 million registered vehicles choke the city daily.", source: "IIT Kanpur / MoEFCC 2025"),
    DelhiFact(icon: "building.2.fill", text: "Construction dust makes up ~10% of Delhi's PM2.5. Over 50,000 active sites add tonnes of fine dust daily.", source: "CPCB 2025"),
    DelhiFact(icon: "leaf.fill", text: "Delhi's annual average PM2.5 is ~100 µg/m³ — 20× the WHO annual guideline of 5 µg/m³. No season is truly safe.", source: "WHO / IQAir 2025"),
    DelhiFact(icon: "figure.walk", text: "Walking during peak hours (8 AM, 7 PM) in Delhi exposes you to 2–3× more PM2.5 than an afternoon walk.", source: "CSE India 2025"),
    DelhiFact(icon: "tram.fill", text: "Delhi Metro riders inhale 65% less PM2.5 than those in cars or autos — underground stations act as shields.", source: "TERI study 2023"),
    DelhiFact(icon: "lungs.fill", text: "PM2.5 is 30× smaller than a hair. These particles bypass your lungs, enter your bloodstream, and reach every organ.", source: "WHO 2025"),
    DelhiFact(icon: "heart.fill", text: "Each 10 µg/m³ increase in long-term PM2.5 raises heart attack risk by 13% and stroke risk by 11%.", source: "Lancet 2023"),
    DelhiFact(icon: "brain.head.profile", text: "Children in Delhi show 30% reduced lung capacity growth. Chronic exposure is linked to cognitive decline and dementia.", source: "BMJ / Lancet 2025"),
    DelhiFact(icon: "globe.asia.australia.fill", text: "Delhi is the world's most polluted capital city for the 7th consecutive year, per IQAir's 2025 World Air Quality Report.", source: "IQAir 2025"),
    DelhiFact(icon: "facemask.fill", text: "An N95 mask filters 95% of PM2.5. A surgical mask blocks ~30%. A cloth mask? Almost nothing.", source: "3M / CDC"),
]

// MARK: - Delhi policy data

enum PolicyCategory: String, CaseIterable {
    case transport = "Transport"
    case dust = "Dust"
    case biomass = "Biomass"
    case industry = "Industry"
    case health = "Health"

    var icon: String {
        switch self {
        case .transport: return "car.2.fill"
        case .dust:      return "cloud.fill"
        case .biomass:   return "flame.fill"
        case .industry:  return "building.2.fill"
        case .health:    return "cross.case.fill"
        }
    }

    var color: Color {
        switch self {
        case .transport: return .blue
        case .dust:      return .brown
        case .biomass:   return .orange
        case .industry:  return .purple
        case .health:    return .green
        }
    }
}

struct DelhiPolicy: Identifiable {
    let id: String
    let name: String
    let icon: String
    let description: String
    let category: PolicyCategory
    let aqiReductionPercent: Int      // % reduction in target source
    let publicApproval: Int           // -10 to +10
    let status: PolicyStatus
    let detail: String                // one-liner on real-world impact

    enum PolicyStatus: String {
        case active = "Active"
        case partial = "Partially Implemented"
        case proposed = "Proposed"
        case seasonal = "Seasonal"
    }

    var approvalLabel: String {
        if publicApproval >= 2 { return "Popular" }
        if publicApproval >= -2 { return "Neutral" }
        if publicApproval >= -6 { return "Unpopular" }
        return "Very Unpopular"
    }

    var approvalColor: Color {
        if publicApproval >= 2 { return .green }
        if publicApproval >= -2 { return .yellow }
        if publicApproval >= -6 { return .orange }
        return .red
    }
}

let delhiPolicies: [DelhiPolicy] = [
    DelhiPolicy(id: "oddeven", name: "Odd-Even Traffic Rule",
                icon: "car.rear.road.lane", description: "Cars with odd/even plates drive on alternate days",
                category: .transport, aqiReductionPercent: 25, publicApproval: -4,
                status: .seasonal, detail: "Reduces vehicular PM2.5 by ~25% when enforced. Applied 3 times since 2016."),
    DelhiPolicy(id: "bs4ban", name: "Ban BS-IV Diesel Vehicles",
                icon: "fuelpump.exclamationmark.fill", description: "Phase out older, high-emission diesel vehicles",
                category: .transport, aqiReductionPercent: 20, publicApproval: -6,
                status: .partial, detail: "BS-IV and older diesel trucks banned from Delhi since 2025. Cuts transport emissions ~20%."),
    DelhiPolicy(id: "metrofare", name: "Metro Fare Reduction",
                icon: "tram.fill", description: "Subsidized Metro fares to shift commuters off roads",
                category: .transport, aqiReductionPercent: 20, publicApproval: 2,
                status: .proposed, detail: "Most popular policy option. Every 10% shift to Metro cuts transport PM2.5 ~20%."),
    DelhiPolicy(id: "construction", name: "Halt Construction",
                icon: "hammer.fill", description: "Ban construction activity during severe pollution episodes",
                category: .dust, aqiReductionPercent: 45, publicApproval: -7,
                status: .seasonal, detail: "Construction ban during GRAP Stage III/IV reduces dust PM2.5 by ~45%."),
    DelhiPolicy(id: "sprinkling", name: "Road Sprinkling & Dust Control",
                icon: "drop.triangle.fill", description: "Water spraying and anti-smog guns on major roads",
                category: .dust, aqiReductionPercent: 15, publicApproval: 0,
                status: .active, detail: "Anti-smog guns deployed at 100+ hotspots. Modest effect — reduces road dust ~15%."),
    DelhiPolicy(id: "stubbleban", name: "Stubble Burning Ban",
                icon: "flame.fill", description: "Penalize crop residue burning in Punjab & Haryana",
                category: .biomass, aqiReductionPercent: 40, publicApproval: -8,
                status: .partial, detail: "Fires dropped 30% since 2020 but enforcement is weak. Full ban could cut biomass PM2.5 40%."),
    DelhiPolicy(id: "croptrack", name: "Satellite Crop Tracking",
                icon: "satellite.fill", description: "ISRO satellite monitoring of stubble fire hotspots",
                category: .biomass, aqiReductionPercent: 5, publicApproval: -1,
                status: .active, detail: "Real-time fire detection helps target enforcement but only reduces biomass PM2.5 by ~5%."),
    DelhiPolicy(id: "n95free", name: "Free N95 Mask Distribution",
                icon: "facemask.fill", description: "Government-funded N95 masks for vulnerable groups",
                category: .health, aqiReductionPercent: 60, publicApproval: 1,
                status: .proposed, detail: "Doesn't reduce AQI but cuts personal health damage by ~60%. Targeted at children, elderly & outdoor workers."),
    DelhiPolicy(id: "gensetban", name: "Diesel Generator Ban",
                icon: "bolt.slash.fill", description: "Prohibit diesel generators in commercial & residential areas",
                category: .industry, aqiReductionPercent: 35, publicApproval: -5,
                status: .active, detail: "Banned in Delhi since 2023 (exemptions for hospitals). Cuts industrial PM2.5 by ~35%."),
    DelhiPolicy(id: "smogtower", name: "Smog Towers",
                icon: "arrow.3.trianglepath", description: "Large-scale outdoor air filtration towers",
                category: .industry, aqiReductionPercent: 8, publicApproval: 0,
                status: .active, detail: "₹20 crore per tower, marginal impact (~8% in 1 km radius). Criticized as inefficient."),
    DelhiPolicy(id: "wfh", name: "Work From Home Advisory",
                icon: "house.fill", description: "Government advisory for WFH during severe pollution",
                category: .transport, aqiReductionPercent: 30, publicApproval: -10,
                status: .seasonal, detail: "Invoked during GRAP Stage IV. Cuts transport PM2.5 ~30% but disrupts economy."),
]

// MARK: - Splash screen facts for after profile selection

struct SplashFact: Identifiable {
    let id: Int
    let bigNumber: String
    let unit: String
    let headline: String
    let subtext: String
    let icon: String
    let color: Color
}

let splashFacts: [SplashFact] = [
    SplashFact(id: 0, bigNumber: "900+", unit: "AQI",
               headline: "Delhi, November 2025", subtext: "The air quality index broke past 900 — sensors hit their upper limit. Schools closed for weeks. Flights were diverted.",
               icon: "aqi.medium", color: .red),
    SplashFact(id: 1, bigNumber: "16×", unit: "WHO limit",
               headline: "Every single winter day", subtext: "Delhi's average winter PM2.5 of 250 µg/m³ is 16 times the WHO safe limit of 15 µg/m³. There is no safe level of exposure.",
               icon: "exclamationmark.triangle.fill", color: .orange),
    SplashFact(id: 2, bigNumber: "11.9", unit: "years",
               headline: "Life expectancy lost", subtext: "Delhiites lose an average of 11.9 years of life due to air pollution — more than smoking, alcohol, and road accidents combined.",
               icon: "heart.slash.fill", color: .purple),
    SplashFact(id: 3, bigNumber: "You", unit: "",
               headline: "can change what you breathe", subtext: "You can't fix Delhi's air alone. But the right choices — masks, timing, transport — can cut your exposure by up to 80%.",
               icon: "shield.checkered", color: .green),
]

// MARK: - GRAP Stages (Graded Response Action Plan)

struct GRAPStage: Identifiable {
    let id: Int
    let stage: String
    let aqiRange: String
    let severity: String
    let color: Color
    let icon: String
    let measures: [String]
    let realWorldNote: String
}

let grapStages: [GRAPStage] = [
    GRAPStage(
        id: 0,
        stage: "GRAP I",
        aqiRange: "AQI 201–300",
        severity: "Poor",
        color: .orange,
        icon: "exclamationmark.triangle.fill",
        measures: [
            "Water sprinkling on roads and construction sites",
            "Strict enforcement of dust control at demolition sites",
            "No open waste burning — violators fined ₹5,000+",
            "Diesel generators banned (except hospitals & emergencies)",
            "Traffic police deployed at congestion hotspots",
        ],
        realWorldNote: "Triggered ~40 times during winter 2025. These baseline measures are meant to be permanent but enforcement remains patchy."
    ),
    GRAPStage(
        id: 1,
        stage: "GRAP II",
        aqiRange: "AQI 301–400",
        severity: "Very Poor",
        color: .red,
        icon: "aqi.medium",
        measures: [
            "Parking fees hiked 3–4× to discourage private cars",
            "Daily road-sweeping with mechanical sweepers increased",
            "Coal and firewood use banned in restaurants and eateries",
            "Work-from-home advisory for government offices",
            "Enhanced public bus services on high-pollution routes",
        ],
        realWorldNote: "Activated multiple times in November–December 2025. Despite measures, Delhi's AQI stayed above 350 for 18 consecutive days."
    ),
    GRAPStage(
        id: 2,
        stage: "GRAP III",
        aqiRange: "AQI 401–450",
        severity: "Severe",
        color: Color(red: 0.6, green: 0, blue: 0.15),
        icon: "smoke.fill",
        measures: [
            "All construction and demolition activity halted city-wide",
            "BS-III petrol and BS-IV diesel vehicles banned from roads",
            "Primary schools switch to online classes",
            "Non-essential mining and stone-crushing suspended",
            "Anti-smog guns deployed at all major hotspots 24/7",
        ],
        realWorldNote: "In November 2025, GRAP III was invoked for 12 days straight. Over 50,000 construction workers lost daily wages."
    ),
    GRAPStage(
        id: 3,
        stage: "GRAP IV",
        aqiRange: "AQI 450+",
        severity: "Emergency",
        color: Color(red: 0.4, green: 0, blue: 0),
        icon: "exclamationmark.octagon.fill",
        measures: [
            "All schools closed — mandatory online-only classes",
            "50% of government staff work from home",
            "Entry of non-essential trucks into Delhi banned",
            "Emergency-only vehicle rule considered (odd-even possible)",
            "Public advisory: avoid all outdoor activity, stay indoors with purifiers",
        ],
        realWorldNote: "Triggered when AQI crossed 900+ in November 2025. Even with all measures active, relief only came when wind patterns changed days later."
    ),
]

// MARK: - City comparison data

struct CityComparison: Identifiable {
    let id = UUID()
    let city: String
    let flag: String
    let avgPM25: Double
}

let cityComparisons: [CityComparison] = [
    CityComparison(city: "Delhi", flag: "🇮🇳", avgPM25: 250),
    CityComparison(city: "Beijing", flag: "🇨🇳", avgPM25: 75),
    CityComparison(city: "Mumbai", flag: "🇮🇳", avgPM25: 60),
    CityComparison(city: "London", flag: "🇬🇧", avgPM25: 12),
    CityComparison(city: "New York", flag: "🇺🇸", avgPM25: 10),
    CityComparison(city: "Zurich", flag: "🇨🇭", avgPM25: 6),
]

// MARK: - Family tips

struct FamilyTip: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let detail: String
}

let familyTips: [FamilyTip] = [
    FamilyTip(icon: "facemask.fill", title: "Mask up outdoors",
              detail: "N95 masks filter 95% of PM2.5. Cloth masks filter almost nothing. Invest in certified N95s for the family."),
    FamilyTip(icon: "house.fill", title: "Seal your home",
              detail: "Keep windows shut during peak hours (7–9 AM, 6–9 PM). Use wet towels on window gaps."),
    FamilyTip(icon: "air.purifier.fill", title: "Run an air purifier",
              detail: "A HEPA purifier reduces indoor PM2.5 by 70%. Run it 24/7 in bedrooms during winter."),
    FamilyTip(icon: "clock.fill", title: "Time outdoor activities",
              detail: "1–4 PM has the lowest PM2.5. Avoid morning & evening rush hours for walks and exercise."),
    FamilyTip(icon: "tram.fill", title: "Choose Metro over car",
              detail: "Underground Metro cuts exposure by 65%. If driving, use AC on recirculation mode."),
    FamilyTip(icon: "figure.and.child.holdinghands", title: "Protect children extra",
              detail: "Kids breathe faster and absorb more toxins per kg. Limit outdoor play when AQI > 150."),
    FamilyTip(icon: "drop.fill", title: "Stay hydrated",
              detail: "Water helps flush toxins. Warm drinks with turmeric or ginger are natural anti-inflammatories."),
    FamilyTip(icon: "iphone", title: "Monitor AQI daily",
              detail: "Use CPCB or IQAir apps. PM2.5 > 150? Mask up. > 300? Stay indoors as much as possible."),
]

// MARK: - Score helpers

func scoreEmoji(_ score: Int) -> String {
    switch score {
    case 80...100: return "🛡️"
    case 60..<80:  return "👍"
    case 40..<60:  return "⚠️"
    case 20..<40:  return "😟"
    default:       return "🚨"
    }
}

func scoreLabel(_ score: Int) -> String {
    switch score {
    case 80...100: return "Well Protected"
    case 60..<80:  return "Good Start"
    case 40..<60:  return "Room to Improve"
    case 20..<40:  return "Barely Protected"
    default:       return "Unprotected"
    }
}

func scoreColor(_ score: Int) -> Color {
    switch score {
    case 80...100: return .green
    case 60..<80:  return .yellow
    case 40..<60:  return .orange
    case 20..<40:  return .red
    default:       return Color(red: 0.6, green: 0, blue: 0.15)
    }
}

// MARK: - Utility

func formatHour(_ h: Double) -> String {
    let hour = Int(h) % 24
    if hour == 0  { return "12 AM" }
    if hour == 12 { return "12 PM" }
    if hour < 12  { return "\(hour) AM" }
    return "\(hour - 12) PM"
}

func cigaretteString(_ count: Double) -> String {
    if count < 0.5 { return "< 1 cigarette" }
    if count < 1.5 { return "~1 cigarette" }
    return String(format: "%.0f cigarettes", count)
}
