//
//  EntryViewController.swift
//  TinyTasks
//
//  Created by Marcus Christerson on 8/4/21.
//

import UIKit

class EntryViewController: EditorController, UITextFieldDelegate, UITextViewDelegate {
    let descriptionField = UITextView()
    private let dateField = UITextField()
    private var hasDueDate = false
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
            UIBarButtonItem(title: "Clear", style: .plain, target: self, action: #selector(clearDate)),
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
            UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(finishDate))
        ]
        toolbar.sizeToFit()
        dateField.inputAccessoryView = toolbar
        addField("Project name", textField)
        descriptionField.delegate = self
        descriptionField.isScrollEnabled = false
        descriptionField.font = .preferredFont(forTextStyle: .subheadline)
        descriptionField.adjustsFontForContentSizeCategory = true
        descriptionField.textContainer.lineFragmentPadding = 0
        let notes = UILabel.styled(.footnote, color: .tinySecondary)
        notes.text = "Notes"
        descriptionField.accessibilityLabel = "Notes"
        descriptionField.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        addField("Notes", UIStackView.column([notes, descriptionField], spacing: 0))
        addField("Due date", dateField, placeholder: "Add due date")
        dateField.clearButtonMode = .never
        dateField.tintColor = .clear
        dateField.textColor = .tinyAccent
        title = project == nil ? "New Project" : "Edit Project"
        navigationItem.largeTitleDisplayMode = .never
        textField.text = project?.item
        descriptionField.text = project?.itemDescription
        datePicker.date = project?.date ?? Date()
        if project?.hasDueDate == true { updateDate() }
        textField.delegate = self
        textField.becomeFirstResponder()
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(save))
        updateSave()
    }

    func textViewDidChangeSelection(_ textView: UITextView) {
        if textView.isFirstResponder {
            view.layoutIfNeeded()
            revealActiveField()
        }
    }

    @objc private func updateDate() {
        hasDueDate = true
        dateField.text = DateFormatter.localizedString(from: datePicker.date, dateStyle: .medium, timeStyle: .short)
    }

    @objc private func clearDate() {
        hasDueDate = false
        dateField.text = nil
        dateField.resignFirstResponder()
    }

    @objc private func finishDate() {
        updateDate()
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
            target.hasDueDate = hasDueDate
            if hasDueDate { target.date = datePicker.date }
            if project == nil { realm.add(target) }
        }) {
            navigationController?.popViewController(animated: true)
        }
    }
}
