//
//  TaskEntryViewController.swift
//  tinytasks
//
//  Created by Marcus Christerson on 8/31/21.
//

import UIKit

class TaskEntryViewController: EditorController, UITextFieldDelegate {
    let timeField = UITextField()
    var onSave: (() -> Void)?
    private lazy var presets = UISegmentedControl(items: durations.map(durationText))
    private let durations = [5, 15, 30, 60]
    var project: TinyTasksProject?
    var task: TinyTask?

    override func viewDidLoad() {
        super.viewDidLoad()
        timeField.keyboardType = .numberPad
        let unit = UILabel.styled(.footnote, color: .tinySecondary)
        unit.text = " min"
        unit.sizeToFit()
        timeField.rightView = unit
        timeField.addTarget(self, action: #selector(updateUnit), for: .editingChanged)
        addField("Task", textField)
        addField("Minutes (optional)", timeField)
        presets.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        presets.addTarget(self, action: #selector(applyPreset), for: .valueChanged)
        presets.accessibilityLabel = "Duration presets"
        addOptions(presets)
        title = task == nil ? "New Task" : "Edit Task"
        navigationItem.largeTitleDisplayMode = .never
        textField.text = task?.task
        timeField.text = task?.time
        updateUnit()
        textField.delegate = self
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancel))
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(save))
        updateSave()
    }

    @objc private func cancel() {
        dismiss(animated: true)
    }

    @objc private func applyPreset() {
        guard durations.indices.contains(presets.selectedSegmentIndex) else { return }
        timeField.text = String(durations[presets.selectedSegmentIndex])
        updateUnit()
        view.endEditing(true)
    }

    @objc private func updateUnit() {
        presets.selectedSegmentIndex = durations.firstIndex(of: Int(timeField.text ?? "") ?? 0) ?? UISegmentedControl.noSegment
        timeField.rightViewMode = (timeField.text ?? "").isEmpty ? .never : .always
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
            onSave?()
            dismiss(animated: true)
        }
    }
}
