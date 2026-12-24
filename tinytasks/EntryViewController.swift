//
//  EntryViewController.swift
//  TinyTasks
//
//  Created by Marcus Christerson on 8/4/21.
//

import UIKit

class EntryViewController: EditorController, UITextFieldDelegate {
    let descriptionField = UITextField()
    private let selectedDate = UILabel.styled(.headline)
    let datePicker = UIDatePicker()
    let timePicker = UIDatePicker()
    var project: TinyTasksProject?

    override func viewDidLoad() {
        super.viewDidLoad()
        datePicker.datePickerMode = .date
        timePicker.datePickerMode = .time
        timePicker.preferredDatePickerStyle = .compact
        datePicker.preferredDatePickerStyle = .inline
        addField("Project name", textField, placeholder: "What’s your goal?")
        addField("Description", descriptionField, placeholder: "Optional")
        addField("Date", UIStackView.column([selectedDate, datePicker]))
        datePicker.addTarget(self, action: #selector(updateDate), for: .valueChanged)
        addField("Time", timePicker)
        title = project == nil ? "New Project" : "Edit Project"
        navigationItem.largeTitleDisplayMode = .never
        textField.text = project?.item
        descriptionField.text = project?.itemDescription
        datePicker.date = project?.date ?? Date()
        timePicker.date = datePicker.date
        updateDate()
        textField.delegate = self
        descriptionField.delegate = self
        textField.becomeFirstResponder()
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(save))
    }

    @objc private func updateDate() {
        selectedDate.text = DateFormatter.localizedString(from: datePicker.date, dateStyle: .long, timeStyle: .none)
    }

    func textFieldShouldReturn(_ field: UITextField) -> Bool {
        if field === textField { descriptionField.becomeFirstResponder() }
        else { field.resignFirstResponder() }
        return true
    }

    @objc private func save() {
        let name = (textField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return showError("Enter a project name.") }
        let calendar = Calendar.current
        let time = calendar.dateComponents([.hour, .minute], from: timePicker.date)
        guard let date = calendar.date(bySettingHour: time.hour ?? 0, minute: time.minute ?? 0,
                                       second: 0, of: datePicker.date) else {
            return showError("Choose a valid date and time.")
        }
        let target = project ?? TinyTasksProject()
        if saveChanges({ realm in
            target.item = name
            target.itemDescription = descriptionField.text ?? ""
            target.date = date
            if project == nil { realm.add(target) }
        }) {
            navigationController?.popViewController(animated: true)
        }
    }
}
