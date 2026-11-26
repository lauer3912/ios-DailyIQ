import UIKit
import SnapKit

// MARK: - Today
//
// Answers three questions in order: how is my day going, what am I focusing
// on, what is left. One grouped page, one hero ring, one dark focus card.

final class TodayViewController: UIViewController {

    // MARK: UI

    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true
        scrollView.contentInsetAdjustmentBehavior = .always
        return scrollView
    }()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.lg
        return stack
    }()

    private lazy var addButton: CircleIconButton = {
        let button = CircleIconButton(symbol: "plus", tint: Theme.Colors.primary, size: 40)
        button.addTarget(self, action: #selector(addTaskTapped), for: .touchUpInside)
        button.accessibilityLabel = "Add new task"
        button.accessibilityHint = "Double tap to add a new task"
        return button
    }()

    private lazy var settingsButton: CircleIconButton = {
        let button = CircleIconButton(
            symbol: "gearshape",
            tint: Theme.Colors.textSecondary,
            size: 40,
            background: Theme.Colors.surfaceSunken
        )
        button.addTarget(self, action: #selector(settingsTapped), for: .touchUpInside)
        button.accessibilityLabel = "Open settings"
        button.accessibilityIdentifier = "open_settings"
        return button
    }()

    private lazy var headerTrailing: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [settingsButton, addButton])
        stack.axis = .horizontal
        stack.spacing = Theme.Spacing.sm
        return stack
    }()

    private lazy var header = ScreenHeaderView(title: "Today", eyebrow: "", trailing: headerTrailing)

    private let heroCard = CardView()
    private let energyRing = EnergyRingView()
    private let statsRow = StatRowView(values: [("0/0", "Done"), ("0m", "Focus"), ("0", "Left")])
    private let heroEyebrow = UIFactory.eyebrow("Daily energy")
    private let heroNote = UIFactory.label(
        font: Theme.Typography.captionBold(),
        color: Theme.Colors.primary
    )

    private let focusTimerCard = FocusTimerCard()

    private let scheduleHeader = SectionHeaderView(title: "Schedule")
    private let listCard = CardView(padding: .zero)
    private let listStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 0
        return stack
    }()

    private let emptyCard = CardView()
    private let emptyState = EmptyStateView(
        symbol: "sparkles",
        title: "Your day is clear",
        message: "Add a task and DailyIQ will place it at the best time for your energy."
    )

    private let viewModel = TodayViewModel()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        loadData()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = Theme.Colors.bgPrimary
        overrideUserInterfaceStyle = .unspecified

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        scrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        contentStack.snp.makeConstraints { make in
            make.top.equalTo(scrollView.contentLayoutGuide.snp.top).offset(Theme.Spacing.md)
            make.bottom.equalTo(scrollView.contentLayoutGuide.snp.bottom).offset(-Theme.Spacing.xxl)
            make.leading.equalTo(scrollView.contentLayoutGuide.snp.leading).offset(Theme.Spacing.page)
            make.trailing.equalTo(scrollView.contentLayoutGuide.snp.trailing).offset(-Theme.Spacing.page)
            make.width.equalTo(scrollView.frameLayoutGuide).offset(-Theme.Spacing.page * 2)
        }

        contentStack.addArrangedSubview(header)
        contentStack.addArrangedSubview(heroCard)
        contentStack.addArrangedSubview(focusTimerCard)
        contentStack.addArrangedSubview(scheduleHeader)
        contentStack.addArrangedSubview(listCard)
        contentStack.addArrangedSubview(emptyCard)
        contentStack.setCustomSpacing(Theme.Spacing.xl, after: scheduleHeader)

        buildHeroCard()

        listCard.clipsToBounds = true
        listCard.content.addSubview(listStack)
        listStack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        emptyCard.content.addSubview(emptyState)
        emptyState.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        emptyCard.isHidden = true

        focusTimerCard.onSessionCompleted = { [weak self] minutes in
            self?.viewModel.recordFocusSession(minutes: minutes)
            self?.updateUI()
        }
    }

    private func buildHeroCard() {
        let notePill = UIView()
        notePill.backgroundColor = Theme.Colors.primary.withAlphaComponent(0.12)
        notePill.layer.cornerRadius = 9
        notePill.layer.cornerCurve = .continuous
        notePill.addSubview(heroNote)
        heroNote.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8))
        }

        let eyebrowRow = UIStackView(arrangedSubviews: [heroEyebrow, UIView(), notePill])
        eyebrowRow.axis = .horizontal
        eyebrowRow.alignment = .center

        let ringWrapper = UIView()
        ringWrapper.addSubview(energyRing)
        energyRing.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
        ringWrapper.snp.makeConstraints { $0.height.equalTo(150) }

        let divider = HairlineView()

        let stack = UIStackView(arrangedSubviews: [eyebrowRow, ringWrapper, divider, statsRow])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md

        heroCard.content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    // MARK: - Data

    private func loadData() {
        updateDateHeader()
        viewModel.generateDailySchedule()
        updateUI()
    }

    private func updateDateHeader() {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        header.eyebrowLabel.attributedText = UIFactory.eyebrow(formatter.string(from: Date())).attributedText
        title = "Today"
    }

    private func updateUI() {
        let schedule = viewModel.dailySchedule
        let stats = viewModel.getTodayStats()

        energyRing.setEnergyLevel(schedule.energyLevel)
        focusTimerCard.configure(task: viewModel.nextTaskToFocus())

        let remaining = max(0, stats.total - stats.completed)
        statsRow.update([
            ("\(stats.completed)/\(stats.total)", "Done"),
            (stats.focusMinutes > 0 ? "\(stats.focusMinutes)m" : "0m", "Focus"),
            ("\(remaining)", remaining == 1 ? "Task left" : "Tasks left")
        ])

        if stats.total == 0 {
            heroNote.text = "Fresh start"
        } else if remaining == 0 {
            heroNote.text = "All done"
        } else {
            heroNote.text = "\(Int(schedule.completionRate * 100))% done"
        }

        let totalMinutes = schedule.taskBlocks
            .filter { $0.task.status != .completed }
            .reduce(0) { minutes, block in
                minutes + Int(block.endTime.timeIntervalSince(block.startTime) / 60)
            }
        scheduleHeader.setSubtitle(
            schedule.taskBlocks.isEmpty
            ? "Nothing scheduled"
            : "\(schedule.taskBlocks.count) tasks · \(formattedMinutes(totalMinutes)) planned"
        )

        rebuildRows()
    }

    private func rebuildRows() {
        listStack.arrangedSubviews.forEach {
            listStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let blocks = viewModel.dailySchedule.taskBlocks
        listCard.isHidden = blocks.isEmpty
        emptyCard.isHidden = !blocks.isEmpty

        for (index, block) in blocks.enumerated() {
            if index > 0 {
                let divider = HairlineView()
                let wrapper = UIView()
                wrapper.addSubview(divider)
                divider.snp.makeConstraints { make in
                    make.leading.trailing.equalToSuperview().inset(Theme.Spacing.md)
                    make.top.bottom.equalToSuperview()
                }
                listStack.addArrangedSubview(wrapper)
            }

            let row = TaskBlockCard(taskBlock: block)
            row.onComplete = { [weak self] in
                self?.viewModel.completeTask(block.id)
                self?.updateUI()
            }
            row.onDefer = { [weak self] in
                self?.viewModel.deferTask(block.id)
                self?.updateUI()
            }

            let padded = UIView()
            padded.addSubview(row)
            row.snp.makeConstraints { make in
                make.edges.equalToSuperview().inset(
                    UIEdgeInsets(top: 12, left: Theme.Spacing.md, bottom: 12, right: Theme.Spacing.md)
                )
            }
            listStack.addArrangedSubview(padded)
        }
    }

    private func formattedMinutes(_ minutes: Int) -> String {
        if minutes >= 60 {
            let hours = minutes / 60
            let rest = minutes % 60
            return rest == 0 ? "\(hours)h" : "\(hours)h \(rest)m"
        }
        return "\(minutes)m"
    }

    // MARK: - Actions

    @objc private func settingsTapped() {
        HapticManager.shared.selection()
        let settings = SettingsViewController()
        settings.isModal = true
        let nav = UINavigationController(rootViewController: settings)
        nav.navigationBar.isHidden = true
        present(nav, animated: true)
    }

    @objc private func addTaskTapped() {
        HapticManager.shared.impact(.light)
        let addVC = AddTaskViewController()
        addVC.onTaskAdded = { [weak self] in
            self?.loadData()
        }
        let nav = UINavigationController(rootViewController: addVC)
        present(nav, animated: true)
    }
}
