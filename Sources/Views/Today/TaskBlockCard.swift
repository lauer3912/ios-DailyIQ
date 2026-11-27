import UIKit
import SnapKit

/// One row of the day's schedule: time, category, title, and the two actions.
/// It sits inside a grouped card, so it has no surface of its own.
final class TaskBlockCard: UIView {

    var onComplete: (() -> Void)?
    var onDefer: (() -> Void)?

    private let taskBlock: TaskBlock

    private let titleLabel = UIFactory.label(font: Theme.Typography.bodyBold(), color: Theme.Colors.textPrimary)
    private let metaLabel = UIFactory.label(font: Theme.Typography.caption(), color: Theme.Colors.textSecondary)
    private let checkButton = UIButton(type: .system)
    private let deferButton = UIButton(type: .system)

    init(taskBlock: TaskBlock) {
        self.taskBlock = taskBlock
        super.init(frame: .zero)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        backgroundColor = .clear

        let isDone = taskBlock.task.status == .completed

        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm"
        // The time lives in the meta line so the title keeps the full width.
        metaLabel.text = "\(formatter.string(from: taskBlock.startTime))–\(formatter.string(from: taskBlock.endTime)) · \(taskBlock.task.estimatedMinutes) min · \(taskBlock.task.category.displayName)"
        metaLabel.lineBreakMode = .byTruncatingTail

        let badge = IconBadgeView(
            symbol: taskBlock.task.category.iconName,
            tint: tint(for: taskBlock.task.category),
            size: 36
        )

        titleLabel.numberOfLines = 2
        titleLabel.attributedText = NSAttributedString(
            string: taskBlock.task.title,
            attributes: [
                .font: Theme.Typography.bodyBold(),
                .foregroundColor: isDone ? Theme.Colors.textTertiary : Theme.Colors.textPrimary,
                .strikethroughStyle: isDone ? NSUnderlineStyle.single.rawValue : 0,
                .strikethroughColor: Theme.Colors.textTertiary
            ]
        )
        titleLabel.accessibilityLabel = "Task: \(taskBlock.task.title)"

        let textColumn = UIStackView(arrangedSubviews: [titleLabel, metaLabel])
        textColumn.axis = .vertical
        textColumn.spacing = 1
        textColumn.alignment = .fill

        let checkConfig = UIImage.SymbolConfiguration(pointSize: 22, weight: .regular)
        checkButton.setImage(
            UIImage(systemName: isDone ? "checkmark.circle.fill" : "circle", withConfiguration: checkConfig),
            for: .normal
        )
        checkButton.tintColor = isDone ? Theme.Colors.success : Theme.Colors.textTertiary
        checkButton.addTarget(self, action: #selector(completeTapped), for: .touchUpInside)
        checkButton.accessibilityLabel = isDone ? "Completed" : "Mark task complete"
        checkButton.accessibilityHint = "Double tap to mark this task as complete"
        checkButton.accessibilityTraits = .button
        checkButton.isEnabled = !isDone

        let deferConfig = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        deferButton.setImage(
            UIImage(systemName: "clock.arrow.circlepath", withConfiguration: deferConfig),
            for: .normal
        )
        deferButton.tintColor = Theme.Colors.textTertiary
        deferButton.addTarget(self, action: #selector(deferTapped), for: .touchUpInside)
        deferButton.accessibilityLabel = "Defer task"
        deferButton.accessibilityHint = "Double tap to move this task to tomorrow"
        deferButton.accessibilityTraits = .button
        deferButton.isEnabled = !isDone

        let actions = UIStackView(arrangedSubviews: [checkButton, deferButton])
        actions.axis = .vertical
        actions.spacing = 4
        actions.alignment = .center

        [badge, textColumn, actions].forEach { addSubview($0) }

        badge.snp.makeConstraints { make in
            make.leading.equalToSuperview()
            make.centerY.equalToSuperview()
        }

        textColumn.snp.makeConstraints { make in
            make.leading.equalTo(badge.snp.trailing).offset(Theme.Spacing.md)
            make.centerY.equalToSuperview()
            make.top.greaterThanOrEqualToSuperview()
            make.bottom.lessThanOrEqualToSuperview()
        }

        actions.snp.makeConstraints { make in
            make.trailing.equalToSuperview()
            make.centerY.equalToSuperview()
            make.leading.greaterThanOrEqualTo(textColumn.snp.trailing).offset(Theme.Spacing.sm)
        }

        checkButton.snp.makeConstraints { $0.width.height.equalTo(28) }
        deferButton.snp.makeConstraints { $0.width.height.equalTo(28) }

        snp.makeConstraints { make in
            make.height.greaterThanOrEqualTo(68)
        }

        isAccessibilityElement = false
    }

    private func tint(for category: Category) -> UIColor {
        switch category {
        case .work: return Theme.Colors.dataIndigo
        case .personal: return Theme.Colors.dataTeal
        case .health: return Theme.Colors.dataPink
        case .learning: return Theme.Colors.dataPurple
        case .social: return Theme.Colors.dataOrange
        }
    }

    @objc private func completeTapped() {
        HapticManager.shared.notification(.success)
        UIView.animate(withDuration: 0.28, delay: 0, options: [.curveEaseIn], animations: {
            self.alpha = 0
            self.transform = CGAffineTransform(translationX: 60, y: 0)
        }) { _ in
            self.onComplete?()
        }
    }

    @objc private func deferTapped() {
        HapticManager.shared.selection()
        UIView.animate(withDuration: 0.28, delay: 0, options: [.curveEaseIn], animations: {
            self.alpha = 0
            self.transform = CGAffineTransform(translationX: -60, y: 0)
        }) { _ in
            self.onDefer?()
        }
    }
}
