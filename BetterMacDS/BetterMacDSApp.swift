//
//  BetterMacDSApp.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/17/25.
//
import SwiftUI
import AppKit

@main
struct BetterMacDSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
//                .onAppear {
//                    // Ensure we get the created window after it's available
//                    DispatchQueue.main.async {
//                        if let window = NSApplication.shared.windows.first {
//                            let width: CGFloat = 1000
//                            let height: CGFloat = 400 // 1000 / 2.5 = 400
//                            window.setContentSize(NSSize(width: width, height: height))
//                            window.minSize = NSSize(width: 600, height: 240)
//                            // Enforce a 2.5:1 aspect ratio (5:2)
//                            window.contentAspectRatio = NSSize(width: 5, height: 2)
//                            window.title = "BetterMacDS"
//                        }
//                    }
//                }
        }
    }
}

#Preview {
    ContentView()
}
