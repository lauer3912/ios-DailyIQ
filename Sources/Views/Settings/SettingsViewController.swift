import UIKit
import SnapKit
import SwiftUI

// MARK: - Settings
//
// Grouped list with one brand card on top. Every row keeps the behaviour it had,
// restyled with icon badges and a single accent.

enum SettingsAccessoryKind {
    case none
    case chevron
    case check
}

final class SettingsViewController: UIViewController {

    private let settingsService = SettingsService.shared

    /// Set before presenting modally (from Today) so a close control appears.
    var isModal = false

    private lazy var closeButton: CircleIconButton = {
        let button = CircleIconButton(
            symbol: "xmark",
            tint: Theme.Colors.textSecondary,
            size: 36,
            background: Theme.Colors.surfaceSunken
        )
        button.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        button.accessibilityLabel = "Close settings"
        return button
    }()

    private lazy var header = ScreenHeaderView(
        title: "Settings",
        eyebrow: "Preferences",
        trailing: isModal ? closeButton : nil
    )
    private let profileCard = CardView()
    private let versionLabel = UIFactory.label(
        font: Theme.Typography.caption(),
        color: UIColor.white.withAlphaComponent(0.7)
    )

    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .insetGrouped)
        tableView.backgroundColor = .clear
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(SettingsRowCell.self, forCellReuseIdentifier: "Row")
        tableView.register(SwitchCell.self, forCellReuseIdentifier: "SwitchCell")
        tableView.showsVerticalScrollIndicator = false
        tableView.sectionHeaderTopPadding = Theme.Spacing.xs
        tableView.contentInsetAdjustmentBehavior = .never
        tableView.contentInset.bottom = Theme.Spacing.xl
        return tableView
    }()

    private enum Section: Int, CaseIterable {
        case membership
        case appearance
        case workday
        case notifications
        case focusMode
        case feedback
        case data
        case about

        var title: String {
            switch self {
            case .membership: return "Pro"
            case .appearance: return "Appearance"
            case .workday: return "Workday"
            case .notifications: return "Notifications"
            case .focusMode: return "Focus"
            case .feedback: return "Feedback"
            case .data: return "Data"
            case .about: return "About"
            }
        }

        var rowCount: Int {
            switch self {
            case .membership: return 1
            case .appearance: return 3
            case .workday: return 3
            case .notifications: return 1
            case .focusMode: return 2
            case .feedback: return 2
            case .data: return 3
            case .about: return 4
            }
        }
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        tableView.reloadData()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = Theme.Colors.bgPrimary

        [header, profileCard, tableView].forEach { view.addSubview($0) }

        header.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(Theme.Spacing.sm)
            make.centerX.equalToSuperview()
            make.width.equalToSuperview().offset(-Theme.Spacing.page * 2).priority(999)
            make.width.lessThanOrEqualTo(PageLayout.readableWidth)
        }

        buildProfileCard()

        profileCard.snp.makeConstraints { make in
            make.top.equalTo(header.snp.bottom).offset(Theme.Spacing.md)
            make.centerX.equalToSuperview()
            make.width.equalToSuperview().offset(-Theme.Spacing.page * 2).priority(999)
            make.width.lessThanOrEqualTo(PageLayout.readableWidth)
        }

        tableView.snp.makeConstraints { make in
            make.top.equalTo(profileCard.snp.bottom).offset(Theme.Spacing.sm)
            make.bottom.equalToSuperview()
            make.centerX.equalToSuperview()
            make.width.equalToSuperview().priority(999)
            make.width.lessThanOrEqualTo(PageLayout.readableWidth)
        }
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    private func buildProfileCard() {
        profileCard.applyGradient(Theme.Gradients.primary, border: nil)

        let mark = IconBadgeView(
            symbol: "bolt.fill",
            tint: UIColor(hex: "0B7A5B"),
            size: 44,
            filled: false
        )
        mark.backgroundColor = UIColor.white.withAlphaComponent(0.9)

        let title = UIFactory.label("DailyIQAI", font: Theme.Typography.heading2(), color: .white)
        let subtitle = UIFactory.label(
            "Focus on what matters today",
            font: Theme.Typography.caption(),
            color: UIColor.white.withAlphaComponent(0.82)
        )
        let textColumn = UIStackView(arrangedSubviews: [title, subtitle])
        textColumn.axis = .vertical
        textColumn.spacing = 1

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        versionLabel.text = "v\(version) (\(build))"
        versionLabel.accessibilityLabel = "Version \(version), build \(build)"

        let row = UIStackView(arrangedSubviews: [mark, textColumn, UIView(), versionLabel])
        row.axis = .horizontal
        row.spacing = Theme.Spacing.md
        row.alignment = .center

        profileCard.content.addSubview(row)
        row.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }
}

