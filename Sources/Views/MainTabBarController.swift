import UIKit

final class MainTabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()
        setupAppearance()
        setupTabs()
    }

    // MARK: - Chrome

    private func setupAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()

        appearance.stackedLayoutAppearance.normal.iconColor = Theme.Colors.textSecondary
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: Theme.Colors.textSecondary,
            .font: Theme.Typography.tabBar()
        ]

        appearance.stackedLayoutAppearance.selected.iconColor = Theme.Colors.primary
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [
            .foregroundColor: Theme.Colors.primary,
            .font: Theme.Typography.tabBar()
        ]

        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
        tabBar.tintColor = Theme.Colors.primary
        tabBar.unselectedItemTintColor = Theme.Colors.textSecondary
    }

    // MARK: - Tabs

    private func setupTabs() {
        let todayVC = TodayViewController()
        todayVC.tabBarItem = makeItem(
            title: "Today",
            symbol: "sun.max",
            selectedSymbol: "sun.max.fill",
            label: "Today tab",
            identifier: "tab_today"
        )

        let calendarVC = CalendarViewController()
        calendarVC.tabBarItem = makeItem(
            title: "Calendar",
            symbol: "calendar",
            selectedSymbol: "calendar",
            label: "Calendar tab",
            identifier: "tab_calendar"
        )

        let aiChatVC = AIChatViewController()
        aiChatVC.tabBarItem = makeItem(
            title: "Assistant",
            symbol: "sparkles",
            selectedSymbol: "sparkles",
            label: "AI Assistant tab",
            identifier: "tab_ai"
        )

        let goalsVC = GoalsViewController()
        goalsVC.tabBarItem = makeItem(
            title: "Goals",
            symbol: "target",
            selectedSymbol: "target",
            label: "Goals tab",
            identifier: "tab_goals"
        )

        let insightsVC = InsightsViewController()
        insightsVC.tabBarItem = makeItem(
            title: "Insights",
            symbol: "chart.bar",
            selectedSymbol: "chart.bar.fill",
            label: "Insights tab",
            identifier: "tab_insights"
        )

        let controllers = [todayVC, calendarVC, aiChatVC, goalsVC, insightsVC].map { controller -> UINavigationController in
            let nav = UINavigationController(rootViewController: controller)
            nav.navigationBar.isHidden = true
            return nav
        }

        viewControllers = controllers
    }

    private func makeItem(
        title: String,
        symbol: String,
        selectedSymbol: String,
        label: String,
        identifier: String
    ) -> UITabBarItem {
        let item = UITabBarItem(
            title: title,
            image: UIImage(systemName: symbol),
            selectedImage: UIImage(systemName: selectedSymbol)
        )
        item.accessibilityLabel = label
        item.accessibilityIdentifier = identifier
        return item
    }
}
