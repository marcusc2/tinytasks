import UIKit

extension UIColor {
    static let tinySecondary = UIColor { traits in
        if traits.accessibilityContrast == .high { return .label }
        return UIColor(white: traits.userInterfaceStyle == .dark ? 0.69 : 0.39, alpha: 1)
    }

    static let tinyAccent = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.35, green: 0.88, blue: 0.76, alpha: 1)
            : UIColor(red: 0, green: 0.43, blue: 0.37, alpha: 1)
    }
}

extension UIFont {
    static func rounded(_ style: TextStyle, size: CGFloat, weight: Weight) -> UIFont {
        let base = systemFont(ofSize: size, weight: weight)
        let descriptor = base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
        return UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(descriptor: descriptor, size: size))
    }
}

extension UILabel {
    static func styled(_ style: UIFont.TextStyle, color: UIColor = .label) -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.numberOfLines = 0
        return label
    }
}

extension UIStackView {
    static func column(_ views: [UIView], spacing: CGFloat = 8) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: views)
        stack.axis = .vertical
        stack.spacing = spacing
        return stack
    }

    func pin(to container: UIView, inset: CGFloat, vertical: CGFloat? = nil) {
        container.addSubview(self)
        translatesAutoresizingMaskIntoConstraints = false
        let bottom = bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -(vertical ?? inset))
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: inset),
            trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -inset),
            topAnchor.constraint(equalTo: container.topAnchor, constant: vertical ?? inset), bottom
        ])
    }
}

final class ProgressRing: UIView {
    var fraction: CGFloat = 0 { didSet { setNeedsDisplay() } }

    override func draw(_ rect: CGRect) {
        let circle = UIBezierPath(ovalIn: bounds.insetBy(dx: 2, dy: 2))
        circle.lineWidth = 3
        UIColor.systemGray4.setStroke()
        circle.stroke()
        guard fraction > 0 else { return }
        let arc = UIBezierPath(arcCenter: CGPoint(x: bounds.midX, y: bounds.midY),
                               radius: bounds.width / 2 - 2, startAngle: -.pi / 2,
                               endAngle: -.pi / 2 + fraction * 2 * .pi, clockwise: true)
        arc.lineCapStyle = .round
        arc.lineWidth = 3
        UIColor.tinyAccent.setStroke()
        arc.stroke()
    }
}

final class ProjectCard: UITableViewCell {
    private let name = UILabel.styled(.headline)
    private let notes = UILabel.styled(.subheadline, color: .tinySecondary)
    private let status = UILabel.styled(.footnote, color: .tinySecondary)
    private let dateLabel = UILabel.styled(.footnote, color: .tinySecondary)
    private let metadata = UIStackView()
    private let ring = ProgressRing()
    private let bar = UIProgressView(progressViewStyle: .default)

    init() {
        super.init(style: .default, reuseIdentifier: "project")
        bar.progressTintColor = .tinyAccent
        bar.trackTintColor = .quaternarySystemFill
        notes.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 14))
        metadata.addArrangedSubview(status)
        metadata.addArrangedSubview(dateLabel)
        dateLabel.setContentHuggingPriority(.required, for: .horizontal)
        dateLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        let stack = UIStackView.column([name, notes, metadata, bar], spacing: 6)
        stack.setCustomSpacing(16, after: notes)
        stack.setCustomSpacing(10, after: metadata)
        ring.isOpaque = false
        ring.contentMode = .redraw
        ring.widthAnchor.constraint(equalToConstant: 28).isActive = true
        ring.heightAnchor.constraint(equalToConstant: 28).isActive = true
        let row = UIStackView(arrangedSubviews: [ring, stack])
        row.alignment = .center
        row.spacing = 14
        row.pin(to: contentView, inset: 26, vertical: 16)
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) { fatalError("Use init()") }

    func configure(_ project: TinyTasksProject, detail: Bool = false) {
        name.font = .rounded(detail ? .title3 : .headline, size: detail ? 20 : 17, weight: .semibold)
        updateHeaderLayout()
        name.text = project.item
        notes.text = project.itemDescription
        notes.isHidden = !detail || project.itemDescription.isEmpty
        status.text = project.summary
        status.isHidden = project.tasks.isEmpty
        dateLabel.text = project.hasDueDate ? "Due " + DateFormatter.localizedString(
            from: project.date, dateStyle: .short, timeStyle: .none) : nil
        dateLabel.isHidden = !project.hasDueDate || (!detail && !project.tasks.isEmpty)
        metadata.isHidden = status.isHidden && dateLabel.isHidden
        let count = project.tasks.count
        bar.isHidden = !detail || count == 0
        let fraction = count == 0 ? 0 : CGFloat(project.tasks.filter { $0.isCompleted }.count) / CGFloat(count)
        ring.isHidden = detail
        ring.fraction = fraction
        bar.progress = Float(fraction)
        accessoryType = detail ? .none : .disclosureIndicator
        selectionStyle = detail ? .none : .default
        accessibilityLabel = [name.text, notes.isHidden ? nil : notes.text, status.text, dateLabel.isHidden ? nil : dateLabel.text]
            .compactMap { $0 }.joined(separator: ", ")
        accessibilityTraits = detail ? .staticText : .button
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateHeaderLayout()
    }

    private func updateHeaderLayout() {
        let large = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        name.numberOfLines = large ? 0 : 1
        metadata.axis = large ? .vertical : .horizontal
        metadata.spacing = large ? 4 : 12
        name.adjustsFontSizeToFitWidth = name.numberOfLines == 1
        name.minimumScaleFactor = 0.85
        name.lineBreakMode = .byTruncatingTail
    }
}