// MARK: - UITableViewDelegate & DataSource

extension SettingsViewController: UITableViewDelegate, UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        Section.allCases.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        Section(rawValue: section)?.rowCount ?? 0
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        Section(rawValue: section)?.title
    }

    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        guard let header = view as? UITableViewHeaderFooterView else { return }
        header.textLabel?.font = Theme.Typography.eyebrow()
        header.textLabel?.textColor = Theme.Colors.textSecondary
        header.textLabel?.text = header.textLabel?.text?.uppercased()
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        54
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let section = Section(rawValue: indexPath.section) else { return }

        switch section {
        case .membership:
            present(UIHostingController(rootView: PaywallView()), animated: true)
        case .appearance:
            let themes: [AppTheme] = [.dark, .light, .system]
            settingsService.updateTheme(themes[indexPath.row])
            tableView.reloadSections(IndexSet(integer: indexPath.section), with: .automatic)
        case .workday:
            handleWorkdaySelection(indexPath)
        case .notifications, .focusMode, .feedback:
            break
        case .data:
            handleDataSelection(indexPath)
        case .about:
            handleAboutSelection(indexPath)
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let section = Section(rawValue: indexPath.section) else { return UITableViewCell() }
        let settings = settingsService.settings

        switch section {
        case .membership:
            return row(
                tableView,
                indexPath,
                icon: "sparkles",
                tint: Theme.Colors.accent,
                title: "DailyIQAI Pro",
                detail: "Included",
                accessory: .chevron
            )

        case .appearance:
            let themes: [(String, String, AppTheme)] = [
                ("moon.fill", "Dark", .dark),
                ("sun.max.fill", "Light", .light),
                ("circle.lefthalf.filled", "Follow System", .system)
            ]
            let theme = themes[indexPath.row]
            return row(
                tableView,
                indexPath,
                icon: theme.0,
                tint: Theme.Colors.dataIndigo,
                title: theme.1,
                detail: nil,
                accessory: settings.theme == theme.2 ? .check : .none
            )

        case .workday:
            switch indexPath.row {
            case 0:
                return row(tableView, indexPath, icon: "play.circle.fill", tint: Theme.Colors.dataGreen,
                           title: "Start hour", detail: String(format: "%02d:00", settings.workdayStartHour), accessory: .chevron)
            case 1:
                return row(tableView, indexPath, icon: "stop.circle.fill", tint: Theme.Colors.dataOrange,
                           title: "End hour", detail: String(format: "%02d:00", settings.workdayEndHour), accessory: .chevron)
            default:
                return row(tableView, indexPath, icon: "calendar", tint: Theme.Colors.dataTeal,
                           title: "Work days", detail: workDaysDisplay(settings.workDays), accessory: .chevron)
            }

        case .notifications:
            let cell = tableView.dequeueReusableCell(withIdentifier: "SwitchCell", for: indexPath) as! SwitchCell
            cell.configure(icon: "bell.fill", tint: Theme.Colors.dataPink,
                           title: "Notifications", isOn: settings.notificationsEnabled) { [weak self] isOn in
                self?.settingsService.toggleNotifications(isOn)
            }
            return cell

        case .focusMode:
            let cell = tableView.dequeueReusableCell(withIdentifier: "SwitchCell", for: indexPath) as! SwitchCell
            if indexPath.row == 0 {
                cell.configure(icon: "timer", tint: Theme.Colors.primary,
                               title: "Focus mode", isOn: settings.focusModeEnabled) { [weak self] isOn in
                    self?.settingsService.toggleFocusMode(isOn)
                }
            } else {
                cell.configure(icon: "moon.zzz.fill", tint: Theme.Colors.dataIndigo,
                               title: "Do not disturb", isOn: settings.doNotDisturbEnabled) { [weak self] isOn in
                    self?.settingsService.toggleDoNotDisturb(isOn)
                }
            }
            return cell

        case .feedback:
            let cell = tableView.dequeueReusableCell(withIdentifier: "SwitchCell", for: indexPath) as! SwitchCell
            if indexPath.row == 0 {
                cell.configure(icon: "speaker.wave.2.fill", tint: Theme.Colors.dataPurple,
                               title: "Sound effects", isOn: settings.soundEffectsEnabled) { [weak self] isOn in
                    self?.settingsService.toggleSoundEffects(isOn)
                }
            } else {
                cell.configure(icon: "hand.tap.fill", tint: Theme.Colors.dataTeal,
                               title: "Haptics", isOn: settings.hapticFeedbackEnabled) { [weak self] isOn in
                    self?.settingsService.toggleHapticFeedback(isOn)
                }
            }
            return cell

        case .data:
            switch indexPath.row {
            case 0:
                let cell = tableView.dequeueReusableCell(withIdentifier: "SwitchCell", for: indexPath) as! SwitchCell
                cell.configure(icon: "icloud.fill", tint: Theme.Colors.info,
                               title: "iCloud sync", isOn: settings.iCloudSyncEnabled) { [weak self] isOn in
                    self?.settingsService.toggleICloudSync(isOn)
                }
                return cell
            case 1:
                return row(tableView, indexPath, icon: "square.and.arrow.up", tint: Theme.Colors.dataGreen,
                           title: "Export data", detail: nil, accessory: .chevron)
            default:
                return row(tableView, indexPath, icon: "square.and.arrow.down", tint: Theme.Colors.dataIndigo,
                           title: "Import data", detail: nil, accessory: .chevron)
            }

        case .about:
            switch indexPath.row {
            case 0:
                return row(tableView, indexPath, icon: "hand.raised.fill", tint: Theme.Colors.dataTeal,
                           title: "Privacy Policy", detail: nil, accessory: .chevron)
            case 1:
                return row(tableView, indexPath, icon: "doc.text.fill", tint: Theme.Colors.textSecondary,
                           title: "Terms of Service", detail: nil, accessory: .chevron)
            case 2:
                return row(tableView, indexPath, icon: "star.fill", tint: Theme.Colors.accent,
                           title: "Rate DailyIQAI", detail: nil, accessory: .chevron)
            default:
                return row(tableView, indexPath, icon: "info.circle.fill", tint: Theme.Colors.textSecondary,
                           title: "Version", detail: versionLabel.text, accessory: .none)
            }
        }
    }

    // MARK: - Cell helpers

    private func row(
        _ tableView: UITableView,
        _ indexPath: IndexPath,
        icon: String,
        tint: UIColor,
        title: String,
        detail: String?,
        accessory: SettingsAccessoryKind
    ) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "Row", for: indexPath) as! SettingsRowCell
        cell.configure(icon: icon, tint: tint, title: title, detail: detail, accessory: accessory)
        return cell
    }

    private func workDaysDisplay(_ days: [Int]) -> String {
        let sorted = Set(days.filter { (1...7).contains($0) }).sorted()
        switch sorted {
        case []: return "None"
        case [1, 2, 3, 4, 5]: return "Weekdays"
        case [2, 3, 4, 5, 6]: return "Mon–Fri"
        case [1, 2, 3, 4, 5, 6, 7]: return "Every day"
        default:
            let names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
            return sorted.map { names[$0 - 1] }.joined(separator: ", ")
        }
    }

    // MARK: - Handlers

    private func handleWorkdaySelection(_ indexPath: IndexPath) {
        switch indexPath.row {
        case 0:
            showHourPicker(title: "Workday Start", currentHour: settingsService.settings.workdayStartHour) { [weak self] hour in
                guard let self else { return }
                let current = self.settingsService.settings
                self.settingsService.updateWorkday(hour, current.workdayEndHour, current.workDays)
                self.tableView.reloadSections(IndexSet(integer: Section.workday.rawValue), with: .automatic)
            }
        case 1:
            showHourPicker(title: "Workday End", currentHour: settingsService.settings.workdayEndHour) { [weak self] hour in
                guard let self else { return }
                let current = self.settingsService.settings
                self.settingsService.updateWorkday(current.workdayStartHour, hour, current.workDays)
                self.tableView.reloadSections(IndexSet(integer: Section.workday.rawValue), with: .automatic)
            }
        default:
            showWorkDaysPicker()
        }
    }

    private func handleDataSelection(_ indexPath: IndexPath) {
        switch indexPath.row {
        case 1: exportData()
        case 2: importData()
        default: break
        }
    }

    private func handleAboutSelection(_ indexPath: IndexPath) {
        switch indexPath.row {
        case 0:
            if let url = URL(string: "https://lauer3912.github.io/ios-DailyIQ/docs/PrivacyPolicy.html") {
                UIApplication.shared.open(url)
            }
        case 1:
            if let url = URL(string: "https://lauer3912.github.io/ios-DailyIQ/docs/TermsOfService.html") {
                UIApplication.shared.open(url)
            }
        default:
            break
        }
    }

    // MARK: - Pickers

    private func showHourPicker(title: String, currentHour: Int, completion: @escaping (Int) -> Void) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .actionSheet)

        for hour in 0..<24 {
            let action = UIAlertAction(title: String(format: "%02d:00", hour), style: .default) { _ in
                completion(hour)
            }
            if hour == currentHour {
                action.setValue(true, forKey: "checked")
            }
            alert.addAction(action)
        }

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if let popover = alert.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
        }
        present(alert, animated: true)
    }

    private func showWorkDaysPicker() {
        let alert = UIAlertController(title: "Work Days", message: nil, preferredStyle: .actionSheet)

        let days = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        let currentDays = settingsService.settings.workDays

        for (index, day) in days.enumerated() {
            let weekday = index + 1
            let action = UIAlertAction(title: day, style: .default) { [weak self] _ in
                guard let self else { return }
                var newDays = self.settingsService.settings.workDays
                if newDays.contains(weekday) {
                    newDays.removeAll { $0 == weekday }
                } else {
                    newDays.append(weekday)
                    newDays.sort()
                }
                let current = self.settingsService.settings
                self.settingsService.updateWorkday(current.workdayStartHour, current.workdayEndHour, newDays)
                self.tableView.reloadSections(IndexSet(integer: Section.workday.rawValue), with: .automatic)
            }
            if currentDays.contains(weekday) {
                action.setValue(true, forKey: "checked")
            }
            alert.addAction(action)
        }

        alert.addAction(UIAlertAction(title: "Done", style: .cancel))
        if let popover = alert.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
        }
        present(alert, animated: true)
    }

    // MARK: - Export / Import

    private func exportData() {
        let settings = settingsService.settings
        guard let data = try? JSONEncoder().encode(settings),
              let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let fileURL = documents.appendingPathComponent("dailyiq_settings.json")
        do {
            try data.write(to: fileURL)
            showAlert(title: "Export Successful", message: "Settings exported to Documents/dailyiq_settings.json")
        } catch {
            showAlert(title: "Export Failed", message: error.localizedDescription)
        }
    }

    private func importData() {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let fileURL = documents.appendingPathComponent("dailyiq_settings.json")

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            showAlert(title: "Import Failed", message: "No backup file found")
            return
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let imported = try JSONDecoder().decode(UserSettings.self, from: data)
            settingsService.saveUserSettings(imported)
            showAlert(title: "Import Successful", message: "Settings imported successfully")
            tableView.reloadData()
        } catch {
            showAlert(title: "Import Failed", message: error.localizedDescription)
        }
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - SettingsRowCell

