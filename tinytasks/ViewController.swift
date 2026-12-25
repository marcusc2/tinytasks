//
//  ViewController.swift
//  TinyTasks
//
//  Created by Marcus Christerson on 8/4/21.
//

import RealmSwift
import UIKit

func durationText(_ minutes: Int) -> String {
    let hours = minutes / 60
    let remaining = minutes % 60
    if hours == 0 { return "\(remaining)m" }
    return remaining == 0 ? "\(hours)h" : "\(hours)h \(remaining)m"
}

class TinyTasksProject: Object {
    @objc dynamic var item = ""
    @objc dynamic var itemDescription = ""
    @objc dynamic var date = Date()
    @objc dynamic var hasDueDate = false
    let tasks = List<TinyTask>()

    var summary: String {
        guard !tasks.isEmpty else { return "" }
        var done = 0
        var minutes = 0
        var missing = false
        for task in tasks {
            if task.isCompleted {
                done += 1
            } else if let estimate = task.minutes {
                minutes += estimate
            } else {
                missing = true
            }
        }
        let progress = "\(done) of \(tasks.count)"
        if done == tasks.count { return "Completed" }
        if missing && minutes == 0 { return progress }
        return progress + " · " + durationText(minutes) + (missing ? "+ left" : " left")
    }
}

class TinyTask: Object {
    @objc dynamic var task = ""
    @objc dynamic var time = ""
    @objc dynamic var isCompleted = false

    // Keep legacy estimates readable without rewriting the original field.
    var minutes: Int? {
        guard let value = Int(time), (1...Int(Int32.max)).contains(value) else { return nil }
        return value
    }
}

extension UIViewController {
    func showError(_ message: String) {
        let alert = UIAlertController(title: "TinyTasks", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    func saveChanges(_ changes: (Realm) -> Void) -> Bool {
        do {
            let realm = try Realm()
            try realm.write { changes(realm) }
            return true
        } catch {
            showError(error.localizedDescription)
            return false
        }
    }

    func confirmDeletion(of project: TinyTasksProject, completion: @escaping () -> Void) {
        let alert = UIAlertController(title: "Delete project?", message: "“\(project.item)” and all its tasks will be deleted.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in
            if self.saveChanges({ realm in
                realm.delete(Array(project.tasks))
                realm.delete(project)
            }) { completion() }
        })
        present(alert, animated: true)
    }
}

class ViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {
    let tableView = UITableView(frame: .zero, style: .plain)
    override func loadView() { view = tableView }
    private var data = [TinyTasksProject]()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Projects"
        tableView.separatorInset = .init(top: 0, left: 26, bottom: 0, right: 26)
        tableView.tableFooterView = UIView()
        navigationItem.backButtonDisplayMode = .minimal
        navigationController?.view.tintColor = .tinyAccent
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(didTapAddButton))
        tableView.delegate = self
        tableView.dataSource = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refresh()
    }

    private func refresh() {
        do {
            data = Array(try Realm().objects(TinyTasksProject.self))
            tableView.reloadData()
        } catch {
            DispatchQueue.main.async { self.showError(error.localizedDescription) }
        }
    }

    @objc func didTapAddButton() {
        let editor = EntryViewController()
        navigationController?.pushViewController(editor, animated: true)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        max(1, data.count)
    }

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool { !data.isEmpty }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard !data.isEmpty else { return EmptyCard(projects: true) }
        let card = tableView.dequeueReusableCell(withIdentifier: "project") as? ProjectCard ?? ProjectCard()
        card.configure(data[indexPath.row])
        return card
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard !data.isEmpty else { return didTapAddButton() }
        let detail = ViewViewController()
        detail.item = data[indexPath.row]
        detail.navigationItem.largeTitleDisplayMode = .never
        navigationController?.pushViewController(detail, animated: true)
    }

    func tableView(_ tableView: UITableView, leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard !data.isEmpty else { return nil }
        let project = data[indexPath.row]
        let action = UIContextualAction(style: .normal, title: "Edit") { [weak self] _, _, finish in
            finish(true)
            let editor = EntryViewController()
            editor.project = project
            self?.navigationController?.pushViewController(editor, animated: true)
        }
        action.backgroundColor = .tinyAccent
        return UISwipeActionsConfiguration(actions: [action])
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        confirmDeletion(of: data[indexPath.row]) { self.refresh() }
    }
}