final class TaskRow: UITableViewCell {
    private let mark = UIButton(type: .system)
    var onToggle: (() -> Void)?

    @objc private func toggle() { onToggle?() }
    private let title = UILabel.styled(.callout)
    private let estimate = UILabel.styled(.footnote, color: .tinySecondary)
    private let labels = UIStackView()

    init() {
        super.init(style: .default, reuseIdentifier: "task")
        title.font = .rounded(.callout, size: 16, weight: .regular)
        estimate.setContentHuggingPriority(.required, for: .horizontal)
        estimate.setContentCompressionResistancePriority(.required, for: .horizontal)
        labels.addArrangedSubview(title)
        labels.addArrangedSubview(estimate)
        updateLabelLayout()
        mark.addTarget(self, action: #selector(toggle), for: .touchUpInside)
        mark.widthAnchor.constraint(equalToConstant: 44).isActive = true
        mark.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        let row = UIStackView(arrangedSubviews: [mark, labels])
        row.alignment = .center
        row.spacing = 1
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins.trailing = 11
        row.pin(to: contentView, inset: 15, vertical: 6)
        separatorInset = UIEdgeInsets(top: 0, left: 60, bottom: 0, right: 26)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityHint = "Double tap to edit."
    }

    required init?(coder: NSCoder) { fatalError("Use init()") }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateLabelLayout()
    }

    private func updateLabelLayout() {
        let large = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        labels.axis = large ? .vertical : .horizontal
        labels.spacing = large ? 3 : 10
    }

    func configure(_ task: TinyTask) {
        let done = task.isCompleted
        mark.tintColor = done ? .tinyAccent : .tinySecondary
        mark.setImage(UIImage(systemName: done ? "checkmark.circle.fill" : "circle",
                             withConfiguration: UIImage.SymbolConfiguration(pointSize: 19)), for: .normal)
        title.textColor = done ? .tinySecondary : .label
        title.attributedText = NSAttributedString(string: task.task, attributes: [
            .strikethroughStyle: done ? NSUnderlineStyle.single.rawValue : 0
        ])
        estimate.text = done ? nil : task.minutes.map(durationText)
        estimate.isHidden = estimate.text == nil
        accessibilityCustomActions = [UIAccessibilityCustomAction(name: done ? "Reopen" : "Complete") { [weak self] _ in
            self?.onToggle?()
            return true
        }]
        accessibilityLabel = task.task
        accessibilityValue = done ? "Completed" : task.minutes.map { "Incomplete, \($0) minutes" } ?? "Incomplete"
    }
}

final class EmptyCard: UITableViewCell {
    init(projects: Bool) {
        super.init(style: .default, reuseIdentifier: nil)
        directionalLayoutMargins = .init(top: 14, leading: 26, bottom: 14, trailing: 26)
        imageView?.image = UIImage(systemName: "plus.circle.fill")
        textLabel?.text = projects ? "New Project" : "New Task"
        textLabel?.textColor = .tinyAccent
        accessibilityTraits = .button
    }

    required init?(coder: NSCoder) { fatalError("Use init(projects:)") }
}

class EditorController: UIViewController {
    let textField = UITextField()
    private let scroll = UIScrollView()
    private let fields = UIStackView.column([], spacing: 4)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        scroll.keyboardDismissMode = .interactive
        scroll.alwaysBounceVertical = true
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: safe.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: safe.bottomAnchor)
        ])
        fields.pin(to: scroll, inset: 26)
        fields.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -52).isActive = true
        textField.addTarget(self, action: #selector(updateSave), for: .editingChanged)
        textField.returnKeyType = .next
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardChanged),
            name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }

    @objc func updateSave() {
        navigationItem.rightBarButtonItem?.isEnabled = !(textField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func addOptions(_ options: UIView) {
        if let last = fields.arrangedSubviews.last { fields.setCustomSpacing(14, after: last) }
        fields.addArrangedSubview(options)
    }

    @objc private func keyboardChanged(_ notification: Notification) {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let overlap = scroll.bounds.intersection(scroll.convert(frame, from: nil)).height
        scroll.contentInset.bottom = overlap
        scroll.verticalScrollIndicatorInsets.bottom = overlap
        revealActiveField()
    }

    func revealActiveField() {
        func focused(in view: UIView) -> UIView? {
            if view.isFirstResponder { return view }
            for child in view.subviews {
                if let active = focused(in: child) { return active }
            }
            return nil
        }
        guard let field = focused(in: fields) else { return }
        var rect = field.bounds
        if let notes = field as? UITextView, let end = notes.selectedTextRange?.end {
            rect = notes.caretRect(for: end)
        }
        scroll.scrollRectToVisible(field.convert(rect, to: scroll).insetBy(dx: 0, dy: -12), animated: true)
    }

    func addField(_ title: String, _ control: UIView, placeholder: String = "") {
        control.accessibilityLabel = title
        if let field = control as? UITextField {
            field.attributedPlaceholder = NSAttributedString(string: placeholder.isEmpty ? title : placeholder,
                                                         attributes: [.foregroundColor: UIColor.tinySecondary])
            field.font = field === textField ? .rounded(.title3, size: 20, weight: .semibold) : .preferredFont(forTextStyle: .subheadline)
            field.adjustsFontForContentSizeCategory = true
            field.clearButtonMode = .whileEditing
            field.autocapitalizationType = .sentences
        }
        control.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        let line = UIView()
        line.backgroundColor = .separator
        line.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        fields.addArrangedSubview(UIStackView.column([control, line], spacing: 4))
    }
}
