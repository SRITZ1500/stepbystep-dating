//
//  AppConfiguration.swift
//  StepByStep Dating
//
//  Application configuration with prompts and design constants
//

import SwiftUI

struct AppConfiguration {
    // Four prompts for the recording flow
    static let prompts: [PromptConfiguration] = [
        PromptConfiguration(number: 1, text: "TELL ME HOW YOU GO"),
        PromptConfiguration(number: 2, text: "TELL ME HOW YOU GOT THERE"),
        PromptConfiguration(number: 3, text: "TELL ME HOW YOU GOT THERE"),
        PromptConfiguration(number: 4, text: "TELL ME HOW YOU FEEL")
    ]
    
    // Design constants
    static let primaryColor = Color(hex: "#FF9900") // Flyers/Amazon Orange
    static let maxRecordingDuration: TimeInterval = 300 // 5 minutes
    static let minRecordingDuration: TimeInterval = 3 // 3 seconds
}

struct PromptConfiguration: Identifiable {
    let id = UUID()
    let number: Int
    let text: String
}

// Color extension to support hex initialization
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
