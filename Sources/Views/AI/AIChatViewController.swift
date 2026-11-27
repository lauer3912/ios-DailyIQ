import UIKit
import SnapKit

// MARK: - Assistant
//
// A calm chat page: header, suggestion capsules, bubbles and a floating
// composer that rides the keyboard.

final class AIChatViewController: UIViewController {

    private let header = ScreenHeaderView(title: "Assistant", eyebrow: "DailyIQ AI")
    private let subtitleLabel = UIFactory.label(
        "Plans around your energy, schedule and focus time.",
        font: Theme.Typography.caption(),
        color: Theme.Colors.textSecondary,
        lines: 2
    )

    private let quickScroll = UIScrollView()
    private let quickStack = UIStackView()
    private let tableView = UITableView(frame: .zero, style: .plain)

    private let inputCard = CardView(padding: UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8))
    private let inputField = UITextField()
    private let sendButton: UIButton = {
        let button = UIButton(type: .system)
        var config = UIButton.Configuration.filled()
        config.image = UIImage(
            systemName: "arrow.up",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
        )
        config.baseBackgroundColor = Theme.Colors.primary
        config.baseForegroundColor = .white
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 11, leading: 11, bottom: 11, trailing: 11)
        button.configuration = config
        return button
    }()

    private var messages: [ChatMessage] = []
    private let aiService = AISchedulingService.shared

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupQuickActions()
        loadWelcomeMessage()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = Theme.Colors.bgPrimary

        let headerStack = UIStackView(arrangedSubviews: [header, subtitleLabel])
        headerStack.axis = .vertical
        headerStack.spacing = 4

        quickScroll.showsHorizontalScrollIndicator = false
        quickScroll.contentInset = UIEdgeInsets(top: 0, left: Theme.Spacing.page, bottom: 0, right: Theme.Spacing.page)
        quickStack.axis = .horizontal
        quickStack.spacing = Theme.Spacing.sm
        quickScroll.addSubview(quickStack)

        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(MessageCell.self, forCellReuseIdentifier: "MessageCell")
        tableView.keyboardDismissMode = .interactive
        tableView.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 8, right: 0)

        inputField.placeholder = "Ask about your day…"
        inputField.font = Theme.Typography.body()
        inputField.textColor = Theme.Colors.textPrimary
        inputField.backgroundColor = Theme.Colors.surfaceSunken
        inputField.layer.cornerRadius = Theme.CornerRadius.button
        inputField.layer.cornerCurve = .continuous
        inputField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 0))
        inputField.leftViewMode = .always
        inputField.returnKeyType = .send
        inputField.delegate = self
        inputField.accessibilityLabel = "Message input"
        inputField.accessibilityHint = "Type your message to the AI assistant"

        sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
        sendButton.accessibilityLabel = "Send message"
        sendButton.accessibilityHint = "Double tap to send your message"

        [headerStack, quickScroll, tableView, inputCard].forEach { view.addSubview($0) }
        inputCard.content.addSubview(inputField)
        inputCard.content.addSubview(sendButton)

        headerStack.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(Theme.Spacing.sm)
            make.centerX.equalToSuperview()
            make.width.equalToSuperview().offset(-Theme.Spacing.page * 2).priority(999)
            make.width.lessThanOrEqualTo(PageLayout.readableWidth)
        }

        quickScroll.snp.makeConstraints { make in
            make.top.equalTo(headerStack.snp.bottom).offset(Theme.Spacing.md)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(36)
        }

        quickStack.snp.makeConstraints { make in
            make.edges.equalTo(quickScroll.contentLayoutGuide)
            make.height.equalTo(36)
        }

        inputCard.snp.makeConstraints { make in
            make.bottom.equalTo(view.keyboardLayoutGuide.snp.top).offset(-Theme.Spacing.sm)
            make.centerX.equalToSuperview()
            make.width.equalToSuperview().offset(-Theme.Spacing.page * 2).priority(999)
            make.width.lessThanOrEqualTo(PageLayout.readableWidth)
        }

        tableView.snp.makeConstraints { make in
            make.top.equalTo(quickScroll.snp.bottom).offset(Theme.Spacing.sm)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalTo(inputCard.snp.top).offset(-Theme.Spacing.xs)
        }

        inputField.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview()
            make.height.equalTo(40)
        }

        sendButton.snp.makeConstraints { make in
            make.leading.equalTo(inputField.snp.trailing).offset(Theme.Spacing.sm)
            make.trailing.equalToSuperview()
            make.centerY.equalToSuperview()
            make.width.height.equalTo(40)
        }
    }

    private func setupQuickActions() {
        let actions: [(String, String)] = [
            ("Plan my day", "calendar.badge.plus"),
            ("Optimise", "wand.and.stars"),
            ("Insights", "chart.bar.fill"),
            ("Best time", "clock.fill")
        ]

        for (index, action) in actions.enumerated() {
            let button = UIButton(type: .system)
            var config = UIButton.Configuration.plain()
            config.title = action.0
            config.image = UIImage(systemName: action.1)
            config.imagePadding = 6
            config.baseForegroundColor = Theme.Colors.primary
            config.contentInsets = NSDirectionalEdgeInsets(top: 7, leading: 12, bottom: 7, trailing: 12)
            config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = Theme.Typography.captionBold()
                return outgoing
            }
            button.configuration = config
            button.backgroundColor = Theme.Colors.primary.withAlphaComponent(0.10)
            button.layer.cornerRadius = 18
            button.layer.cornerCurve = .continuous
            button.tag = index
            button.addTarget(self, action: #selector(quickActionTapped(_:)), for: .touchUpInside)
            button.accessibilityLabel = action.0
            quickStack.addArrangedSubview(button)
        }
    }

    private func loadWelcomeMessage() {
        messages = [ChatMessage(
            content: "Hi — I'm your scheduling assistant.\n\nI can plan your day around your energy, find your best focus window and explain what your week looks like. What would you like to do first?",
            isFromUser: false,
            timestamp: Date()
        )]
        tableView.reloadData()
    }

    // MARK: - Actions

    @objc private func sendTapped() {
        guard let text = inputField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return }

        addUserMessage(text)
        inputField.text = ""
        HapticManager.shared.impact(.light)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            self?.generateAIResponse(for: text)
        }
    }

    @objc private func quickActionTapped(_ sender: UIButton) {
        let actions = [
            "Schedule a new task for me",
            "Optimize my schedule for higher productivity",
            "Show my productivity insights for this week",
            "What is my best time to focus?"
        ]
        guard sender.tag < actions.count else { return }
        let action = actions[sender.tag]
        addUserMessage(action)
        HapticManager.shared.selection()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            self?.generateAIResponse(for: action)
        }
    }

    private func addUserMessage(_ text: String) {
        messages.append(ChatMessage(content: text, isFromUser: true, timestamp: Date()))
        tableView.reloadData()
        scrollToBottom()
    }

    private func generateAIResponse(for userMessage: String) {
        let lower = userMessage.lowercased()
        let response: String

        if lower.contains("schedule") || lower.contains("task") || lower.contains("plan") {
            response = generateScheduleResponse()
        } else if lower.contains("optimize") || lower.contains("productive") {
            response = generateOptimizeResponse()
        } else if lower.contains("insight") || lower.contains("report") || lower.contains("stats") {
            response = generateInsightsResponse()
        } else if lower.contains("best time") || lower.contains("peak") || lower.contains("focus") {
            response = generateBestTimeResponse()
        } else {
            response = generateGeneralResponse(userMessage)
        }

        messages.append(ChatMessage(content: response, isFromUser: false, timestamp: Date()))
        tableView.reloadData()
        scrollToBottom()
    }

    private func generateScheduleResponse() -> String {
        """
        Here's how I'd shape today:

        • 9–11 AM — your peak window: deep work first.
        • 11–12 — short admin and replies.
        • 2–4 PM — meetings and collaboration.
        • After 5 — light tasks to wind down.

        Add the task and I'll place it in the first free high-energy slot.
        """
    }

    private func generateOptimizeResponse() -> String {
        let peakHours = aiService.detectPeakHours()
        let highHours = peakHours.high.isEmpty
            ? "9:00, 10:00"
            : peakHours.high.prefix(3).map { "\($0):00" }.joined(separator: ", ")

        return """
        Peak energy looks like \(highHours).

        Three changes worth making:
        • Move P0/P1 work into those hours.
        • Keep 10-minute gaps between focus blocks.
        • Push meetings past 2 PM.

        Want me to rebuild today's schedule this way?
        """
    }

    private func generateInsightsResponse() -> String {
        """
        Your week at a glance:

        • Tasks completed: check Insights for the live count.
        • Focus time: recorded by the focus timer, not estimated.
        • Best day: shown on the Insights score card.

        Open Insights for the full breakdown, or ask me about a single metric.
        """
    }

    private func generateBestTimeResponse() -> String {
        """
        Best focus windows:

        High energy — 9:00–11:00 and 15:00–17:00
        Medium — 11:00–12:00 and 14:00–15:00
        Low — 13:00–14:00 and after 19:00

        I'll schedule your next task in the first free high-energy slot.
        """
    }

    private func generateGeneralResponse(_ message: String) -> String {
        """
        I can help with "\(message)" by working from your own data:

        • Scheduling — place a task in your best free slot.
        • Focus — pick the next task and set the timer.
        • Insights — explain your completion rate and focus minutes.

        Try "plan my afternoon" or "what should I focus on next?".
        """
    }

    private func scrollToBottom() {
        guard !messages.isEmpty else { return }
        tableView.scrollToRow(at: IndexPath(row: messages.count - 1, section: 0), at: .bottom, animated: true)
    }
}

