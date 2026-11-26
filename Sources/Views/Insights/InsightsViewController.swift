import UIKit
import SnapKit

// MARK: - Insights
//
// The score, the week, focus numbers and what unlocks next — one grouped page.

final class InsightsViewController: UIViewController {

    private let insightsService = InsightsService.shared

    private let header = ScreenHeaderView(title: "Insights", eyebrow: "This week")
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let weeklyCard = CardView()
    private let focusCard = CardView()
    private let achievementsCard = CardView()
    private let aiCard = CardView()

    private let scoreLabel = UIFactory.label(font: Theme.Typography.statNumber(56), color: Theme.Colors.textPrimary)
    private let scoreSuffix = UIFactory.label(font: Theme.Typography.heading3(), color: Theme.Colors.textSecondary)
    private let scoreCaption = UIFactory.label(
        "Completion rate",
        font: Theme.Typography.caption(),
        color: Theme.Colors.textSecondary
    )
    private let bestDayLabel = UIFactory.label(
        "—",
        font: Theme.Typography.heading3(),
        color: Theme.Colors.textPrimary,
        alignment: .right
    )
    private let weeklyProgress = ProgressCapsule(height: 8)
    private let weeklyStats = StatRowView(values: [("0", "Done"), ("0h", "Focus"), ("0%", "Rate")])

    private let focusGrid = UIStackView()
    private let streakLabel = UIFactory.label(
        "0 days",
        font: Theme.Typography.statNumber(20),
        color: Theme.Colors.textPrimary
    )
    private let achievementStack = UIStackView()
    private let aiStack = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        loadInsights()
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
        contentStack.addArrangedSubview(weeklyCard)
        contentStack.addArrangedSubview(focusCard)
        contentStack.addArrangedSubview(achievementsCard)
        contentStack.addArrangedSubview(aiCard)

