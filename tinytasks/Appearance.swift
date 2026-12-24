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
    private let name = UILabel.styled(.title3)
    private let notes = UILabel.styled(.body, color: .secondaryLabel)
    private let date = UILabel.styled(.footnote, color: .secondaryLabel)
    private let status = UILabel.styled(.subheadline, color: .tinyAccent)
    private let bar = UIProgressView(progressViewStyle: .default)

    init() {
        super.init(style: .default, reuseIdentifier: "project")
        let icon = UIImageView(image: UIImage(systemName: "folder.fill"))
        icon.contentMode = .scaleAspectFit
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let heading = UIStackView(arrangedSubviews: [icon, name])
        heading.spacing = 10
        heading.alignment = .center
        bar.progressTintColor = .tinyAccent
        bar.trackTintColor = .tinyAccent.withAlphaComponent(0.14)
        bar.heightAnchor.constraint(equalToConstant: 6).isActive = true
        let stack = UIStackView.column([heading, notes, date, bar, status], spacing: 12)
        stack.pin(to: contentView, inset: 18)
        isAccessibilityElement = true
    }

    required init?(coder: NSCoder) { fatalError("Use init()") }

    func configure(_ project: TinyTasksProject, detail: Bool = false) {
        name.text = project.item
        notes.text = project.itemDescription
        notes.isHidden = !detail || project.itemDescription.isEmpty
        date.text = DateFormatter.localizedString(from: project.date, dateStyle: .medium, timeStyle: .short)
        status.text = project.summary
        let count = project.tasks.count
        bar.isHidden = count == 0
        bar.progress = count == 0 ? 0 : Float(project.tasks.filter { $0.isCompleted }.count) / Float(count)
        accessoryType = detail ? .none : .disclosureIndicator
        selectionStyle = detail ? .none : .default
        accessibilityLabel = [name.text, notes.isHidden ? nil : notes.text, date.text, status.text]
            .compactMap { $0 }.joined(separator: ", ")
        accessibilityTraits = detail ? .staticText : .button
    }
}

final class EmptyCard: UITableViewCell {
    init(projects: Bool) {
        super.init(style: .default, reuseIdentifier: nil)
        let icon = UIImageView(image: UIImage(systemName: projects ? "folder.badge.plus" : "plus.circle",
                                             withConfiguration: UIImage.SymbolConfiguration(pointSize: 38)))
        icon.contentMode = .center
        let title = UILabel.styled(.headline)
        let body = UILabel.styled(.body, color: .secondaryLabel)
        title.text = projects ? "Create your first project" : "Add your first task"
        body.text = projects ? "Start with a goal, then break it into small tasks." : "What’s one small step you can take?"
        let action = UILabel.styled(.headline, color: .tinyAccent)
        action.text = projects ? "New project" : "New task"
        [title, body, action].forEach { $0.textAlignment = .center }
        UIStackView.column([icon, title, body, action], spacing: 14).pin(to: contentView, inset: 28)
        isAccessibilityElement = true
        accessibilityLabel = title.text
        accessibilityTraits = .button
    }

    required init?(coder: NSCoder) { fatalError("Use init(projects:)") }
}

class EditorController: UIViewController {
    let textField = UITextField()
    private let scroll = UIScrollView()
    private let fields = UIStackView.column([], spacing: 22)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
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
        let label = UILabel.styled(.subheadline, color: .secondaryLabel)
        label.text = title
        control.accessibilityLabel = title
        if let field = control as? UITextField {
            field.placeholder = placeholder
            field.font = .preferredFont(forTextStyle: .body)
            field.adjustsFontForContentSizeCategory = true
            field.clearButtonMode = .whileEditing
            field.autocapitalizationType = .sentences
        }
        control.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        let card = UIStackView.column([label, control], spacing: 2)
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = .init(top: 14, leading: 16, bottom: 8, trailing: 16)
        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerRadius = 16
        card.layer.cornerCurve = .continuous
        fields.addArrangedSubview(card)
    }
}
