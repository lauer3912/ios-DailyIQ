import UIKit
import SnapKit

// MARK: - Shared building blocks
//
// A small UIKit design system so every screen shares one surface, one type
// scale and one set of controls. Lives beside the views (not in Theme) because
// these are real views, not tokens.

/// A view whose backing layer is a gradient.
final class GradientView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    var gradientLayer: CAGradientLayer { layer as! CAGradientLayer }

    init(colors: [UIColor],
         start: CGPoint = CGPoint(x: 0, y: 0),
         end: CGPoint = CGPoint(x: 1, y: 1)) {
        super.init(frame: .zero)
        gradientLayer.colors = colors.map(\.cgColor)
        gradientLayer.startPoint = start
        gradientLayer.endPoint = end
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}

/// Page-level layout constants shared by every scroll screen.
enum PageLayout {
    /// Caps content on iPad and in landscape so cards do not stretch edge to
    /// edge across a 13-inch display.
    static let readableWidth: CGFloat = 760
}

// MARK: - Card

/// Grouped card: 22pt continuous corners, system surface, 18pt inner padding.
class CardView: UIView {

    /// Add subviews here; it is inset by `padding`.
    let content = UIView()

    private var backgroundGradient: GradientView?

    init(padding: UIEdgeInsets = UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18)) {
        super.init(frame: .zero)

        backgroundColor = Theme.Colors.surface
        layer.cornerRadius = Theme.CornerRadius.card
        layer.cornerCurve = .continuous
        clipsToBounds = false

        addSubview(content)
        content.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(padding)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Turns the card into a gradient surface (the dark focus hero, Pro hero).
    @discardableResult
    func applyGradient(
        _ colors: [UIColor],
        start: CGPoint = CGPoint(x: 0, y: 0),
        end: CGPoint = CGPoint(x: 1, y: 1),
        border: UIColor? = UIColor.white.withAlphaComponent(0.10)
    ) -> GradientView {
        let gradient = GradientView(colors: colors, start: start, end: end)
        gradient.layer.cornerRadius = Theme.CornerRadius.card
        gradient.layer.cornerCurve = .continuous
        gradient.clipsToBounds = true
        insertSubview(gradient, at: 0)
        gradient.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        if let border {
            layer.borderWidth = 1
            layer.borderColor = border.cgColor
        }
        backgroundColor = .clear
        backgroundGradient = gradient
        return gradient
    }

    /// A soft accent wash, used for the AI card.
    func applyTint(_ tint: UIColor, alpha: CGFloat = 0.10) {
        backgroundColor = tint.withAlphaComponent(alpha)
    }
}

// MARK: - Labels

enum UIFactory {
    static func label(
        _ text: String? = nil,
        font: UIFont,
        color: UIColor,
        lines: Int = 1,
        alignment: NSTextAlignment = .natural
    ) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = font
        label.textColor = color
        label.numberOfLines = lines
        label.textAlignment = alignment
        label.adjustsFontForContentSizeCategory = true
        return label
    }

    /// Uppercase, letter-spaced caption used above values and sections.
    static func eyebrow(_ text: String, color: UIColor = Theme.Colors.textSecondary) -> UILabel {
        let label = label(font: Theme.Typography.eyebrow(), color: color)
        label.attributedText = NSAttributedString(
            string: text.uppercased(),
            attributes: [
                .font: Theme.Typography.eyebrow(),
                .foregroundColor: color,
                .kern: 0.9
            ]
        )
        return label
    }

    static func icon(
        _ symbol: String,
        size: CGFloat = 16,
        weight: UIImage.SymbolWeight = .semibold,
        tint: UIColor
    ) -> UIImageView {
        let view = UIImageView(image: UIImage(
            systemName: symbol,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: weight)
        ))
        view.tintColor = tint
        view.contentMode = .scaleAspectFit
        return view
    }
}

// MARK: - Section header

/// Title + optional subtitle with a trailing text action.
final class SectionHeaderView: UIView {

    private let titleLabel = UIFactory.label(font: Theme.Typography.heading2(), color: Theme.Colors.textPrimary)
    private let subtitleLabel = UIFactory.label(font: Theme.Typography.caption(), color: Theme.Colors.textSecondary)
    private let actionButton = UIButton(type: .system)

    private var onAction: (() -> Void)?

