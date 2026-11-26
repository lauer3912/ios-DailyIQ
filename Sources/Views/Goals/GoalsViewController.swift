import UIKit
import SnapKit

// MARK: - Goals

final class GoalsViewController: UIViewController {

    private let goalService = GoalService.shared

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let addButton = CircleIconButton(symbol: "plus", tint: Theme.Colors.primary, size: 40)
    private lazy var header = ScreenHeaderView(title: "Goals", eyebrow: "What matters", trailing: addButton)

    private let summaryCard = CardView()
    private let summaryEyebrow = UIFactory.eyebrow("Active goals")
    private let summaryValue = UIFactory.label(font: Theme.Typography.statNumber(44), color: Theme.Colors.textPrimary)
    private let summaryCaption = UIFactory.label(
        "Average progress",
        font: Theme.Typography.caption(),
        color: Theme.Colors.textSecondary
    )
    private let summaryProgress = ProgressCapsule(height: 6)
    private let summaryPercent = UIFactory.label(
        "0%",
        font: Theme.Typography.captionBold(),
        color: Theme.Colors.primary,
        alignment: .right
    )

    private let listStack = UIStackView()
    private let emptyCard = CardView()
    private let emptyState = EmptyStateView(
        symbol: "target",
        title: "No goals yet",
        message: "Set a goal and DailyIQ keeps its progress in view while you work."
    )

