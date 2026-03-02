//
//  PromptScreen.swift
//  StepByStep Dating
//
//  Model representing a single prompt screen in the 4-screen flow
//

import Foundation

struct PromptScreen: Identifiable {
    let id: UUID
    let promptText: String
    let promptNumber: Int
    var isCompleted: Bool
    var associatedHeartbeat: TelemetryHeartbeat?
    
    init(promptConfig: PromptConfiguration) {
        self.id = promptConfig.id
        self.promptText = promptConfig.text
        self.promptNumber = promptConfig.number
        self.isCompleted = false
        self.associatedHeartbeat = nil
    }
}
