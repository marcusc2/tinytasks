//
//  EntryViewController.swift
//  TinyTasks
//
//  Created by Marcus Christerson on 8/4/21.
//

import UIKit

class EntryViewController: EditorController, UITextFieldDelegate {
    let descriptionField = UITextField()
    private let dateField = UITextField()
    private let datePicker = UIDatePicker()
    var project: TinyTasksProject?

    override func viewDidLoad() {
        super.viewDidLoad()
        datePicker.datePickerMode = .dateAndTime
        datePicker.preferredDatePickerStyle = .wheels
        datePicker.addTarget(self, action: #selector(updateDate), for: .valueChanged)
        dateField.inputView = datePicker
        dateField.delegate = self
        let toolbar = UIToolbar()
        toolbar.items = [
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
            UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(finishDate))
        ]
        toolbar.sizeToFit()
        dateField.inputAccessoryView = toolbar
        addField("Project name", textField)
        addField("Notes", descriptionField)
        addField("Date and time", dateField)
        dateField.clearButtonMode = .never
        dateField.tintColor = .clear
        dateField.textColor = .tinyAccent
        title = project == nil ? "New Project" : "Edit Project"
        navigationItem.largeTitleDisplayMode = .never
        textField.text = project?.item
        descriptionField.text = project?.itemDescription
        datePicker.date = project?.date ?? Date()
        updateDate()
        textField.delegate = self
        descriptionField.delegate = self
        textField.becomeFirstResponder()
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(save))
    }

    @objc private func updateDate() {
        dateField.text = DateFormatter.localizedString(from: datePicker.date, dateStyle: .medium, timeStyle: .short)
    }

    @objc private func finishDate() {
        dateField.resignFirstResponder()
    }

    func textField(_ field: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        field !== dateField
    }

    func textFieldShouldReturn(_ field: UITextField) -> Bool {
        if field === textField { descriptionField.becomeFirstResponder() }
        else { field.resignFirstResponder() }
        return true
    }

    @objc private func save() {
        let name = (textField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return showError("Enter a project name.") }
        let target = project ?? TinyTasksProject()
        if saveChanges({ realm in
            target.item = name
            target.itemDescription = descriptionField.text ?? ""
            target.date = datePicker.date
            if project == nil { realm.add(target) }
        }) {
            navigationController?.popViewController(animated: true)
        }
    }
}