    private var goals: [Goal] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        loadGoals()
    }

    private func setupUI() {
        view.backgroundColor = Theme.Colors.bgPrimary

        addButton.addTarget(self, action: #selector(addGoalTapped), for: .touchUpInside)
        addButton.accessibilityLabel = "Add new goal"
        addButton.accessibilityHint = "Double tap to add a new goal"

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)
        scrollView.showsVerticalScrollIndicator = false

        scrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        contentStack.axis = .vertical
        contentStack.spacing = Theme.Spacing.lg
        contentStack.snp.makeConstraints { make in
            make.top.equalTo(scrollView.contentLayoutGuide.snp.top).offset(Theme.Spacing.md)
            make.bottom.equalTo(scrollView.contentLayoutGuide.snp.bottom).offset(-Theme.Spacing.xxl)
            make.leading.equalTo(scrollView.contentLayoutGuide.snp.leading).offset(Theme.Spacing.page)
            make.trailing.equalTo(scrollView.contentLayoutGuide.snp.trailing).offset(-Theme.Spacing.page)
            make.width.equalTo(scrollView.frameLayoutGuide).offset(-Theme.Spacing.page * 2)
        }

        contentStack.addArrangedSubview(header)
        contentStack.addArrangedSubview(summaryCard)
        contentStack.addArrangedSubview(listStack)
        contentStack.addArrangedSubview(emptyCard)

        listStack.axis = .vertical
        listStack.spacing = Theme.Spacing.md

        buildSummaryCard()

        emptyCard.content.addSubview(emptyState)
        emptyState.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        emptyCard.isHidden = true
    }

    private func buildSummaryCard() {
        summaryValue.text = "0"

        let topRow = UIStackView(arrangedSubviews: [summaryValue, UIView(), summaryPercent])
        topRow.axis = .horizontal
        topRow.alignment = .lastBaseline

        let textStack = UIStackView(arrangedSubviews: [summaryEyebrow, topRow, summaryCaption])
        textStack.axis = .vertical
        textStack.spacing = 2

        let stack = UIStackView(arrangedSubviews: [textStack, summaryProgress])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md

        summaryCard.content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    // MARK: - Data

    private func loadGoals() {
        goals = goalService.getActiveGoals()

        let average = goals.isEmpty ? 0 : goals.reduce(0) { $0 + $1.progress } / Double(goals.count)
        summaryValue.text = "\(goals.count)"
        summaryPercent.text = "\(Int(average * 100))%"
        summaryProgress.progress = average
        summaryCard.isHidden = goals.isEmpty
        emptyCard.isHidden = !goals.isEmpty

        listStack.arrangedSubviews.forEach {
            listStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        for goal in goals {
            let card = GoalCard(goal: goal)
            card.onTap = { [weak self] in
                self?.editGoal(goal)
            }
            card.onDelete = { [weak self] in
                self?.deleteGoal(goal)
            }
            listStack.addArrangedSubview(card)
        }
    }

    // MARK: - Actions

    @objc private func addGoalTapped() {
        HapticManager.shared.impact(.light)
        let alert = UIAlertController(title: "New Goal", message: "Enter your goal details", preferredStyle: .alert)

        alert.addTextField { textField in
            textField.placeholder = "Goal title"
            textField.accessibilityLabel = "Goal title"
        }

        alert.addTextField { textField in
            textField.placeholder = "Target date (YYYY-MM-DD)"
            textField.accessibilityLabel = "Target date"
            textField.keyboardType = .numbersAndPunctuation
        }

        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self] _ in
            guard let title = alert.textFields?[0].text, !title.isEmpty else { return }
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            let targetDate = formatter.date(from: alert.textFields?[1].text ?? "") ?? Date().adding(days: 30)

            let goal = Goal(title: title, targetDate: targetDate, progress: 0, category: .personal)
            self?.goalService.createGoal(goal)
            HapticManager.shared.notification(.success)
            self?.loadGoals()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        present(alert, animated: true)
    }

    private func editGoal(_ goal: Goal) {
        let alert = UIAlertController(title: "Edit Goal", message: "Update your goal", preferredStyle: .alert)

        alert.addTextField { textField in
            textField.text = goal.title
            textField.placeholder = "Goal title"
            textField.accessibilityLabel = "Goal title"
        }

        alert.addAction(UIAlertAction(title: "Update", style: .default) { [weak self] _ in
            guard let title = alert.textFields?[0].text, !title.isEmpty else { return }
            var updated = goal
            updated.title = title
            self?.goalService.updateGoal(updated)
            HapticManager.shared.notification(.success)
            self?.loadGoals()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        present(alert, animated: true)
    }

    private func deleteGoal(_ goal: Goal) {
        showConfirmation(
            title: "Delete Goal",
            message: "Are you sure you want to delete \"\(goal.title)\"?",
            confirmTitle: "Delete",
            confirmStyle: .destructive
        ) { [weak self] in
            self?.goalService.deleteGoal(goal.id)
            HapticManager.shared.notification(.success)
            self?.loadGoals()
        }
    }
}

// MARK: - GoalCard

final class GoalCard: CardView {

    var onTap: (() -> Void)?
    var onDelete: (() -> Void)?

    private let badge: IconBadgeView
    private let titleLabel = UIFactory.label(font: Theme.Typography.heading3(), color: Theme.Colors.textPrimary, lines: 2)
    private let dateLabel = UIFactory.label(font: Theme.Typography.caption(), color: Theme.Colors.textSecondary)
    private let percentLabel = UIFactory.label(
        "0%",
        font: Theme.Typography.statNumber(20),
        color: Theme.Colors.primary,
        alignment: .right
    )
    private let progressCapsule = ProgressCapsule(height: 8)
    private let deleteButton = CircleIconButton(
        symbol: "trash",
        tint: Theme.Colors.textTertiary,
        size: 30,
        background: .clear
    )

    init(goal: Goal) {
        badge = IconBadgeView(symbol: goal.category.iconName, tint: Theme.Colors.primary, size: 38, filled: true)
        super.init(padding: UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18))

        configure(with: goal)
        setupGestures()

        let titleStack = UIStackView(arrangedSubviews: [titleLabel, dateLabel])
        titleStack.axis = .vertical
        titleStack.spacing = 2

        let topRow = UIStackView(arrangedSubviews: [badge, titleStack, deleteButton])
        topRow.axis = .horizontal
        topRow.spacing = Theme.Spacing.md
        topRow.alignment = .center

        let progressRow = UIStackView(arrangedSubviews: [progressCapsule, percentLabel])
        progressRow.axis = .horizontal
        progressRow.spacing = Theme.Spacing.md
        progressRow.alignment = .center

        let stack = UIStackView(arrangedSubviews: [topRow, progressRow])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md

        content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        percentLabel.snp.makeConstraints { $0.width.equalTo(52) }

        deleteButton.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
        deleteButton.accessibilityLabel = "Delete goal"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configure(with goal: Goal) {
        titleLabel.text = goal.title
        titleLabel.accessibilityLabel = "Goal: \(goal.title)"

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        dateLabel.text = "Target \(formatter.string(from: goal.targetDate))"
        dateLabel.accessibilityLabel = "Target date: \(formatter.string(from: goal.targetDate))"

        progressCapsule.progress = goal.progress
        percentLabel.text = "\(Int(goal.progress * 100))%"
        percentLabel.accessibilityLabel = "\(Int(goal.progress * 100)) percent complete"
    }

    private func setupGestures() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(cardTapped))
        tap.delegate = self
        addGestureRecognizer(tap)
    }

    @objc private func cardTapped() {
        HapticManager.shared.selection()
        onTap?()
    }

    @objc private func deleteTapped() {
        HapticManager.shared.selection()
        onDelete?()
    }
}

extension GoalCard: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !(touch.view?.isDescendant(of: deleteButton) ?? false)
    }
}