    init(title: String, subtitle: String? = nil, actionTitle: String? = nil, onAction: (() -> Void)? = nil) {
        super.init(frame: .zero)
        self.onAction = onAction

        titleLabel.text = title
        titleLabel.accessibilityTraits = .header

        let textStack = UIStackView(arrangedSubviews: [titleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .leading

        if let subtitle, !subtitle.isEmpty {
            subtitleLabel.text = subtitle
            textStack.addArrangedSubview(subtitleLabel)
        }

        actionButton.setTitleColor(Theme.Colors.primary, for: .normal)
        actionButton.titleLabel?.font = Theme.Typography.captionBold()
        actionButton.addTarget(self, action: #selector(actionTapped), for: .touchUpInside)
        actionButton.isHidden = actionTitle == nil
        actionButton.setTitle(actionTitle, for: .normal)
        actionButton.setContentHuggingPriority(.required, for: .horizontal)

        [textStack, actionButton].forEach { addSubview($0) }
        textStack.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview()
            make.trailing.lessThanOrEqualTo(actionButton.snp.leading).offset(-Theme.Spacing.sm)
        }
        actionButton.snp.makeConstraints { make in
            make.trailing.centerY.equalToSuperview()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setSubtitle(_ text: String?) {
        subtitleLabel.text = text
    }

    @objc private func actionTapped() {
        HapticManager.shared.selection()
        onAction?()
    }
}

// MARK: - Icon badge

/// Rounded-square tinted glyph, the habit-row treatment from VitaMind.
final class IconBadgeView: UIView {

    init(symbol: String, tint: UIColor, size: CGFloat = 38, filled: Bool = false) {
        super.init(frame: .zero)

        let icon = UIFactory.icon(symbol, size: filled ? size * 0.42 : size * 0.40, tint: filled ? .white : tint)
        addSubview(icon)
        icon.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }

        layer.cornerRadius = size * 0.28
        layer.cornerCurve = .continuous

        if filled {
            let gradient = GradientView(colors: [tint, tint.withAlphaComponent(0.72)])
            gradient.layer.cornerRadius = size * 0.28
            gradient.layer.cornerCurve = .continuous
            gradient.clipsToBounds = true
            insertSubview(gradient, at: 0)
            gradient.snp.makeConstraints { make in
                make.edges.equalToSuperview()
            }
            layer.borderWidth = 1
            layer.borderColor = UIColor.white.withAlphaComponent(0.22).cgColor
        } else {
            backgroundColor = tint.withAlphaComponent(0.14)
        }

        snp.makeConstraints { make in
            make.width.height.equalTo(size)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - Stat row

/// Big rounded value with a caption below, used in threes under a hero.
final class StatItemView: UIView {

    private let valueLabel = UIFactory.label(
        font: Theme.Typography.statNumber(24),
        color: Theme.Colors.textPrimary,
        alignment: .center
    )
    private let captionLabel = UIFactory.label(
        font: Theme.Typography.caption(),
        color: Theme.Colors.textSecondary,
        alignment: .center
    )

    init(value: String, caption: String) {
        super.init(frame: .zero)

        valueLabel.text = value
        captionLabel.text = caption
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.7

        let stack = UIStackView(arrangedSubviews: [valueLabel, captionLabel])
        stack.axis = .vertical
        stack.spacing = 2
        stack.alignment = .fill
        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        isAccessibilityElement = true
        accessibilityLabel = "\(caption): \(value)"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(value: String, caption: String? = nil) {
        valueLabel.text = value
        if let caption { captionLabel.text = caption }
        accessibilityLabel = "\(captionLabel.text ?? ""): \(value)"
    }
}

/// Two to four equal-width stats, the way Apple Health lines up its summary.
final class StatRowView: UIView {

    private let stack = UIStackView()
    private(set) var items: [StatItemView] = []

    init(values: [(String, String)]) {
        super.init(frame: .zero)

        stack.axis = .horizontal
        stack.distribution = .fill
        stack.alignment = .fill

        for pair in values {
            let item = StatItemView(value: pair.0, caption: pair.1)
            items.append(item)
            stack.addArrangedSubview(item)
            if let first = items.first {
                item.snp.makeConstraints { make in
                    make.width.equalTo(first)
                }
            }
        }

        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        snp.makeConstraints { $0.height.greaterThanOrEqualTo(46) }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(_ values: [(String, String)]) {
        for (index, pair) in values.enumerated() where index < items.count {
            items[index].update(value: pair.0, caption: pair.1)
        }
    }
}

// MARK: - Progress capsule

/// Thin capsule progress bar (Health-style), not a UIProgressView.
final class ProgressCapsule: UIView {

    private let track = UIView()
    private let fill = UIView()
    private var fillWidth: Constraint?

    var progress: Double = 0 {
        didSet { updateFill() }
    }

    init(tint: UIColor = Theme.Colors.primary, height: CGFloat = 6) {
        super.init(frame: .zero)

        track.backgroundColor = Theme.Colors.surfaceSunken
        track.layer.cornerRadius = height / 2
        track.layer.cornerCurve = .continuous

        fill.backgroundColor = tint
        fill.layer.cornerRadius = height / 2
        fill.layer.cornerCurve = .continuous

        addSubview(track)
        track.addSubview(fill)

        track.snp.makeConstraints { make in
            make.edges.equalToSuperview()
            make.height.equalTo(height)
        }
        fill.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview()
            fillWidth = make.width.equalTo(0).constraint
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateFill()
    }

    private func updateFill() {
        guard bounds.width > 0 else { return }
        let clamped = min(max(progress, 0), 1)
        fillWidth?.update(offset: max(6, track.bounds.width * clamped))
    }
}

// MARK: - Buttons

/// Filled emerald capsule button with a soft shadow.
final class PrimaryButton: UIButton {

    private let gradient = GradientView(colors: Theme.Gradients.primary)

    init(title: String, symbol: String? = nil) {
        super.init(frame: .zero)

        gradient.isUserInteractionEnabled = false
        gradient.layer.cornerRadius = Theme.CornerRadius.button
        gradient.layer.cornerCurve = .continuous
        gradient.clipsToBounds = true

        var config = UIButton.Configuration.plain()
        config.title = title
        config.baseForegroundColor = Theme.Colors.onPrimary
        config.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 20, bottom: 14, trailing: 20)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = Theme.Typography.bodyBold()
            return outgoing
        }
        if let symbol {
            config.image = UIImage(systemName: symbol)
            config.imagePadding = 8
            config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        }
        configuration = config

        // `configuration` installs its own content view as subview 0, so the
        // gradient has to go in afterwards and then be sent to the back —
        // otherwise it covers the title.
        insertSubview(gradient, at: 0)
        gradient.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        sendSubviewToBack(gradient)

        layer.cornerRadius = Theme.CornerRadius.button
        Theme.Shadow.button(self)

        snp.makeConstraints { $0.height.greaterThanOrEqualTo(50) }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// Circular icon button on a translucent fill.
final class CircleIconButton: UIButton {

    init(symbol: String, tint: UIColor = Theme.Colors.primary, size: CGFloat = 40, background: UIColor? = nil) {
        super.init(frame: .zero)

        let config = UIImage.SymbolConfiguration(pointSize: size * 0.40, weight: .semibold)
        setImage(UIImage(systemName: symbol, withConfiguration: config), for: .normal)
        tintColor = tint
        backgroundColor = background ?? tint.withAlphaComponent(0.12)
        layer.cornerRadius = size / 2
        layer.cornerCurve = .continuous

        snp.makeConstraints { make in
            make.width.height.equalTo(size)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - Divider

final class HairlineView: UIView {
    init(color: UIColor = Theme.Colors.separator) {
        super.init(frame: .zero)
        backgroundColor = color
        snp.makeConstraints { $0.height.equalTo(1 / UIScreen.main.scale) }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - Empty state

/// Quiet, centred empty state inside a card.
final class EmptyStateView: UIView {

    init(symbol: String, title: String, message: String, actionTitle: String? = nil) {
        super.init(frame: .zero)

        let badge = IconBadgeView(symbol: symbol, tint: Theme.Colors.primary, size: 54)
        let titleLabel = UIFactory.label(
            title,
            font: Theme.Typography.heading3(),
            color: Theme.Colors.textPrimary,
            lines: 0,
            alignment: .center
        )
        let messageLabel = UIFactory.label(
            message,
            font: Theme.Typography.caption(),
            color: Theme.Colors.textSecondary,
            lines: 0,
            alignment: .center
        )

        let stack = UIStackView(arrangedSubviews: [badge, titleLabel, messageLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = Theme.Spacing.sm
        stack.setCustomSpacing(Theme.Spacing.md, after: badge)

        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.top.bottom.equalToSuperview().inset(Theme.Spacing.xl)
            make.leading.trailing.equalToSuperview().inset(Theme.Spacing.md)
            make.centerX.equalToSuperview()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - Screen header

/// Shared page header: eyebrow, large title, optional trailing control.
final class ScreenHeaderView: UIView {

    let eyebrowLabel = UIFactory.eyebrow("")
    let titleLabel = UIFactory.label(font: Theme.Typography.heading1(), color: Theme.Colors.textPrimary)

    init(title: String, eyebrow: String? = nil, trailing: UIView? = nil) {
        super.init(frame: .zero)

        titleLabel.text = title
        titleLabel.accessibilityTraits = .header
        titleLabel.accessibilityLabel = title

        let stack = UIStackView(arrangedSubviews: [eyebrowLabel, titleLabel])
        stack.axis = .vertical
        stack.spacing = 2
        stack.alignment = .leading

        eyebrowLabel.isHidden = eyebrow == nil
        if let eyebrow { eyebrowLabel.attributedText = UIFactory.eyebrow(eyebrow).attributedText }

        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview()
        }

        if let trailing {
            addSubview(trailing)
            trailing.snp.makeConstraints { make in
                make.trailing.centerY.equalToSuperview()
            }
            stack.snp.makeConstraints { make in
                make.trailing.lessThanOrEqualTo(trailing.snp.leading).offset(-Theme.Spacing.sm)
            }
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
