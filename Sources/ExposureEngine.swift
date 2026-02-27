import Foundation

/// Pure computation engine – no UI dependencies.
/// Calculates cumulative PM2.5 dose from a routine + AQI curve.
struct ExposureEngine {

    // MARK: - AQI Curve Loading

    static func loadAQICurve() -> AQICurveData {
        return AQICurveData(
            description: "Typical Delhi winter day AQI (PM2.5  µg/m³) hourly averages",
            season: "winter",
            unit: "µg/m³ PM2.5",
            hourly: [
                AQIDataPoint(hour: 0,  pm25: 180),
                AQIDataPoint(hour: 1,  pm25: 170),
                AQIDataPoint(hour: 2,  pm25: 160),
                AQIDataPoint(hour: 3,  pm25: 155),
                AQIDataPoint(hour: 4,  pm25: 150),
                AQIDataPoint(hour: 5,  pm25: 160),
                AQIDataPoint(hour: 6,  pm25: 210),
                AQIDataPoint(hour: 7,  pm25: 280),
                AQIDataPoint(hour: 8,  pm25: 320),
                AQIDataPoint(hour: 9,  pm25: 300),
                AQIDataPoint(hour: 10, pm25: 250),
                AQIDataPoint(hour: 11, pm25: 200),
                AQIDataPoint(hour: 12, pm25: 180),
                AQIDataPoint(hour: 13, pm25: 170),
                AQIDataPoint(hour: 14, pm25: 165),
                AQIDataPoint(hour: 15, pm25: 170),
                AQIDataPoint(hour: 16, pm25: 190),
                AQIDataPoint(hour: 17, pm25: 260),
                AQIDataPoint(hour: 18, pm25: 340),
                AQIDataPoint(hour: 19, pm25: 360),
                AQIDataPoint(hour: 20, pm25: 330),
                AQIDataPoint(hour: 21, pm25: 290),
                AQIDataPoint(hour: 22, pm25: 240),
                AQIDataPoint(hour: 23, pm25: 200),
            ],
            who_24h_guideline: 15,
            india_naaqs_24h: 60
        )
    }

    /// Interpolate PM2.5 at any fractional hour
    static func pm25(at hour: Double, curve: AQICurveData) -> Double {
        let clamped = max(0, min(23.99, hour))
        let lo = Int(clamped)
        let hi = min(lo + 1, 23)
        let frac = clamped - Double(lo)

        let loVal = curve.hourly.first(where: { $0.hour == lo })?.pm25 ?? 200
        let hiVal = curve.hourly.first(where: { $0.hour == hi })?.pm25 ?? 200

        return loVal + (hiVal - loVal) * frac
    }

    // MARK: - Dose Calculation

    /// Standard adult breathing rate at rest ≈ 0.5 m³/h (500 L/h)
    private static let baseBreathingRate: Double = 0.5  // m³ per hour

    /// Indoor PM2.5 reduction factor (with closed windows)
    static let indoorFactor: Double = 0.4

    /// Indoor with air purifier factor
    static let purifierFactor: Double = 0.12

    /// Calculate dose for a single routine block in µg
    static func doseForBlock(
        _ block: RoutineBlock,
        profile: UserProfile,
        curve: AQICurveData,
        stepMinutes: Double = 15
    ) -> Double {
        var totalDose: Double = 0
        let stepHours = stepMinutes / 60.0
        var t = block.startHour

        while t < block.endHour {
            let ambient = pm25(at: t, curve: curve)
            var effective = ambient

            // Indoor reduction
            if block.activity.isIndoor {
                effective *= block.hasAirPurifier ? purifierFactor : indoorFactor
            }

            // Transport mode shielding
            if block.activity == .commute {
                effective *= block.transportMode.exposureFactor
            }

            // Mask filtration
            effective *= block.mask.passthrough

            // Breathing volume for this step
            let breathingVolume = baseBreathingRate
                * block.activity.exertionMultiplier
                * profile.breathingMultiplier
                * (block.activity == .commute ? block.transportMode.breathingMultiplier : 1.0)
                * stepHours

            // Dose = concentration × volume × sensitivity
            let stepDose = effective * breathingVolume * profile.sensitivityMultiplier
            totalDose += stepDose

            t += stepHours
        }

        return totalDose
    }

    // MARK: - Full Day Calculation

