//
//  ViewViewController.swift
//  TinyTasks
//
//  Created by Marcus Christerson on 8/4/21.
//

import UIKit

class ViewViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    var item: TinyTasksProject?
    let tableView = UITableView(frame: .zero, style: .insetGrouped)
    override func loadView() { view = tableView }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.dataSource = self
        tableView.delegate = self
        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(didTapAddButton)),
            UIBarButtonItem(barButtonSystemItem: .edit, target: self, action: #selector(editProject)),
            UIBarButtonItem(barButtonSystemItem: .trash, target: self, action: #selector(deleteProject))
        ]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        title = "Tasks"
        refresh()
    }

    private func refresh() {
        tableView.reloadData()
    }

    @objc private func editProject() {
        let editor = EntryViewController()
        editor.project = item
        navigationController?.pushViewController(editor, animated: true)
    }

    @objc private func deleteProject() {
        guard let project = item else { return }
        confirmDeletion(of: project) {
            self.item = nil
            self.navigationController?.popViewController(animated: true)
        }
    }

    @objc func didTapAddButton() {
        openEditor(for: nil)
    }

    private func openEditor(for task: TinyTask?) {
        let editor = TaskEntryViewController()
        editor.project = item
        editor.task = task
        navigationController?.pushViewController(editor, animated: true)
    }

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 1 ? "Tasks" : nil
    }

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        indexPath.section == 1 && item?.tasks.isEmpty == false
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? 1 : max(1, item?.tasks.count ?? 0)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 0 {
            let card = tableView.dequeueReusableCell(withIdentifier: "project") as? ProjectCard ?? ProjectCard()
            if let project = item { card.configure(project, detail: true) }
            return card
        }
        guard item?.tasks.isEmpty == false else { return EmptyCard(projects: false) }
        let cell = tableView.dequeueReusableCell(withIdentifier: "task") ??
            UITableViewCell(style: .subtitle, reuseIdentifier: "task")
        guard let task = item?.tasks[indexPath.row] else { return cell }
        cell.accessoryType = .detailButton
        cell.textLabel?.numberOfLines = 0
        cell.textLabel?.font = .preferredFont(forTextStyle: .body)
        cell.detailTextLabel?.font = .preferredFont(forTextStyle: .footnote)
        cell.detailTextLabel?.textColor = .secondaryLabel
        cell.textLabel?.adjustsFontForContentSizeCategory = true
        cell.detailTextLabel?.adjustsFontForContentSizeCategory = true
        cell.imageView?.tintColor = task.isCompleted ? .tinyAccent : .tertiaryLabel
        cell.imageView?.image = UIImage(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
        cell.textLabel?.attributedText = NSAttributedString(string: task.task, attributes: [
            .strikethroughStyle: task.isCompleted ? NSUnderlineStyle.single.rawValue : 0
        ])
        cell.textLabel?.textColor = task.isCompleted ? .secondaryLabel : .label
        cell.detailTextLabel?.text = task.minutes.map { "\($0) min" } ?? "No estimate"
        cell.accessibilityValue = task.isCompleted ? "Completed" : "Incomplete"
        cell.accessibilityHint = "Double tap to toggle completion."
        return cell
    }

    func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
        openEditor(for: item?.tasks[indexPath.row])
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.section == 1 else { return }
        guard item?.tasks.isEmpty == false else { return didTapAddButton() }
        guard let task = item?.tasks[indexPath.row] else { return }
        if saveChanges({ _ in task.isCompleted.toggle() }) {
            UISelectionFeedbackGenerator().selectionChanged()
            tableView.reloadRows(at: [IndexPath(row: 0, section: 0), indexPath],
                                 with: UIAccessibility.isReduceMotionEnabled ? .none : .fade)
        }
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, let task = item?.tasks[indexPath.row] else { return }
        if saveChanges({ $0.delete(task) }) { refresh() }
    }
}