        buildWeeklyCard()
        buildFocusCard()
        buildAchievementsCard()
        buildAICard()
    }

    private func buildWeeklyCard() {
        let eyebrow = UIFactory.eyebrow("Weekly score")

        scoreSuffix.text = "/ 100"
        let scoreRow = UIStackView(arrangedSubviews: [scoreLabel, scoreSuffix, UIView()])
        scoreRow.axis = .horizontal
        scoreRow.alignment = .bottom
        scoreRow.spacing = 4

        let bestCaption = UIFactory.label(
            "Best day",
            font: Theme.Typography.caption(),
            color: Theme.Colors.textSecondary,
            alignment: .right
        )
        let bestColumn = UIStackView(arrangedSubviews: [bestDayLabel, bestCaption])
        bestColumn.axis = .vertical
        bestColumn.spacing = 0
        bestColumn.alignment = .trailing

        let topRow = UIStackView(arrangedSubviews: [scoreRow, bestColumn])
        topRow.axis = .horizontal
        topRow.alignment = .bottom

        let captionRow = UIStackView(arrangedSubviews: [scoreCaption, UIView()])
        captionRow.axis = .horizontal

        let divider = HairlineView()

        let stack = UIStackView(arrangedSubviews: [
            eyebrow, topRow, captionRow, weeklyProgress, divider, weeklyStats
        ])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md
        stack.setCustomSpacing(Theme.Spacing.xs, after: topRow)

        weeklyCard.content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    private func buildFocusCard() {
        let title = UIFactory.label("Focus", font: Theme.Typography.heading2(), color: Theme.Colors.textPrimary)
        title.accessibilityTraits = .header

        focusGrid.axis = .vertical
        focusGrid.spacing = Theme.Spacing.sm

        let streakBadge = IconBadgeView(symbol: "flame.fill", tint: Theme.Colors.dataOrange, size: 34)
        let streakCaption = UIFactory.label(
            "Current streak",
            font: Theme.Typography.caption(),
            color: Theme.Colors.textSecondary
        )
        let streakTextColumn = UIStackView(arrangedSubviews: [streakLabel, streakCaption])
        streakTextColumn.axis = .vertical
        streakTextColumn.spacing = 0

        let streakRow = UIStackView(arrangedSubviews: [streakBadge, streakTextColumn, UIView()])
        streakRow.axis = .horizontal
        streakRow.spacing = Theme.Spacing.md
        streakRow.alignment = .center

        let divider = HairlineView()

        let stack = UIStackView(arrangedSubviews: [title, focusGrid, divider, streakRow])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md

        focusCard.content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    private func buildAchievementsCard() {
        let title = UIFactory.label("Achievements", font: Theme.Typography.heading2(), color: Theme.Colors.textPrimary)
        title.accessibilityTraits = .header

        achievementStack.axis = .vertical
        achievementStack.spacing = Theme.Spacing.md

        let stack = UIStackView(arrangedSubviews: [title, achievementStack])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md

        achievementsCard.content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    private func buildAICard() {
        aiCard.applyTint(Theme.Colors.primary, alpha: 0.10)
        aiCard.layer.borderWidth = 1
        aiCard.layer.borderColor = Theme.Colors.primary.withAlphaComponent(0.18).cgColor

        let title = UIFactory.eyebrow("AI insights", color: Theme.Colors.primary)
        aiStack.axis = .vertical
        aiStack.spacing = Theme.Spacing.md

        let stack = UIStackView(arrangedSubviews: [title, aiStack])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md

        aiCard.content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    // MARK: - Data

    private func loadInsights() {
        let summary = insightsService.getWeeklySummary()
        let focus = insightsService.getFocusStats()

        scoreLabel.text = "\(summary.productivityScore)"
        scoreLabel.accessibilityLabel = "Weekly score \(summary.productivityScore) out of 100"
        bestDayLabel.text = summary.bestDay
        weeklyProgress.progress = summary.completionRate
        weeklyStats.update([
            ("\(summary.tasksCompleted)", "Done"),
            (String(format: "%.1fh", summary.focusHours), "Focus"),
            ("\(Int(summary.completionRate * 100))%", "Rate")
        ])

        rebuildFocusGrid(focus)
        streakLabel.text = "\(focus.streak) \(focus.streak == 1 ? "day" : "days")"

        rebuildAchievements()
        rebuildAIInsights()
    }

    private func rebuildFocusGrid(_ stats: InsightsService.FocusStats) {
        focusGrid.arrangedSubviews.forEach {
            focusGrid.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let peak = stats.peakHour.map { "\($0):00" } ?? "—"
        let tiles: [(String, String, String, UIColor)] = [
            ("Today", "\(stats.todayMinutes)m", "sun.max.fill", Theme.Colors.dataOrange),
            ("This week", formatted(stats.weekMinutes), "calendar", Theme.Colors.dataIndigo),
            ("Daily average", "\(Int(stats.avgDailyMinutes))m", "chart.bar.fill", Theme.Colors.dataTeal),
            ("Peak hour", peak, "clock.fill", Theme.Colors.dataPurple)
        ]

        for pair in stride(from: 0, to: tiles.count, by: 2) {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = Theme.Spacing.sm
            row.distribution = .fillEqually

            for tile in tiles[pair..<min(pair + 2, tiles.count)] {
                row.addArrangedSubview(MetricTileView(
                    title: tile.0,
                    value: tile.1,
                    symbol: tile.2,
                    tint: tile.3
                ))
            }
            focusGrid.addArrangedSubview(row)
        }
    }

    private func rebuildAchievements() {
        achievementStack.arrangedSubviews.forEach {
            achievementStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        for achievement in insightsService.getAchievements() {
            let tint = achievement.unlocked ? Theme.Colors.primary : Theme.Colors.textTertiary
            let badge = IconBadgeView(
                symbol: achievement.iconName,
                tint: tint,
                size: 34,
                filled: achievement.unlocked
            )

            let name = UIFactory.label(
                achievement.name,
                font: Theme.Typography.bodyBold(),
                color: achievement.unlocked ? Theme.Colors.textPrimary : Theme.Colors.textSecondary
            )
            let detail = UIFactory.label(
                achievement.description,
                font: Theme.Typography.caption(),
                color: Theme.Colors.textSecondary,
                lines: 2
            )

            let textColumn = UIStackView(arrangedSubviews: [name, detail])
            textColumn.axis = .vertical
            textColumn.spacing = 1

            let state = UIFactory.icon(
                achievement.unlocked ? "checkmark.circle.fill" : "lock.fill",
                size: 15,
                tint: achievement.unlocked ? Theme.Colors.success : Theme.Colors.textTertiary
            )

            let row = UIStackView(arrangedSubviews: [badge, textColumn, UIView(), state])
            row.axis = .horizontal
            row.spacing = Theme.Spacing.md
            row.alignment = .center
            row.isAccessibilityElement = true
            row.accessibilityLabel = "\(achievement.name): \(achievement.unlocked ? "Unlocked" : "Locked")"

            achievementStack.addArrangedSubview(row)
        }
    }

    private func rebuildAIInsights() {
        aiStack.arrangedSubviews.forEach {
            aiStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let insights = insightsService.generateAIInsights()
        aiCard.isHidden = insights.isEmpty

        for insight in insights {
            let symbol: String
            switch insight.type {
            case .productivity: symbol = "chart.line.uptrend.xyaxis"
            case .energy: symbol = "bolt.fill"
            case .goal: symbol = "target"
            case .suggestion: symbol = "lightbulb.fill"
            }

            let badge = IconBadgeView(symbol: symbol, tint: Theme.Colors.primary, size: 32)
            let title = UIFactory.label(insight.title, font: Theme.Typography.bodyBold(), color: Theme.Colors.textPrimary)
            let detail = UIFactory.label(
                insight.description,
                font: Theme.Typography.caption(),
                color: Theme.Colors.textSecondary,
                lines: 0
            )

            let textColumn = UIStackView(arrangedSubviews: [title, detail])
            textColumn.axis = .vertical
            textColumn.spacing = 2

            let row = UIStackView(arrangedSubviews: [badge, textColumn])
            row.axis = .horizontal
            row.spacing = Theme.Spacing.md
            row.alignment = .top
            row.isAccessibilityElement = true
            row.accessibilityLabel = "\(insight.title): \(insight.description)"

            aiStack.addArrangedSubview(row)
        }
    }

    private func formatted(_ minutes: Int) -> String {
        minutes >= 60 ? String(format: "%.1fh", Double(minutes) / 60) : "\(minutes)m"
    }
}

// MARK: - Metric tile

/// Small Health-style tile: tinted glyph, value and a label.
private final class MetricTileView: UIView {

    init(title: String, value: String, symbol: String, tint: UIColor) {
        super.init(frame: .zero)

        backgroundColor = Theme.Colors.surfaceSunken
        layer.cornerRadius = Theme.CornerRadius.button
        layer.cornerCurve = .continuous

        let icon = UIFactory.icon(symbol, size: 12, tint: tint)
        let titleLabel = UIFactory.label(title, font: Theme.Typography.caption(), color: Theme.Colors.textSecondary)

        let titleRow = UIStackView(arrangedSubviews: [icon, titleLabel])
        titleRow.axis = .horizontal
        titleRow.spacing = 5
        titleRow.alignment = .center

        let valueLabel = UIFactory.label(
            value,
            font: Theme.Typography.statNumber(24),
            color: Theme.Colors.textPrimary
        )
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.6

        let stack = UIStackView(arrangedSubviews: [titleRow, valueLabel])
        stack.axis = .vertical
        stack.spacing = 2
        stack.alignment = .leading

        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
        }

        isAccessibilityElement = true
        accessibilityLabel = "\(title): \(value)"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
