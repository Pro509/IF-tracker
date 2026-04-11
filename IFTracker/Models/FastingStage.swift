// FastingStage.swift
// IFTracker
//
// Pure Swift value type describing each biological stage of a fast.
// No persistence layer — stages are entirely defined in code.

import Foundation

struct FastingStage: Identifiable, Equatable {
    let id: Int
    let thresholdHours: Double
    let name: String
    let icon: String               // SF Symbol name
    let shortDescription: String
    let detailDescription: String
    let gradientColors: [String]   // Color asset / system-color names for gradients

    // MARK: - All stages ordered by threshold

    static let all: [FastingStage] = [
        FastingStage(
            id: 0,
            thresholdHours: 0,
            name: "Fed State",
            icon: "fork.knife",
            shortDescription: "Your body is processing food",
            detailDescription: "Your body uses glucose from your last meal as primary fuel. Insulin is elevated, signalling cells to absorb glucose from the bloodstream. The liver stores excess glucose as glycogen. Digestion is active and energy is abundant, but fat oxidation is minimal while insulin remains high.",
            gradientColors: ["blue", "indigo"]
        ),
        FastingStage(
            id: 1,
            thresholdHours: 4,
            name: "Early Fasting",
            icon: "moon.stars.fill",
            shortDescription: "Insulin falling, glycogen depleting",
            detailDescription: "Insulin levels begin to fall as the last meal is fully absorbed. The body shifts from using dietary glucose to drawing on glycogen stored in the liver and muscles. Blood-sugar stabilises and glucagon rises to maintain it. Fat cells begin releasing small amounts of fatty acids into the bloodstream as a supplementary fuel source.",
            gradientColors: ["blue", "indigo"]
        ),
        FastingStage(
            id: 2,
            thresholdHours: 8,
            name: "Fat Burning",
            icon: "flame.fill",
            shortDescription: "Liver glycogen nearly depleted",
            detailDescription: "Liver glycogen stores are largely exhausted. Glucagon and adrenaline signal adipose tissue to accelerate lipolysis — the breakdown of stored triglycerides into free fatty acids. These fatty acids travel to the liver, muscles, and heart as a major energy source. Insulin is low, enabling robust fat oxidation. Many people experience heightened mental clarity and steady energy during this phase.",
            gradientColors: ["orange", "yellow"]
        ),
        FastingStage(
            id: 3,
            thresholdHours: 12,
            name: "Ketosis Begins",
            icon: "bolt.fill",
            shortDescription: "Ketone bodies entering bloodstream",
            detailDescription: "The liver, flooded with fatty acids, begins producing ketone bodies — beta-hydroxybutyrate, acetoacetate, and acetone. These water-soluble molecules cross the blood-brain barrier and provide an efficient alternative fuel for the brain and heart. Blood ketone levels are measurable (0.5–1.5 mmol/L). Appetite often decreases as ghrelin stabilises, and many people report sustained, jitter-free energy.",
            gradientColors: ["orange", "red"]
        ),
        FastingStage(
            id: 4,
            thresholdHours: 16,
            name: "Autophagy",
            icon: "arrow.triangle.2.circlepath",
            shortDescription: "Cellular recycling activated",
            detailDescription: "Low insulin and elevated AMP-kinase signalling activate autophagy — the cell's self-cleaning process. Damaged organelles, misfolded proteins, and cellular debris are engulfed and recycled into amino acids and energy substrates. This process is linked to longevity, reduced inflammation, and protection against neurodegenerative conditions. AMPK and SIRT1 pathways are upregulated, promoting cellular repair and metabolic efficiency.",
            gradientColors: ["purple", "indigo"]
        ),
        FastingStage(
            id: 5,
            thresholdHours: 24,
            name: "Deep Ketosis",
            icon: "brain.head.profile",
            shortDescription: "Brain running primarily on ketones",
            detailDescription: "Blood ketone levels reach 1.5–3 mmol/L or higher. The brain now derives the majority of its energy from beta-hydroxybutyrate. This metabolic state is associated with reduced neuroinflammation, improved cognitive focus, and neuroprotective effects. Insulin is at its nadir; gluconeogenesis maintains blood glucose within normal range using amino acids and glycerol. Autophagy is running at peak intensity.",
            gradientColors: ["indigo", "purple"]
        ),
        FastingStage(
            id: 6,
            thresholdHours: 36,
            name: "Growth Hormone Surge",
            icon: "arrow.up.forward.circle.fill",
            shortDescription: "GH levels up to 5x baseline",
            detailDescription: "Studies show growth hormone secretion can increase up to five-fold during extended fasting. This surge promotes lean muscle preservation and accelerates fat mobilisation. The combination of high GH and low insulin creates a strongly anabolic hormonal environment that protects muscle mass even as fat continues to be consumed. Cellular regeneration and immune system remodelling are also occurring at an elevated rate.",
            gradientColors: ["green", "teal"]
        ),
        FastingStage(
            id: 7,
            thresholdHours: 48,
            name: "Extended Fast",
            icon: "staroflife.fill",
            shortDescription: "Consult a doctor before continuing",
            detailDescription: "You are in an extended fast beyond 48 hours. At this stage, profound metabolic and immunological changes are occurring, including significant stem-cell regeneration of the immune system. This territory requires medical supervision. Electrolyte balance — particularly sodium, potassium, and magnesium — is critical. Do not continue without consulting a qualified healthcare professional, especially if you take medication or have any underlying conditions.",
            gradientColors: ["red", "orange"]
        )
    ]

    // MARK: - Lookup helpers

    /// Returns the current fasting stage for the given elapsed hours.
    static func stage(for hours: Double) -> FastingStage {
        // Walk backwards through stages to find the highest threshold that hours has passed.
        for stage in all.reversed() where hours >= stage.thresholdHours {
            return stage
        }
        return all[0]
    }

    /// Returns the next stage after the one corresponding to the given elapsed hours,
    /// or nil if already at the last stage.
    static func nextStage(after hours: Double) -> FastingStage? {
        let current = stage(for: hours)
        guard let currentIndex = all.firstIndex(where: { $0.id == current.id }) else {
            return nil
        }
        let nextIndex = currentIndex + 1
        guard nextIndex < all.count else { return nil }
        return all[nextIndex]
    }

    /// Returns the number of hours remaining until the next stage,
    /// or nil if already at the last stage.
    static func hoursUntilNext(from hours: Double) -> Double? {
        guard let next = nextStage(after: hours) else { return nil }
        let remaining = next.thresholdHours - hours
        return max(0, remaining)
    }
}
