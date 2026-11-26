import UIKit
import SnapKit

/// The one dark surface in the app: the focus session hero.
///
/// Shows the next task and its length, counts down with rounded numerals and
/// records the session when it reaches zero.
final class FocusTimerCard: CardView {

    /// Fires when a focus countdown reaches zero, with the session length in minutes.
    var onSessionCompleted: ((Int) -> Void)?

    private let eyebrowLabel = UIFactory.eyebrow("Up next", color: UIColor.white.withAlphaComponent(0.62))
    private let titleLabel = UIFactory.label(
        font: Theme.Typography.heading3(),
        color: .white,
        lines: 2
    )
    private let timerLabel = UIFactory.label(font: Theme.Typography.timer(42), color: .white)
    private let statusLabel = UIFactory.label(
        "Ready when you are",
        font: Theme.Typography.caption(),
        color: UIColor.white.withAlphaComponent(0.62)
    )
    private let startButton = UIButton(type: .system)
    private let resetButton: CircleIconButton

    private var timer: Timer?
    private var totalSeconds: Int = 25 * 60
    private var remainingSeconds: Int = 25 * 60
    private var isRunning: Bool = false
    private var currentTaskId: UUID?

    init() {
        resetButton = CircleIconButton(
            symbol: "arrow.counterclockwise",
            tint: UIColor.white.withAlphaComponent(0.85),
            size: 34,
            background: UIColor.white.withAlphaComponent(0.12)
        )
        super.init(padding: UIEdgeInsets(top: 18, left: 18, bottom: 18, right: 18))

        applyGradient(Theme.Gradients.hero)

        var config = UIButton.Configuration.filled()
        config.title = "Start"
        config.baseBackgroundColor = Theme.Colors.heroAction
        config.baseForegroundColor = UIColor(hex: "06120D")
        config.cornerStyle = .fixed
        config.background.cornerRadius = Theme.CornerRadius.button
        config.contentInsets = NSDirectionalEdgeInsets(top: 11, leading: 22, bottom: 11, trailing: 22)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = Theme.Typography.bodyBold()
            return outgoing
        }
        startButton.configuration = config
        startButton.addTarget(self, action: #selector(toggleTimer), for: .touchUpInside)
        startButton.accessibilityLabel = "Start focus timer"
        startButton.accessibilityHint = "Double tap to start or pause the focus timer"

        resetButton.addTarget(self, action: #selector(resetTimer), for: .touchUpInside)
        resetButton.accessibilityLabel = "Reset focus timer"

        eyebrowLabel.accessibilityLabel = "Up next"
        titleLabel.text = "No task scheduled"
        titleLabel.accessibilityLabel = "Task: No task scheduled"

        timerLabel.accessibilityTraits = .updatesFrequently
        timerLabel.accessibilityLabel = "Focus timer, 25 minutes remaining"

        let topRow = UIStackView(arrangedSubviews: [eyebrowLabel, UIView(), resetButton])
        topRow.axis = .horizontal
        topRow.alignment = .center

        let actionColumn = UIStackView(arrangedSubviews: [timerLabel, statusLabel])
        actionColumn.axis = .vertical
        actionColumn.spacing = 0
        actionColumn.alignment = .leading

        let bottomRow = UIStackView(arrangedSubviews: [actionColumn, UIView(), startButton])
        bottomRow.axis = .horizontal
        bottomRow.alignment = .center
        bottomRow.spacing = Theme.Spacing.md

        let stack = UIStackView(arrangedSubviews: [topRow, titleLabel, bottomRow])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.sm
        stack.setCustomSpacing(Theme.Spacing.md, after: titleLabel)

        content.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: - Configuration

    /// Points the timer at the next task on the schedule.
    /// The countdown is only reset when it is not running, so a refresh of the
    /// Today screen never interrupts a session in progress.
    func configure(task: Task?) {
        currentTaskId = task?.id
        titleLabel.text = task?.title ?? "No task scheduled"
        titleLabel.accessibilityLabel = "Task: \(task?.title ?? "No task scheduled")"

        guard !isRunning else { return }

        let minutes = min(120, max(1, task?.estimatedMinutes ?? 25))
        totalSeconds = minutes * 60
        remainingSeconds = totalSeconds
        timerLabel.textColor = .white
        statusLabel.text = "\(minutes) min session"
        setStartTitle("Start")
        updateTimerLabel()
    }

    func currentTaskIdentifier() -> UUID? {
        currentTaskId
    }

    // MARK: - Timer

    @objc private func toggleTimer() {
        if isRunning {
            stopTimer()
            isRunning = false
            setStartTitle("Resume")
            statusLabel.text = "Paused"
            HapticManager.shared.impact(.light)
        } else {
            if remainingSeconds <= 0 {
                remainingSeconds = totalSeconds
            }
            startTimer()
            isRunning = true
            setStartTitle("Pause")
            statusLabel.text = "Focusing now"
            HapticManager.shared.impact(.medium)
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.remainingSeconds -= 1
            self.updateTimerLabel()
            if self.remainingSeconds <= 0 {
                self.finishSession()
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func finishSession() {
        stopTimer()
        isRunning = false
        timerLabel.text = "00:00"
        timerLabel.textColor = Theme.Colors.heroAction
        statusLabel.text = "Session complete"
        setStartTitle("Start")
        updateTimerLabel()

        HapticManager.shared.notification(.success)
        let minutes = max(1, totalSeconds / 60)
        onSessionCompleted?(minutes)
    }

    @objc private func resetTimer() {
        stopTimer()
        isRunning = false
        remainingSeconds = totalSeconds
        timerLabel.textColor = .white
        statusLabel.text = "\(totalSeconds / 60) min session"
        setStartTitle("Start")
        updateTimerLabel()
        HapticManager.shared.selection()
    }

    private func setStartTitle(_ title: String) {
        startButton.configuration?.title = title
        startButton.accessibilityLabel = "\(title) focus timer"
    }

    private func updateTimerLabel() {
        let clamped = max(0, remainingSeconds)
        timerLabel.text = String(format: "%02d:%02d", clamped / 60, clamped % 60)
        timerLabel.accessibilityLabel = "Focus timer, \(clamped / 60) minutes \(clamped % 60) seconds remaining"
    }
}
