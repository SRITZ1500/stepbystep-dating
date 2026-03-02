//
//  NavigationController.swift
//  StepByStep Dating
//
//  Manages the 4-screen flow and coordinates transitions between prompt screens
//

import Foundation
import SwiftUI

// Import models - in actual Xcode project, this would be handled by the module system

protocol NavigationControllerProtocol {
    var currentScreenIndex: Int { get set }
    var screens: [PromptScreen] { get }
    
    func navigateToNext()
    func navigateToPrevious()
    func navigateToScreen(index: Int)
    func resetToStart()
}

class NavigationController: ObservableObject, NavigationControllerProtocol {
    @Published var currentScreenIndex: Int = 0
    @Published private(set) var screens: [PromptScreen]
    
    init() {
        // Initialize screens from AppConfiguration
        self.screens = AppConfiguration.prompts.map { PromptScreen(promptConfig: $0) }
    }
    
    init(screens: [PromptScreen]) {
        self.screens = screens
    }
    
    func navigateToNext() {
        guard currentScreenIndex < screens.count - 1 else {
            return
        }
        currentScreenIndex += 1
    }
    
    func navigateToPrevious() {
        guard currentScreenIndex > 0 else {
            return
        }
        currentScreenIndex -= 1
    }
    
    func navigateToScreen(index: Int) {
        guard index >= 0 && index < screens.count else {
            return
        }
        currentScreenIndex = index
    }
    
    func resetToStart() {
        currentScreenIndex = 0
    }
    
    // Update screen completion status
    func markScreenCompleted(at index: Int, with heartbeat: TelemetryHeartbeat) {
        guard index >= 0 && index < screens.count else {
            return
        }
        screens[index].isCompleted = true
        screens[index].associatedHeartbeat = heartbeat
    }
    
    // Requirement 19.3: Calculate profile completion percentage
    func getProfileCompletionPercentage() -> Double {
        let completedCount = screens.filter { $0.isCompleted }.count
        return Double(completedCount) / Double(screens.count) * 100.0
    }
    
    // Check if all prompts are completed
    func isProfileComplete() -> Bool {
        return screens.allSatisfy { $0.isCompleted }
    }
    
    // Get current screen
    var currentScreen: PromptScreen? {
        guard currentScreenIndex >= 0 && currentScreenIndex < screens.count else {
            return nil
        }
        return screens[currentScreenIndex]
    }
}
