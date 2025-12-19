//
//  ComsComponent.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/18/25.
//

import SwiftUI

struct ComsComponent: View {
    // Default values for previewing
    var isConnected: Bool = false
    var codeRunning: Bool = false
    var joysticksConnected: Bool = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Row 1
            StatusRow(label: "Communications", isActive: isConnected)
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            // Row 2
            StatusRow(label: "Robot Code", isActive: codeRunning)
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            // Row 3
            StatusRow(label: "Joysticks", isActive: joysticksConnected)
        }
        // This frame width ensures the box isn't too wide,
        // solving the "too much space" issue.
        .frame(width: 200)
        .padding(4)
        .overlay(
            RoundedRectangle(cornerRadius: 5)
                .stroke(.white.opacity(0.6), lineWidth: 1)
        )
        .cornerRadius(5)
        .background(Color.black)
    }
}

// A reusable row to ensure perfect alignment across all items
struct StatusRow: View {
    var label: String
    var isActive: Bool
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.white)
                .font(.system(size: 14, weight: .medium)) // explicit font for consistency
            
            Spacer() // This pushes the Text left and Indicator right
            
            StatusIndicator(isActive: isActive)
        }
        .padding(.horizontal, 12) // Space on edges
        .padding(.vertical, 10)   // Space top/bottom
    }
}

struct StatusIndicator: View {
    var isActive: Bool
    
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(isActive ? Color.green : Color(red: 0.8, green: 0.35, blue: 0.3))
            .frame(width: 18, height: 18)
            // Added a subtle glow effect for the active state
            .shadow(color: isActive ? .green.opacity(0.6) : .clear, radius: 4, x: 0, y: 0)
            .shadow(color: .black.opacity(0.5), radius: 1, x: 0, y: 1)
    }
}

#Preview {
    ZStack {
        Color.blue // Background to see the component clearly
        ComsComponent(
            isConnected: true,
            codeRunning: false,
            joysticksConnected: true
        )
    }
}
