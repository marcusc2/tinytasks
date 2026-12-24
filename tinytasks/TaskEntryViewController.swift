//
//  TaskEntryViewController.swift
//  tinytasks
//
//  Created by Marcus Christerson on 8/31/21.
//

import UIKit

class TaskEntryViewController: EditorController, UITextFieldDelegate {
    let timeField = UITextField()
    var project: TinyTasksProject?
    var task: TinyTask?

    override func viewDidLoad() {
        super.viewDidLoad()
        timeField.keyboardType = .numberPad
        addField("Task name", textField, placeholder: "What needs doing?")
        addField("Estimated minutes", timeField, placeholder: "Optional")
        title = task == nil ? "Add Task" : "Edit Task"
        navigationItem.largeTitleDisplayMode = .never
        textField.text = task?.task
        timeField.text = task?.time
        textField.delegate = self
        textField.becomeFirstResponder()
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(save))
    }

    func textFieldShouldReturn(_ field: UITextField) -> Bool {
        timeField.becomeFirstResponder()
        return true
    }

    @objc private func save() {
        guard let project = project else { return showError("Project unavailable.") }
        let name = (textField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let estimate = (timeField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return showError("Enter a task name.") }
        guard estimate.isEmpty || (Int32(estimate) ?? 0) > 0 else {
            return showError("Enter a positive whole number of minutes or leave the estimate blank.")
        }
        let target = task ?? TinyTask()
        if saveChanges({ _ in
            target.task = name
            target.time = estimate
            if task == nil { project.tasks.append(target) }
        }) {
            navigationController?.popViewController(animated: true)
        }
    }
}
