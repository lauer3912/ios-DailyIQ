import UIKit
import SnapKit

/// Month grid plus what is actually coming up. Grouped page, one calendar
/// card, one upcoming list.
final class CalendarViewController: UIViewController {

    private let taskService = TaskService.shared

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let header = ScreenHeaderView(title: "Calendar", eyebrow: "Plan ahead")

    private let monthCard = CardView()
    private let monthLabel = UIFactory.label(
        font: Theme.Typography.heading2(),
        color: Theme.Colors.textPrimary,
        alignment: .center
    )
    private let prevButton = CircleIconButton(
        symbol: "chevron.left",
        tint: Theme.Colors.textSecondary,
        size: 34,
        background: Theme.Colors.surfaceSunken
    )
    private let nextButton = CircleIconButton(
        symbol: "chevron.right",
        tint: Theme.Colors.textSecondary,
        size: 34,
        background: Theme.Colors.surfaceSunken
    )
    private let weekdayStack = UIStackView()
    private let gridStack = UIStackView()

    private let upcomingHeader = SectionHeaderView(title: "Upcoming")
    private let upcomingCard = CardView(padding: .zero)
    private let upcomingStack = UIStackView()
    private let emptyCard = CardView()
    private let emptyState = EmptyStateView(
        symbol: "calendar",
        title: "Nothing coming up",
        message: "Tasks with a due date appear here so you can plan the week."
    )

    private var currentMonth = Date()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        updateCalendar()
        loadUpcoming()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        updateCalendar()
        loadUpcoming()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = Theme.Colors.bgPrimary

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
        contentStack.addArrangedSubview(monthCard)
        contentStack.addArrangedSubview(upcomingHeader)
        contentStack.addArrangedSubview(upcomingCard)
        contentStack.addArrangedSubview(emptyCard)
        contentStack.setCustomSpacing(Theme.Spacing.sm, after: upcomingHeader)

