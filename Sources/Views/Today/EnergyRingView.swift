import UIKit
import SnapKit

/// The big energy ring: a conic emerald sweep under a rounded numeral, the
/// same shape language as VitaMind's vitality ring.
final class EnergyRingView: UIView {

    private let trackLayer = CAShapeLayer()
    private let gradientLayer = CAGradientLayer()
    private let ringMask = CAShapeLayer()

    private let percentLabel = UIFactory.label(
        font: Theme.Typography.statNumber(40),
        color: Theme.Colors.textPrimary,
        alignment: .center
    )
    private let captionLabel = UIFactory.eyebrow("Energy", color: Theme.Colors.textSecondary)

    private var currentEnergy: Int = 70
    private let lineWidth: CGFloat = 15
    private var lastLayoutSize: CGSize = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        backgroundColor = .clear

        trackLayer.fillColor = UIColor.clear.cgColor
        trackLayer.strokeColor = Theme.Colors.surfaceSunken.cgColor
        trackLayer.lineWidth = lineWidth
        trackLayer.lineCap = .round
        layer.addSublayer(trackLayer)

        gradientLayer.type = .conic
        gradientLayer.colors = [
            Theme.Colors.primary.cgColor,
            Theme.Colors.primaryBright.cgColor,
            Theme.Colors.dataTeal.cgColor,
            Theme.Colors.primary.cgColor
        ]
        gradientLayer.locations = [0, 0.4, 0.72, 1]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.5)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)

        ringMask.fillColor = UIColor.clear.cgColor
        ringMask.strokeColor = UIColor.black.cgColor
        ringMask.lineWidth = lineWidth
        ringMask.lineCap = .round
        ringMask.strokeEnd = 0
        gradientLayer.mask = ringMask
        layer.addSublayer(gradientLayer)

        percentLabel.text = "70%"
        percentLabel.accessibilityTraits = .updatesFrequently
        percentLabel.adjustsFontSizeToFitWidth = true
        percentLabel.minimumScaleFactor = 0.6
        captionLabel.textAlignment = .center

        addSubview(percentLabel)
        addSubview(captionLabel)

        percentLabel.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().offset(-6)
            make.leading.trailing.equalToSuperview().inset(22)
        }

        captionLabel.snp.makeConstraints { make in
            make.top.equalTo(percentLabel.snp.bottom).offset(1)
            make.centerX.equalToSuperview()
        }

        snp.makeConstraints { $0.width.height.equalTo(150) }
        isAccessibilityElement = true
        accessibilityLabel = "Energy level, 70 percent"

        refreshColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (ring: EnergyRingView, _) in
            ring.refreshColors()
        }
    }

    private func refreshColors() {
        trackLayer.strokeColor = Theme.Colors.surfaceSunken.cgColor
        gradientLayer.colors = [
            Theme.Colors.primary.cgColor,
            Theme.Colors.primaryBright.cgColor,
            Theme.Colors.dataTeal.cgColor,
            Theme.Colors.primary.cgColor
        ]
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        guard bounds.size != lastLayoutSize, bounds.width > 0 else { return }
        lastLayoutSize = bounds.size

        gradientLayer.frame = bounds
        ringMask.frame = bounds

        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = min(bounds.width, bounds.height) / 2 - lineWidth / 2
        guard radius > 0 else { return }

        let path = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: -.pi / 2,
            endAngle: .pi * 1.5,
            clockwise: true
        )
        trackLayer.path = path.cgPath
        trackLayer.frame = bounds
        ringMask.path = path.cgPath

        applyStroke(animated: false)
    }

    func setEnergyLevel(_ level: Int) {
        currentEnergy = min(100, max(0, level))
        percentLabel.text = "\(currentEnergy)%"
        accessibilityLabel = "Energy level, \(currentEnergy) percent"
        applyStroke(animated: true)
    }

    private func applyStroke(animated: Bool) {
        let target = CGFloat(currentEnergy) / 100.0
        if animated {
            let animation = CABasicAnimation(keyPath: "strokeEnd")
            animation.fromValue = ringMask.strokeEnd
            animation.toValue = target
            animation.duration = 0.8
            animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
            ringMask.strokeEnd = target
            ringMask.add(animation, forKey: "strokeEnd")
        } else {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            ringMask.strokeEnd = target
            CATransaction.commit()
        }
    }
}
