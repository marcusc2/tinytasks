//
//  ViewViewController.swift
//  TinyTasks
//
//  Created by Marcus Christerson on 8/4/21.
//

import UIKit

class ViewViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    var item: TinyTasksProject?
    let tableView = UITableView(frame: .zero, style: .plain)
    override func loadView() { view = tableView }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.tableFooterView = UIView()
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 52
        let menu = UIMenu(children: [
            UIAction(title: "Edit Project", image: UIImage(systemName: "pencil")) { [weak self] _ in
                self?.editProject()
            },
            UIAction(title: "Delete Project", image: UIImage(systemName: "trash"), attributes: .destructive) { [weak self] _ in
                self?.deleteProject()
            }
        ])
        let more = UIBarButtonItem(image: UIImage(systemName: "ellipsis.circle"), menu: menu)
        more.accessibilityLabel = "Project options"
        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(didTapAddButton)), more
        ]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refresh()
    }

    private var pending = [TinyTask]()
    private var completed = [TinyTask]()
    private var collapsed = false
    private var deleted: (task: TinyTask, index: Int)?

    private func refresh(animated: Bool = false) {
        let tasks = item.map { Array($0.tasks) } ?? []
        pending = tasks.filter { !$0.isCompleted }
        completed = tasks.filter { $0.isCompleted }
        if completed.isEmpty { collapsed = false }
        if animated && !UIAccessibility.isReduceMotionEnabled {
            UIView.transition(with: tableView, duration: 0.2, options: .transitionCrossDissolve) {
                self.tableView.reloadData()
            }
        } else {
            tableView.reloadData()
        }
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
        editor.onSave = { [weak self] in self?.refresh() }
        let nav = UINavigationController(rootViewController: editor)
        nav.view.tintColor = .tinyAccent
        nav.modalPresentationStyle = .pageSheet
        if #available(iOS 15, *) {
            nav.sheetPresentationController?.detents = [.medium(), .large()]
            nav.sheetPresentationController?.prefersGrabberVisible = true
        }
        present(nav, animated: true)
    }

    func numberOfSections(in tableView: UITableView) -> Int { 3 }

    private func task(at path: IndexPath) -> TinyTask? {
        if path.section == 1 && path.row < pending.count { return pending[path.row] }
        if path.section == 2 && path.row > 0 { return completed[path.row - 1] }
        return nil
    }

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        task(at: indexPath) != nil
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return 1
        case 1: return pending.count + 1
        default: return completed.isEmpty ? 0 : 1 + (collapsed ? 0 : completed.count)
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 0 {
            let card = tableView.dequeueReusableCell(withIdentifier: "project") as? ProjectCard ?? ProjectCard()
            if let project = item { card.configure(project, detail: true) }
            card.separatorInset = UIEdgeInsets(top: 0, left: tableView.bounds.width, bottom: 0, right: 0)
            return card
        }
        if indexPath.section == 2 && indexPath.row == 0 {
            let header = UITableViewCell()
            header.textLabel?.text = "Completed (\(completed.count))"
            header.textLabel?.font = .preferredFont(forTextStyle: .subheadline)
            header.textLabel?.textColor = .tinySecondary
            header.imageView?.image = UIImage(systemName: collapsed ? "chevron.forward" : "chevron.down")
            header.accessibilityTraits = .button
            header.accessibilityValue = collapsed ? "Collapsed" : "Expanded"
            return header
        }
        guard let task = task(at: indexPath) else { return EmptyCard(projects: false) }
        let cell = tableView.dequeueReusableCell(withIdentifier: "task") as? TaskRow ?? TaskRow()
        cell.configure(task)
        cell.onToggle = { [weak self] in self?.toggle(task) }
        return cell
    }

    func toggle(_ task: TinyTask) {
        guard !task.isInvalidated else { return }
        if saveChanges({ _ in task.isCompleted.toggle() }) {
            UISelectionFeedbackGenerator().selectionChanged()
            refresh(animated: true)
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 0 { return }
        if indexPath.section == 2 && indexPath.row == 0 {
            collapsed.toggle()
            refresh(animated: true)
        } else {
            openEditor(for: task(at: indexPath))
        }
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, let task = task(at: indexPath),
              let index = item?.tasks.index(of: task) else { return }
        let copy = TinyTask(value: task)
        guard saveChanges({ $0.delete(task) }) else { return }
        deleted = (copy, index)
        refresh()
        toolbarItems = [
            UIBarButtonItem(title: "Task deleted", style: .plain, target: nil, action: nil),
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
            UIBarButtonItem(title: "Undo", style: .done, target: self, action: #selector(undoDeletion))
        ]
        toolbarItems?.first?.isEnabled = false
        navigationController?.setToolbarHidden(false, animated: true)
        UIAccessibility.post(notification: .announcement, argument: "Task deleted. Undo available.")
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(clearUndo), object: nil)
        if !UIAccessibility.isVoiceOverRunning {
            perform(#selector(clearUndo), with: nil, afterDelay: 8)
        }
    }

    @objc func undoDeletion() {
        guard let deleted = deleted, let project = item, !project.isInvalidated else { return }
        if saveChanges({ _ in
            project.tasks.insert(deleted.task, at: min(deleted.index, project.tasks.count))
        }) {
            clearUndo()
            refresh(animated: true)
        }
    }

    @objc private func clearUndo() {
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(clearUndo), object: nil)
        deleted = nil
        navigationController?.setToolbarHidden(true, animated: true)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        clearUndo()
    }
}
