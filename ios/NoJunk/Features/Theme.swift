import SwiftUI

enum Theme {
    /// Primary brand colour, #ED2939. Also the app's AccentColor.
    static let brand = Color(red: 0xED / 255, green: 0x29 / 255, blue: 0x39 / 255)
    /// Secondary brand colour, a light rose (#FDE8EA), for tinted backgrounds.
    static let brandSoft = Color(red: 0xFD / 255, green: 0xE8 / 255, blue: 0xEA / 255)
    // Verdict colours stay traffic-light so Good never looks like the red brand.
    static let good = Color(red: 0x1F / 255, green: 0x9D / 255, blue: 0x5B / 255)
    static let bad = Color(red: 0xE8 / 255, green: 0x95 / 255, blue: 0x2B / 255)
    static let ugly = Color(red: 0xB3 / 255, green: 0x12 / 255, blue: 0x1F / 255)
    /// Red for bars (score breakdown and nutrition), #FF0800.
    static let barRed = Color(red: 0xFF / 255, green: 0x08 / 255, blue: 0x00 / 255)
    /// Orange for bars (score breakdown and nutrition), #FF4F00.
    static let barOrange = Color(red: 0xFF / 255, green: 0x4F / 255, blue: 0x00 / 255)
    static let limited = Color(red: 0xE6 / 255, green: 0xC2 / 255, blue: 0x2E / 255)
}

extension Verdict {
    var color: Color {
        switch self {
        case .good: Theme.good
        case .bad: Theme.bad
        case .ugly: Theme.ugly
        }
    }
}

extension Verdict {
    /// Same as `color`, but bars use the brighter bar red and orange.
    var barColor: Color {
        switch self {
        case .good: color
        case .bad: Theme.barOrange
        case .ugly: Theme.barRed
        }
    }
}

extension Risk {
    var color: Color {
        switch self {
        case .none: Theme.good
        case .limited: Theme.limited
        case .moderate: Theme.bad
        case .high: Theme.ugly
        }
    }
}

/// Circular score gauge, e.g. "18 /100" in red.
struct ScoreRing: View {
    let score: Int
    let verdict: Verdict
    var size: CGFloat = 112
    var lineWidth: CGFloat = 11

    var body: some View {
        ZStack {
            Circle().stroke(verdict.color.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(max(score, 2)) / 100)
                .stroke(verdict.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(score)")
                    .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                if size >= 80 {
                    Text("/100").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(verdict.title), \(score) out of 100")
    }
}

/// Small filled circle with the score inside, for lists.
struct ScoreBadge: View {
    let score: Int
    let verdict: Verdict

    var body: some View {
        Text("\(score)")
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(.white)
            .frame(width: 40, height: 40)
            .background(verdict.color, in: Circle())
            .accessibilityLabel("\(verdict.title), \(score) out of 100")
    }
}

extension NutrientLevels.Tone {
    var color: Color {
        switch self {
        case .good: Theme.good
        case .caution: Theme.barOrange
        case .bad: Theme.barRed
        case .neutral: Color(.systemGray3)
        }
    }
}

/// Thick rounded bar, e.g. a score out of 100 or a share of the daily intake.
struct MeterBar: View {
    /// 0...1; values above 1 fill the bar.
    let fraction: Double
    let color: Color
    var height: CGFloat = 12

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.16))
                Capsule().fill(color)
                    .frame(width: max(height, geo.size.width * min(max(fraction, 0), 1)))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}
