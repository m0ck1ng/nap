import AppKit
import SwiftUI

struct NativeTimePicker: NSViewRepresentable {
    let label: String
    @Binding var selection: Date
    let focusRequest: Int

    func makeCoordinator() -> Coordinator { Coordinator(selection: $selection) }
    func makeNSView(context: Context) -> NSDatePicker {
        let picker = NSDatePicker()
        picker.datePickerStyle = .textFieldAndStepper
        picker.datePickerElements = .hourMinute
        picker.locale = Locale(identifier: "zh_CN")
        picker.calendar = Calendar.current
        picker.timeZone = .current
        picker.font = .monospacedDigitSystemFont(ofSize: 14, weight: .medium)
        picker.backgroundColor = NSColor(NapTheme.paper)
        picker.isContinuous = true
        picker.dateValue = selection
        picker.setAccessibilityLabel(label)
        picker.target = context.coordinator
        picker.action = #selector(Coordinator.changed(_:))
        return picker
    }
    func updateNSView(_ picker: NSDatePicker, context: Context) {
        let coordinator = context.coordinator
        coordinator.selection = $selection
        // Reassigning a date during native editing discards its pending digit input.
        if Calendar.current.compare(picker.dateValue, to: selection, toGranularity: .minute) != .orderedSame {
            picker.dateValue = selection
        }
        if coordinator.focusRequest != focusRequest {
            coordinator.focusRequest = focusRequest
            if focusRequest > 0 {
                let request = focusRequest
                DispatchQueue.main.async { [weak picker, weak coordinator] in
                    guard coordinator?.focusRequest == request, let picker, let window = picker.window else { return }
                    window.makeFirstResponder(picker)
                }
            }
        }
    }
    final class Coordinator: NSObject {
        var selection: Binding<Date>
        var focusRequest = 0
        init(selection: Binding<Date>) { self.selection = selection }
        @objc func changed(_ sender: NSDatePicker) { selection.wrappedValue = sender.dateValue }
    }
}