        prevButton.addTarget(self, action: #selector(prevMonth), for: .touchUpInside)
        prevButton.accessibilityLabel = "Previous month"
        nextButton.addTarget(self, action: #selector(nextMonth), for: .touchUpInside)
        nextButton.accessibilityLabel = "Next month"

        monthLabel.accessibilityTraits = .header

        let navRow = UIStackView(arrangedSubviews: [prevButton, monthLabel, nextButton])
        navRow.axis = .horizontal
        navRow.alignment = .center
        navRow.distribution = .equalSpacing

        let weekdays = ["S", "M", "T", "W", "T", "F", "S"]
        weekdayStack.axis = .horizontal
        weekdayStack.distribution = .fillEqually
        for day in weekdays {
            let label = UIFactory.label(
                day,
                font: Theme.Typography.captionBold(),
                color: Theme.Colors.textTertiary,
                alignment: .center
            )
            weekdayStack.addArrangedSubview(label)
        }

        gridStack.axis = .vertical
        gridStack.spacing = 4

        let stack = UIStackView(arrangedSubviews: [navRow, weekdayStack, gridStack])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md

        monthCard.content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        upcomingCard.content.addSubview(upcomingStack)
        upcomingCard.clipsToBounds = true
        upcomingStack.axis = .vertical
        upcomingStack.spacing = 0
        upcomingStack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        emptyCard.content.addSubview(emptyState)
        emptyState.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        emptyCard.isHidden = true
    }

    // MARK: - Calendar

    private func updateCalendar() {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        monthLabel.text = formatter.string(from: currentMonth)
        monthLabel.accessibilityLabel = formatter.string(from: currentMonth)

        gridStack.arrangedSubviews.forEach {
            gridStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        guard let firstDay = calendar.date(from: components),
              let range = calendar.range(of: .day, in: .month, for: firstDay) else { return }

        let firstWeekday = calendar.component(.weekday, from: firstDay)
        var weeks: [[Int?]] = Array(repeating: Array(repeating: nil, count: 7), count: 6)
        var row = 0
        var column = firstWeekday - 1

        for day in 1...range.count {
            weeks[row][column] = day
            column += 1
            if column > 6 {
                column = 0
                row += 1
            }
        }

        let today = Date()
        let isCurrentMonth = calendar.isDate(currentMonth, equalTo: today, toGranularity: .month)
        let todayDay = calendar.component(.day, from: today)

        let weekCount = min(6, 1 + (firstWeekday - 1 + range.count - 1) / 7)
        for week in weeks.prefix(weekCount) {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.distribution = .fillEqually
            rowStack.alignment = .center

            for day in week {
                rowStack.addArrangedSubview(dayCell(day, isToday: isCurrentMonth && day == todayDay))
            }

            rowStack.snp.makeConstraints { $0.height.equalTo(40) }
            gridStack.addArrangedSubview(rowStack)
        }
    }

    private func dayCell(_ day: Int?, isToday: Bool) -> UIView {
        let container = UIView()

        guard let day else { return container }

        let label = UIFactory.label(
            "\(day)",
            font: isToday ? Theme.Typography.bodyBold() : Theme.Typography.body(),
            color: isToday ? Theme.Colors.onPrimary : Theme.Colors.textPrimary,
            alignment: .center
        )
        container.addSubview(label)
        label.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }

        if isToday {
            let circle = UIView()
            circle.backgroundColor = Theme.Colors.primary
            circle.layer.cornerRadius = 17
            circle.layer.cornerCurve = .continuous
            container.insertSubview(circle, belowSubview: label)
            circle.snp.makeConstraints { make in
                make.center.equalToSuperview()
                make.width.height.equalTo(34)
            }
        }

        container.isAccessibilityElement = true
        container.accessibilityLabel = isToday ? "Today, \(day)" : "\(day)"
        return container
    }

    // MARK: - Upcoming

    private func loadUpcoming() {
        upcomingStack.arrangedSubviews.forEach {
            upcomingStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let upcoming = taskService.getPendingTasks()
            .filter { $0.status != .completed }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
            .prefix(5)

        upcomingCard.isHidden = upcoming.isEmpty
        emptyCard.isHidden = !upcoming.isEmpty

        for (index, task) in upcoming.enumerated() {
            if index > 0 {
                let wrapper = UIView()
                let divider = HairlineView()
                wrapper.addSubview(divider)
                divider.snp.makeConstraints { make in
                    make.leading.trailing.equalToSuperview().inset(Theme.Spacing.md)
                    make.top.bottom.equalToSuperview()
                }
                upcomingStack.addArrangedSubview(wrapper)
            }

            let row = UIView()
            let badge = IconBadgeView(symbol: task.category.iconName, tint: tint(for: task.category), size: 34)

            let title = UIFactory.label(task.title, font: Theme.Typography.bodyBold(), color: Theme.Colors.textPrimary)
            title.lineBreakMode = .byTruncatingTail

            let due: String
            if let date = task.dueDate {
                let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: date)).day ?? 0
                switch days {
                case ..<0: due = "Overdue"
                case 0: due = "Today"
                case 1: due = "Tomorrow"
                default: due = date.dateString
                }
            } else {
                due = "No due date"
            }

            let subtitle = UIFactory.label(
                "\(due) · \(task.estimatedMinutes) min",
                font: Theme.Typography.caption(),
                color: Theme.Colors.textSecondary
            )

            let textColumn = UIStackView(arrangedSubviews: [title, subtitle])
            textColumn.axis = .vertical
            textColumn.spacing = 1
            textColumn.alignment = .fill

            row.addSubview(badge)
            row.addSubview(textColumn)

            badge.snp.makeConstraints { make in
                make.leading.equalToSuperview().inset(Theme.Spacing.md)
                make.centerY.equalToSuperview()
            }
            textColumn.snp.makeConstraints { make in
                make.leading.equalTo(badge.snp.trailing).offset(Theme.Spacing.md)
                make.trailing.equalToSuperview().offset(-Theme.Spacing.md)
                make.top.bottom.equalToSuperview().inset(12)
            }

            upcomingStack.addArrangedSubview(row)
        }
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

    // MARK: - Actions

    @objc private func prevMonth() {
        currentMonth = Calendar.current.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth
        HapticManager.shared.selection()
        updateCalendar()
    }

    @objc private func nextMonth() {
        currentMonth = Calendar.current.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth
        HapticManager.shared.selection()
        updateCalendar()
    }
}
