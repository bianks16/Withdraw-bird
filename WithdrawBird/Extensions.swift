//
//  Extensions.swift
//  WithdrawBird
//
//  Small shared formatting / utility helpers.
//

import SwiftUI

extension Date {
    var shortDate: String {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f.string(from: self)
    }
    var mediumDate: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        return f.string(from: self)
    }
    var dayMonth: String {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        return f.string(from: self)
    }
    var timeAgo: String {
        let secs = Date().timeIntervalSince(self)
        if secs < 60 { return "just now" }
        if secs < 3600 { return "\(Int(secs / 60))m ago" }
        if secs < 86_400 { return "\(Int(secs / 3600))h ago" }
        let days = Int(secs / 86_400)
        if days < 30 { return "\(days)d ago" }
        return shortDate
    }
}

extension Int {
    var daysLabel: String { self == 1 ? "1 day" : "\(self) days" }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var isBlank: Bool { trimmed.isEmpty }
}

// Haptic helper
enum Haptics {
    static func tap() {
        let g = UIImpactFeedbackGenerator(style: .light)
        g.impactOccurred()
    }
    static func success() {
        let g = UINotificationFeedbackGenerator()
        g.notificationOccurred(.success)
    }
    static func warning() {
        let g = UINotificationFeedbackGenerator()
        g.notificationOccurred(.warning)
    }
}

// Hide keyboard helper
extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