final class SettingsRowCell: UITableViewCell {

    private let badgeContainer = UIView()
    private let titleLabel = UIFactory.label(font: Theme.Typography.body(), color: Theme.Colors.textPrimary)
    private let detailLabel = UIFactory.label(
        font: Theme.Typography.caption(),
        color: Theme.Colors.textSecondary,
        alignment: .right
    )
    private let iconView = UIImageView()
    private let checkView = UIFactory.icon("checkmark", size: 14, weight: .bold, tint: Theme.Colors.primary)
    private let chevronView = UIFactory.icon("chevron.right", size: 12, weight: .semibold, tint: Theme.Colors.textTertiary)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        backgroundColor = Theme.Colors.surface
        selectionStyle = .default

        badgeContainer.layer.cornerRadius = 8
        badgeContainer.layer.cornerCurve = .continuous
        badgeContainer.addSubview(iconView)
        iconView.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }

        contentView.addSubview(badgeContainer)
        contentView.addSubview(titleLabel)
        contentView.addSubview(detailLabel)
        contentView.addSubview(checkView)
        contentView.addSubview(chevronView)

        badgeContainer.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(Theme.Spacing.md)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(30)
        }

        titleLabel.snp.makeConstraints { make in
            make.leading.equalTo(badgeContainer.snp.trailing).offset(Theme.Spacing.md)
            make.centerY.equalToSuperview()
        }

        detailLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        detailLabel.snp.makeConstraints { make in
            make.trailing.equalTo(chevronView.snp.leading).offset(-Theme.Spacing.sm)
            make.centerY.equalToSuperview()
            make.leading.greaterThanOrEqualTo(titleLabel.snp.trailing).offset(Theme.Spacing.sm)
        }

        checkView.snp.makeConstraints { make in
            make.trailing.equalToSuperview().offset(-Theme.Spacing.md)
            make.centerY.equalToSuperview()
        }

        chevronView.snp.makeConstraints { make in
            make.trailing.equalToSuperview().offset(-Theme.Spacing.md)
            make.centerY.equalToSuperview()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(icon: String, tint: UIColor, title: String, detail: String?, accessory: SettingsAccessoryKind) {
        iconView.image = UIImage(
            systemName: icon,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        )
        iconView.tintColor = tint
        badgeContainer.backgroundColor = tint.withAlphaComponent(0.14)

        titleLabel.text = title
        detailLabel.text = detail
        detailLabel.isHidden = detail == nil

        switch accessory {
        case .none:
            chevronView.isHidden = true
            checkView.isHidden = true
        case .chevron:
            chevronView.isHidden = false
            checkView.isHidden = true
        case .check:
            chevronView.isHidden = true
            checkView.isHidden = false
        }

        accessibilityLabel = detail == nil ? title : "\(title), \(detail ?? "")"
        accessibilityTraits = .button
    }
}