// MARK: - Table

extension AIChatViewController: UITableViewDelegate, UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        messages.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "MessageCell", for: indexPath) as! MessageCell
        cell.configure(with: messages[indexPath.row])
        return cell
    }
}

// MARK: - Text field

extension AIChatViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        sendTapped()
        return true
    }
}

// MARK: - ChatMessage

struct ChatMessage {
    let id = UUID()
    let content: String
    let isFromUser: Bool
    let timestamp: Date
}

// MARK: - MessageCell

final class MessageCell: UITableViewCell {

    private let bubble = UIView()
    private let bubbleGradient = GradientView(colors: Theme.Gradients.primary)
    private let messageLabel = UIFactory.label(font: Theme.Typography.body(), color: Theme.Colors.textPrimary, lines: 0)
    private let avatar = IconBadgeView(symbol: "sparkles", tint: Theme.Colors.primary, size: 26, filled: true)


    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        backgroundColor = .clear
        selectionStyle = .none
        contentView.backgroundColor = .clear

        bubble.layer.cornerRadius = 18
        bubble.layer.cornerCurve = .continuous
        bubble.clipsToBounds = true

        bubbleGradient.layer.cornerRadius = 18
        bubbleGradient.layer.cornerCurve = .continuous
        bubbleGradient.isUserInteractionEnabled = false
        bubble.addSubview(bubbleGradient)
        bubble.addSubview(messageLabel)

