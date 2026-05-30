//
//  WheelTimePicker.swift
//  BudzikApp
//
//  Pure SwiftUI cannot set a 5-minute step on a `.wheel` DatePicker,
//  so we wrap UIKit's UIDatePicker and set `minuteInterval = 5`.
//

import SwiftUI
import UIKit

/// A wheel-style time picker locked to 5-minute increments, styled for the
/// dark theme. Reports the chosen time back through a `Date` binding.
struct WheelTimePicker: UIViewRepresentable {
    @Binding var selection: Date

    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .time
        picker.preferredDatePickerStyle = .wheels
        picker.minuteInterval = 5                       // ← the critical requirement
        // Force 24-hour "HH:mm" wheels (no AM/PM column), matching the reference.
        picker.locale = Locale(identifier: "en_GB")
        picker.date = selection

        // Blend into the dark theme: clear background, light text.
        picker.backgroundColor = .clear
        picker.overrideUserInterfaceStyle = .dark
        picker.setValue(UIColor.white, forKeyPath: "textColor")

        picker.addTarget(context.coordinator,
                         action: #selector(Coordinator.changed(_:)),
                         for: .valueChanged)

        // Don't let the wheel stretch the layout.
        picker.setContentHuggingPriority(.required, for: .vertical)
        picker.setContentCompressionResistancePriority(.required, for: .vertical)
        return picker
    }

    func updateUIView(_ picker: UIDatePicker, context: Context) {
        if picker.date != selection {
            picker.setDate(selection, animated: true)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject {
        private let parent: WheelTimePicker
        init(_ parent: WheelTimePicker) { self.parent = parent }

        @objc func changed(_ sender: UIDatePicker) {
            parent.selection = sender.date
        }
    }
}