    static func calculate(
        routine: [RoutineBlock],
        profile: UserProfile,
        curve: AQICurveData
    ) -> ExposureResult {
        let stepMinutes: Double = 15
        let stepHours = stepMinutes / 60.0
        var hourlyExposures: [HourlyExposure] = []
        var cumulativeDose: Double = 0
        var blockDoses: [(UUID, Double)] = []

        for block in routine.sorted(by: { $0.startHour < $1.startHour }) {
            var blockDose: Double = 0
            var t = block.startHour

            while t < block.endHour {
                let ambient = pm25(at: t, curve: curve)
                var effective = ambient

                if block.activity.isIndoor {
                    effective *= block.hasAirPurifier ? purifierFactor : indoorFactor
                }
                if block.activity == .commute {
                    effective *= block.transportMode.exposureFactor
                }
                effective *= block.mask.passthrough

                let breathingVol = baseBreathingRate
                    * block.activity.exertionMultiplier
                    * profile.breathingMultiplier
                    * (block.activity == .commute ? block.transportMode.breathingMultiplier : 1.0)
                    * stepHours

                let dose = effective * breathingVol * profile.sensitivityMultiplier
                cumulativeDose += dose
                blockDose += dose

                hourlyExposures.append(HourlyExposure(
                    hour: t,
                    pm25Ambient: ambient,
                    pm25Effective: effective,
                    dose: dose,
                    activity: block.activity,
                    cumulative: cumulativeDose
                ))

                t += stepHours
            }

            blockDoses.append((block.id, blockDose))
        }

        // Worst block
        let worst = blockDoses.max(by: { $0.1 < $1.1 })

        // WHO comparison – WHO 24h guideline is 15 µg/m³ ambient.
        // Approximate "safe daily dose" for an adult breathing 12 m³/day: 15 × 12 = 180 µg
        let whoDailyDose = curve.who_24h_guideline * 12.0
        let whoRatio = cumulativeDose / whoDailyDose

        // Suggestion
        let suggestion = generateSuggestion(
            routine: routine,
            blockDoses: blockDoses,
            curve: curve
        )

        let yearly = yearlyProjection(dailyDose: cumulativeDose)

        return ExposureResult(
            hourlyBreakdown: hourlyExposures,
            totalDose: cumulativeDose,
            whoLimitRatio: whoRatio,
            worstBlockID: worst?.0,
            worstBlockDose: worst?.1 ?? 0,
            suggestedShift: suggestion,
            yearlyProjection: yearly
        )
    }

    // MARK: - Yearly Projection

    static func yearlyProjection(dailyDose: Double) -> YearlyProjection {
        let annualDoseMg = dailyDose * 365.0 / 1000.0
        // ~22 µg PM2.5 inhaled per cigarette (rough estimate)
        let cigarettes = dailyDose / 22.0
        let annualCigs = cigarettes * 365.0
        // Rough life expectancy impact: ~1.2 years per 10 µg/m³ chronic exposure
        // Average daily ambient ≈ totalDose / 12 m³ breathing
        let avgExposure = dailyDose / 12.0
        let lifeImpact = (avgExposure / 10.0) * 1.2

        return YearlyProjection(
            totalAnnualDose: annualDoseMg,
            cigaretteEquivalent: annualCigs,
            lifeExpectancyImpact: lifeImpact
        )
    }

    // MARK: - Smart Suggestion

    private static func generateSuggestion(
        routine: [RoutineBlock],
        blockDoses: [(UUID, Double)],
        curve: AQICurveData
    ) -> String {
        guard let worst = blockDoses.max(by: { $0.1 < $1.1 }),
              let worstBlock = routine.first(where: { $0.id == worst.0 })
        else { return "Add more indoor time to reduce exposure." }

        if worstBlock.activity == .commute {
            if worstBlock.transportMode != .metro {
                return "Switch your \(formatHour(worstBlock.startHour)) commute to Metro to cut that block's dose by ~65%."
            }
            return "Add an N95 mask during your \(formatHour(worstBlock.startHour)) commute."
        }

        if !worstBlock.activity.isIndoor && worstBlock.mask == .none {
            return "Wear an N95 during \(worstBlock.activity.displayName.lowercased()) at \(formatHour(worstBlock.startHour)) to cut dose by 70%."
        }

        if worstBlock.activity.isIndoor && !worstBlock.hasAirPurifier {
            return "Turn on an air purifier during \(worstBlock.activity.displayName.lowercased()) at \(formatHour(worstBlock.startHour))."
        }

        // Time shift suggestion
        let peakHours = curve.hourly.sorted(by: { $0.pm25 > $1.pm25 }).prefix(4).map(\.hour)
        let blockHour = Int(worstBlock.startHour)
        if peakHours.contains(blockHour) {
            return "Shift \(worstBlock.activity.displayName.lowercased()) from \(formatHour(worstBlock.startHour)) to early afternoon when AQI is lower."
        }

        return "Consider reducing outdoor time or adding mask protection."
    }

    // MARK: - Fallback

    private static func fallbackCurve() -> AQICurveData {
        let hourly = (0...23).map { AQIDataPoint(hour: $0, pm25: 200) }
        return AQICurveData(
            description: "Fallback",
            season: "winter",
            unit: "µg/m³",
            hourly: hourly,
            who_24h_guideline: 15,
            india_naaqs_24h: 60
        )
    }
}
