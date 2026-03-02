//
//  StorageInfoView.swift
//  StepByStep Dating
//
//  Displays storage usage information and warnings
//

import SwiftUI

struct StorageInfoView: View {
    @StateObject private var viewModel: StorageInfoViewModel
    
    init(storageManager: StorageManager) {
        _viewModel = StateObject(wrappedValue: StorageInfoViewModel(storageManager: storageManager))
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // Storage usage bar
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Storage")
                        .font(.caption)
                        .foregroundColor(.gray)
                    
                    Spacer()
                    
                    Text(viewModel.usageText)
                        .font(.caption)
                        .foregroundColor(viewModel.isApproachingLimit ? .orange : .gray)
                }
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 8)
                        
                        // Usage indicator
                        RoundedRectangle(cornerRadius: 4)
                            .fill(viewModel.usageColor)
                            .frame(width: geometry.size.width * viewModel.usagePercentage, height: 8)
                    }
                }
                .frame(height: 8)
            }
            
            // Warning message if approaching limit
            if viewModel.isApproachingLimit {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundColor(.orange)
                    
                    Text("Storage approaching limit")
                        .font(.caption2)
                        .foregroundColor(.orange)
                }
            }
        }
        .padding()
        .task {
            await viewModel.loadStorageInfo()
        }
    }
}

@MainActor
class StorageInfoViewModel: ObservableObject {
    @Published var totalUsage: Int64 = 0
    @Published var quota: Int64 = 0
    @Published var isApproachingLimit: Bool = false
    
    private let storageManager: StorageManager
    
    init(storageManager: StorageManager) {
        self.storageManager = storageManager
    }
    
    var usagePercentage: CGFloat {
        guard quota > 0 else { return 0 }
        return CGFloat(totalUsage) / CGFloat(quota)
    }
    
    var usageText: String {
        let usedMB = Double(totalUsage) / (1024 * 1024)
        let quotaMB = Double(quota) / (1024 * 1024)
        return String(format: "%.1f / %.0f MB", usedMB, quotaMB)
    }
    
    var usageColor: Color {
        if usagePercentage >= 0.9 {
            return .red
        } else if usagePercentage >= 0.8 {
            return .orange
        } else {
            return Color(hex: "#FF9900") // Flyers/Amazon Orange
        }
    }
    
    func loadStorageInfo() async {
        do {
            totalUsage = try await storageManager.getTotalStorageUsage()
            quota = storageManager.getStorageQuota()
            isApproachingLimit = try await storageManager.isApproachingStorageLimit()
        } catch {
            print("Failed to load storage info: \(error)")
        }
    }
}

// Helper extension for hex colors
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
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
