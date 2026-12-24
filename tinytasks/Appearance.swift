import UIKit

extension UIColor {
    static let tinyAccent = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.35, green: 0.88, blue: 0.76, alpha: 1)
            : UIColor(red: 0, green: 0.43, blue: 0.37, alpha: 1)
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

    func pin(to container: UIView, inset: CGFloat) {
        container.addSubview(self)
        translatesAutoresizingMaskIntoConstraints = false
        let bottom = bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -inset)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: inset),
            trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -inset),
            topAnchor.constraint(equalTo: container.topAnchor, constant: inset), bottom
        ])
    }
}

final class ProjectCard: UITableViewCell {
    private let name = UILabel.styled(.headline)
    private let notes = UILabel.styled(.body, color: .secondaryLabel)
    private let status = UILabel.styled(.subheadline, color: .secondaryLabel)
    private let bar = UIProgressView(progressViewStyle: .default)

    init() {
        super.init(style: .default, reuseIdentifier: "project")
        bar.progressTintColor = .tinyAccent
        bar.trackTintColor = .quaternarySystemFill
        let stack = UIStackView.column([name, notes, status, bar], spacing: 6)
        stack.setCustomSpacing(14, after: status)
        stack.pin(to: contentView, inset: 18)
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) { fatalError("Use init()") }

    func configure(_ project: TinyTasksProject, detail: Bool = false) {
        name.font = .preferredFont(forTextStyle: detail ? .title1 : .headline)
        name.text = project.item
        notes.text = project.itemDescription
        notes.isHidden = !detail || project.itemDescription.isEmpty
        let date = DateFormatter.localizedString(from: project.date, dateStyle: .medium, timeStyle: .none)
        status.text = project.tasks.isEmpty ? date : project.summary
        let count = project.tasks.count
        bar.isHidden = !detail || count == 0
        if detail && count > 0 {
            status.text = date + "  ·  " + project.summary
            bar.progress = Float(project.tasks.filter { $0.isCompleted }.count) / Float(count)
        }
        accessoryType = detail ? .none : .disclosureIndicator
        selectionStyle = detail ? .none : .default
        accessibilityLabel = [name.text, notes.isHidden ? nil : notes.text, status.text]
            .compactMap { $0 }.joined(separator: ", ")
        accessibilityTraits = detail ? .staticText : .button
    }
}

final class EmptyCard: UITableViewCell {
    init(projects: Bool) {
        super.init(style: .default, reuseIdentifier: nil)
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
        fields.pin(to: scroll, inset: 20)
        fields.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40).isActive = true
        textField.returnKeyType = .next
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardChanged),
            name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }

    @objc private func keyboardChanged(_ notification: Notification) {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let overlap = scroll.bounds.intersection(scroll.convert(frame, from: nil)).height
        scroll.contentInset.bottom = overlap
        scroll.verticalScrollIndicatorInsets.bottom = overlap
        if let field = fields.arrangedSubviews.first(where: { $0.subviews.contains(where: { $0.isFirstResponder }) }) {
            scroll.scrollRectToVisible(field.frame.insetBy(dx: 0, dy: -10), animated: true)
        }
    }

    func addField(_ title: String, _ control: UIView, placeholder: String = "") {
        control.accessibilityLabel = title
        if let field = control as? UITextField {
            field.placeholder = placeholder.isEmpty ? title : placeholder
            field.font = .preferredFont(forTextStyle: field === textField ? .title2 : .body)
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