        contentView.addSubview(avatar)
        contentView.addSubview(bubble)

        bubbleGradient.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        messageLabel.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14))
        }

        avatar.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(Theme.Spacing.page)
            make.bottom.equalTo(bubble.snp.bottom)
        }

        messageLabel.setContentCompressionResistancePriority(.required, for: .vertical)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with message: ChatMessage) {
        messageLabel.text = message.content

        if message.isFromUser {
            avatar.isHidden = true
            bubble.backgroundColor = .clear
            bubbleGradient.isHidden = false
            messageLabel.textColor = Theme.Colors.onPrimary
            accessibilityLabel = "You said: \(message.content)"
        } else {
            avatar.isHidden = false
            bubble.backgroundColor = Theme.Colors.surface
            bubbleGradient.isHidden = true
            messageLabel.textColor = Theme.Colors.textPrimary
            accessibilityLabel = "Assistant said: \(message.content)"
        }

        layoutBubble(isUser: message.isFromUser)
        isAccessibilityElement = true
    }

    private func layoutBubble(isUser: Bool) {
        bubble.snp.remakeConstraints { make in
            make.top.equalToSuperview().offset(5)
            make.bottom.equalToSuperview().offset(-5)
            make.width.lessThanOrEqualTo(contentView.snp.width).multipliedBy(0.78)
            make.width.lessThanOrEqualTo(560)
            if isUser {
                make.trailing.equalToSuperview().offset(-Theme.Spacing.page)
                make.leading.greaterThanOrEqualToSuperview().offset(56)
            } else {
                make.leading.equalTo(avatar.snp.trailing).offset(Theme.Spacing.sm)
                make.trailing.lessThanOrEqualToSuperview().offset(-Theme.Spacing.page)
            }
        }
    }
}