// MARK: - SwitchCell

final class SwitchCell: UITableViewCell {

    private let badgeContainer = UIView()
    private let iconView = UIImageView()
    private let titleLabel = UIFactory.label(font: Theme.Typography.body(), color: Theme.Colors.textPrimary)
    private let toggle = UISwitch()
    private var onToggle: ((Bool) -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        backgroundColor = Theme.Colors.surface
        selectionStyle = .none

        badgeContainer.layer.cornerRadius = 8
        badgeContainer.layer.cornerCurve = .continuous
        badgeContainer.addSubview(iconView)
        iconView.snp.makeConstraints { $0.center.equalToSuperview() }

        toggle.onTintColor = Theme.Colors.primary
        toggle.addTarget(self, action: #selector(switchChanged), for: .valueChanged)

        [badgeContainer, titleLabel, toggle].forEach { contentView.addSubview($0) }

        badgeContainer.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(Theme.Spacing.md)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(30)
        }

        titleLabel.snp.makeConstraints { make in
            make.leading.equalTo(badgeContainer.snp.trailing).offset(Theme.Spacing.md)
            make.centerY.equalToSuperview()
        }

        toggle.snp.makeConstraints { make in
            make.trailing.equalToSuperview().offset(-Theme.Spacing.md)
            make.centerY.equalToSuperview()
            make.leading.greaterThanOrEqualTo(titleLabel.snp.trailing).offset(Theme.Spacing.sm)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(
        icon: String,
        tint: UIColor,
        title: String,
        isOn: Bool,
        enabled: Bool = true,
        onToggle: @escaping (Bool) -> Void
    ) {
        iconView.image = UIImage(
            systemName: icon,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        )
        iconView.tintColor = tint
        badgeContainer.backgroundColor = tint.withAlphaComponent(0.14)

        titleLabel.text = title
        toggle.isOn = isOn
        toggle.isEnabled = enabled
        toggle.accessibilityLabel = title
        self.onToggle = onToggle

        accessibilityLabel = title
        accessibilityValue = isOn ? "On" : "Off"
    }

    @objc private func switchChanged() {
        onToggle?(toggle.isOn)
        accessibilityValue = toggle.isOn ? "On" : "Off"
        HapticManager.shared.selection()
    }
}
