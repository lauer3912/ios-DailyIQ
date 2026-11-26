import UIKit

// MARK: - Design tokens
//
// DailyIQ 2.0 visual language, modelled on VitaMindGo:
//
//   • Apple-native foundations: semantic system colours for chrome, so light,
//     dark, Increase Contrast and accessibility settings are handled by iOS.
//   • SF Pro with Dynamic Type-friendly text styles; rounded numerals only
//     where a number is the hero (energy ring, timer, scores).
//   • One grouped background, cards at 22pt continuous radius, generous
//     whitespace, and a single emerald brand gradient.
//
// Brand colours are fixed; chrome comes from system semantics.

enum Theme {

    // MARK: - Colors

    enum Colors {
        // ── Brand ────────────────────────────────────────────────────────
        /// Deep emerald: AA on white in light, bright enough on near-black.
        static let primary = UIColor(lightHex: "0B7A5B", darkHex: "4CD9A9")
        static let primaryBright = UIColor(lightHex: "12A594", darkHex: "6EE7C8")
        /// Content placed on a primary-filled surface.
        static let onPrimary = UIColor(lightHex: "FFFFFF", darkHex: "06120D")
        static let secondary = UIColor(lightHex: "C2410C", darkHex: "FF9F6B")
        static let accent = UIColor(lightHex: "8A5A00", darkHex: "FFD166")

        // ── Chrome (system semantic) ─────────────────────────────────────
        static let bgPrimary = UIColor.systemGroupedBackground
        static let surface = UIColor.secondarySystemGroupedBackground
        static let surfaceSunken = UIColor.tertiarySystemFill
        static let fill = UIColor.quaternarySystemFill
        static let separator = UIColor.separator
        static let border = UIColor.separator.withAlphaComponent(0.55)

        static let textPrimary = UIColor.label
        static let textSecondary = UIColor.secondaryLabel
        static let textTertiary = UIColor.tertiaryLabel

        // ── Status ───────────────────────────────────────────────────────
        static let success = UIColor.systemGreen
        static let warning = UIColor.systemOrange
        static let destructive = UIColor.systemRed
        static let info = UIColor.systemBlue

        // ── Data categories (stable across themes) ───────────────────────
        static let dataGreen = UIColor.systemGreen
        static let dataIndigo = UIColor.systemIndigo
        static let dataPink = UIColor.systemPink
        static let dataTeal = UIColor.systemTeal
        static let dataPurple = UIColor.systemPurple
        static let dataOrange = UIColor.systemOrange

        // ── Hero surface ─────────────────────────────────────────────────
        /// The deep green focus card, the one dark surface in a light app.
        static let heroTop = UIColor(lightHex: "0C3B31", darkHex: "0E4A3D")
        static let heroBottom = UIColor(lightHex: "06100D", darkHex: "06120E")
        /// Mint call-to-action inside the hero card.
        static let heroAction = UIColor(hex: "5CE0B4")

    }

    // MARK: - Gradients

    enum Gradients {
        static var primary: [UIColor] { [Colors.primary, Colors.primaryBright] }
        static var hero: [UIColor] { [Colors.heroTop, Colors.heroBottom] }
    }

    // MARK: - Spacing

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 14
        static let lg: CGFloat = 20
        static let xl: CGFloat = 28
        static let xxl: CGFloat = 40
        /// Standard page inset.
        static let page: CGFloat = 20
    }

    // MARK: - Corner Radius

    enum CornerRadius {
        static let small: CGFloat = 10
        static let button: CGFloat = 16
        static let card: CGFloat = 22
        static let large: CGFloat = 28
        static let pill: CGFloat = 999
    }

    // MARK: - Shadows

    enum Shadow {
        /// Cards sit on a grouped background with almost no lift.
        static func card(_ view: UIView) {
            view.layer.shadowColor = UIColor.black.cgColor
            view.layer.shadowOffset = CGSize(width: 0, height: 3)
            view.layer.shadowRadius = 10
            view.layer.shadowOpacity = 0.05
        }

        static func button(_ view: UIView) {
            view.layer.shadowColor = UIColor.black.cgColor
            view.layer.shadowOffset = CGSize(width: 0, height: 4)
            view.layer.shadowRadius = 10
            view.layer.shadowOpacity = 0.16
        }
    }

    // MARK: - Typography
    //
    // System text styles so Dynamic Type keeps working. Rounded faces are for
    // hero numerals only, the way Apple Activity treats its rings.

    enum Typography {
        static func display() -> UIFont {
            .systemFont(ofSize: 34, weight: .bold)
        }

        static func heading1() -> UIFont {
            .systemFont(ofSize: 30, weight: .bold)
        }

        static func heading2() -> UIFont {
            .systemFont(ofSize: 20, weight: .semibold)
        }

        static func heading3() -> UIFont {
            .systemFont(ofSize: 17, weight: .semibold)
        }

        static func body() -> UIFont {
            .systemFont(ofSize: 16, weight: .regular)
        }

        static func bodyBold() -> UIFont {
            .systemFont(ofSize: 16, weight: .semibold)
        }

        static func caption() -> UIFont {
            .systemFont(ofSize: 13, weight: .regular)
        }

        static func captionBold() -> UIFont {
            .systemFont(ofSize: 13, weight: .semibold)
        }

        /// Small sentence-case section caption above a value.
        static func eyebrow() -> UIFont {
            .systemFont(ofSize: 12, weight: .semibold)
        }

        /// Hero numeral: rounded, tabular by default in labels that need it.
        static func statNumber(_ size: CGFloat = 30) -> UIFont {
            .systemFont(ofSize: size, weight: .bold).withDesign(.rounded)
                ?? .systemFont(ofSize: size, weight: .bold)
        }

        /// Rounded, monospaced digits for timers and clock values.
        static func timer(_ size: CGFloat = 40) -> UIFont {
            let digits = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .bold)
            return digits.withDesign(.rounded) ?? digits
        }

        static func mono() -> UIFont {
            .monospacedDigitSystemFont(ofSize: 16, weight: .semibold)
        }

        static func tabBar() -> UIFont {
            .systemFont(ofSize: 10, weight: .medium)
        }
    }
}

// MARK: - Font helpers

extension UIFont {
    func withDesign(_ design: UIFontDescriptor.SystemDesign) -> UIFont? {
        guard let descriptor = fontDescriptor.withDesign(design) else { return nil }
        return UIFont(descriptor: descriptor, size: pointSize)
    }

}

// MARK: - UIColor Extensions

extension UIColor {
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: CGFloat(a) / 255
        )
    }

    /// Dynamic colour that swaps between a light and a dark variant.
    convenience init(lightHex: String, darkHex: String) {
        let light = UIColor(hex: lightHex)
        let dark = UIColor(hex: darkHex)
        self.init { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        }
    }
}
