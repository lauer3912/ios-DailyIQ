import UIKit
import SnapKit

// MARK: - New task
//
// Two grouped cards: what the task is, and how it should be handled.

final class AddTaskViewController: UIViewController {

    var onTaskAdded: (() -> Void)?

    private let taskService = TaskService.shared
    private let notificationService = NotificationService.shared

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let titleField = UITextField()
    private let notesField = UITextField()
    private let durationLabel = UIFactory.label(
        "30 min",
        font: Theme.Typography.bodyBold(),
        color: Theme.Colors.textPrimary,
        alignment: .right
    )
    private let durationStepper = UIStepper()
    private let dueDatePicker = UIDatePicker()

    private let prioritySegment: UISegmentedControl = {
        let segment = UISegmentedControl(items: Priority.allCases.map { $0.displayName })
        segment.selectedSegmentIndex = 2
        segment.selectedSegmentTintColor = Theme.Colors.primary
        segment.setTitleTextAttributes([.foregroundColor: Theme.Colors.onPrimary], for: .selected)
        segment.setTitleTextAttributes([.foregroundColor: Theme.Colors.textPrimary], for: .normal)
        return segment
    }()

    private let categoryButton = UIButton(type: .system)
    private let energyButton = UIButton(type: .system)

    private var selectedPriority: Priority = .p2
    private var selectedCategory: Category = .personal
    private var selectedEnergy: EnergyLevel = .medium
    private var selectedDueDate: Date?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardDismissal()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = Theme.Colors.bgPrimary
        navigationItem.title = "New task"
        navigationController?.navigationBar.tintColor = Theme.Colors.primary

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelTapped)
        )

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)
        scrollView.keyboardDismissMode = .interactive
        scrollView.showsVerticalScrollIndicator = false

        scrollView.snp.makeConstraints { $0.edges.equalToSuperview() }

        contentStack.axis = .vertical
        contentStack.spacing = Theme.Spacing.lg
        contentStack.snp.makeConstraints { make in
            make.top.equalTo(scrollView.contentLayoutGuide.snp.top).offset(Theme.Spacing.md)
            make.bottom.equalTo(scrollView.contentLayoutGuide.snp.bottom).offset(-Theme.Spacing.xxl)
            make.leading.equalTo(scrollView.contentLayoutGuide.snp.leading).offset(Theme.Spacing.page)
            make.trailing.equalTo(scrollView.contentLayoutGuide.snp.trailing).offset(-Theme.Spacing.page)
            make.width.equalTo(scrollView.frameLayoutGuide).offset(-Theme.Spacing.page * 2)
        }

        contentStack.addArrangedSubview(makeDetailsCard())
        contentStack.addArrangedSubview(makeSchedulingCard())
        contentStack.addArrangedSubview(makeAddButton())
    }

    private func makeDetailsCard() -> UIView {
        let card = CardView()
        let eyebrow = UIFactory.eyebrow("The task")

        titleField.attributedPlaceholder = NSAttributedString(
            string: "What needs doing?",
            attributes: [.foregroundColor: Theme.Colors.textTertiary]
        )
        titleField.font = Theme.Typography.bodyBold()
        titleField.textColor = Theme.Colors.textPrimary
        titleField.backgroundColor = Theme.Colors.surfaceSunken
        titleField.layer.cornerRadius = Theme.CornerRadius.button
        titleField.layer.cornerCurve = .continuous
        titleField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 0))
        titleField.leftViewMode = .always
        titleField.accessibilityLabel = "Task title"
        titleField.accessibilityHint = "Enter the title of your task"

        notesField.attributedPlaceholder = NSAttributedString(
            string: "Notes (optional)",
            attributes: [.foregroundColor: Theme.Colors.textTertiary]
        )
        notesField.font = Theme.Typography.body()
        notesField.textColor = Theme.Colors.textPrimary
        notesField.backgroundColor = Theme.Colors.surfaceSunken
        notesField.layer.cornerRadius = Theme.CornerRadius.button
        notesField.layer.cornerCurve = .continuous
        notesField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 0))
        notesField.leftViewMode = .always
        notesField.accessibilityLabel = "Task notes"

        titleField.snp.makeConstraints { $0.height.equalTo(48) }
        notesField.snp.makeConstraints { $0.height.equalTo(48) }

        let stack = UIStackView(arrangedSubviews: [eyebrow, titleField, notesField])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.sm

        card.content.addSubview(stack)
        stack.snp.makeConstraints { $0.edges.equalToSuperview() }
        return card
    }

    private func makeSchedulingCard() -> UIView {
        let card = CardView()
        let eyebrow = UIFactory.eyebrow("Scheduling")

        durationStepper.minimumValue = 5
        durationStepper.maximumValue = 240
        durationStepper.value = 30
        durationStepper.stepValue = 5
        durationStepper.addTarget(self, action: #selector(durationChanged), for: .valueChanged)
        durationStepper.accessibilityLabel = "Task duration stepper"

        let durationRow = UIStackView(arrangedSubviews: [
            UIFactory.label("Duration", font: Theme.Typography.body(), color: Theme.Colors.textPrimary),
            UIView(),
            durationLabel,
            durationStepper
        ])
        durationRow.axis = .horizontal
        durationRow.spacing = Theme.Spacing.sm
        durationRow.alignment = .center

        prioritySegment.addTarget(self, action: #selector(priorityChanged), for: .valueChanged)
        prioritySegment.accessibilityLabel = "Task priority selector"
        prioritySegment.snp.makeConstraints { $0.height.equalTo(34) }

        configureMenuButton(categoryButton, icon: selectedCategory.iconName, title: selectedCategory.displayName)
        categoryButton.menu = createCategoryMenu()
        categoryButton.showsMenuAsPrimaryAction = true

        configureMenuButton(energyButton, icon: "battery.50", title: selectedEnergy.displayName)
        energyButton.menu = createEnergyMenu()
        energyButton.showsMenuAsPrimaryAction = true

        let categoryRow = labelledRow(
            icon: "square.grid.2x2.fill",
            tint: Theme.Colors.dataIndigo,
            title: "Category",
            control: categoryButton
        )
        let energyRow = labelledRow(
            icon: "bolt.fill",
            tint: Theme.Colors.dataOrange,
            title: "Energy",
            control: energyButton
        )

        dueDatePicker.datePickerMode = .dateAndTime
        dueDatePicker.preferredDatePickerStyle = .compact
        dueDatePicker.minimumDate = Date()
        dueDatePicker.maximumDate = Date().adding(days: 365)
        dueDatePicker.addTarget(self, action: #selector(dueDateChanged), for: .valueChanged)

        let dueRow = labelledRow(
            icon: "calendar.badge.clock",
            tint: Theme.Colors.dataTeal,
            title: "Due",
            control: dueDatePicker
        )

        let stack = UIStackView(arrangedSubviews: [
            eyebrow, durationRow, prioritySegment, categoryRow, energyRow, dueRow
        ])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.md

        card.content.addSubview(stack)
        stack.snp.makeConstraints { $0.edges.equalToSuperview() }
        return card
    }

    private func labelledRow(icon: String, tint: UIColor, title: String, control: UIView) -> UIView {
        let badge = IconBadgeView(symbol: icon, tint: tint, size: 28)
        let label = UIFactory.label(title, font: Theme.Typography.body(), color: Theme.Colors.textPrimary)

        let row = UIStackView(arrangedSubviews: [badge, label, UIView(), control])
        row.axis = .horizontal
        row.spacing = Theme.Spacing.sm + 2
        row.alignment = .center
        return row
    }

    private func configureMenuButton(_ button: UIButton, icon: String, title: String) {
        var config = UIButton.Configuration.gray()
        config.title = title
        config.image = UIImage(systemName: icon)
        config.imagePadding = 6
        config.baseForegroundColor = Theme.Colors.textPrimary
        config.background.backgroundColor = Theme.Colors.surfaceSunken
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = Theme.Typography.captionBold()
            return outgoing
        }
        button.configuration = config
        button.showsMenuAsPrimaryAction = true
    }

    private func makeAddButton() -> UIView {
        let button = PrimaryButton(title: "Add task", symbol: "plus")
        button.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        button.accessibilityLabel = "Add task"
        return button
    }

    private func setupKeyboardDismissal() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboardTapped))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    // MARK: - Menus

    private func createCategoryMenu() -> UIMenu {
        UIMenu(title: "Category", children: Category.allCases.map { category in
            UIAction(title: category.displayName, image: UIImage(systemName: category.iconName)) { [weak self] _ in
                guard let self else { return }
                self.selectedCategory = category
                self.configureMenuButton(self.categoryButton, icon: category.iconName, title: category.displayName)
                self.categoryButton.menu = self.createCategoryMenu()
                HapticManager.shared.selection()
            }
        })
    }

    private func createEnergyMenu() -> UIMenu {
        UIMenu(title: "Energy required", children: EnergyLevel.allCases.map { level in
            let icon: String
            switch level {
            case .low: icon = "battery.25"
            case .medium: icon = "battery.50"
            case .high: icon = "battery.100"
            }
            return UIAction(title: level.displayName, image: UIImage(systemName: icon)) { [weak self] _ in
                guard let self else { return }
                self.selectedEnergy = level
                self.configureMenuButton(self.energyButton, icon: icon, title: level.displayName)
                self.energyButton.menu = self.createEnergyMenu()
                HapticManager.shared.selection()
            }
        })
    }

    // MARK: - Actions

    @objc private func durationChanged() {
        durationLabel.text = "\(Int(durationStepper.value)) min"
        HapticManager.shared.selection()
    }

    @objc private func priorityChanged() {
        selectedPriority = Priority(rawValue: prioritySegment.selectedSegmentIndex) ?? .p2
        HapticManager.shared.selection()
    }

    @objc private func dueDateChanged() {
        selectedDueDate = dueDatePicker.date
        HapticManager.shared.selection()
    }

    @objc private func dismissKeyboardTapped() {
        view.endEditing(true)
    }

    @objc private func cancelTapped() {
        dismiss(animated: true)
    }

    @objc private func saveTapped() {
        guard let title = titleField.text?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else {
            showAlert(title: "Missing title", message: "Give the task a name so it can be scheduled.")
            titleField.shake()
            return
        }

        let task = Task(
            title: title,
            notes: notesField.text?.isEmpty == true ? nil : notesField.text,
            estimatedMinutes: Int(durationStepper.value),
            priority: selectedPriority,
            category: selectedCategory,
            energyRequired: selectedEnergy,
            dueDate: selectedDueDate,
            recurring: nil,
            status: .pending
        )

        taskService.createTask(task)

        if let dueDate = selectedDueDate {
            notificationService.scheduleTaskNotification(for: task, at: dueDate)
        }

        HapticManager.shared.notification(.success)
        onTaskAdded?()
        dismiss(animated: true)
    }
}
