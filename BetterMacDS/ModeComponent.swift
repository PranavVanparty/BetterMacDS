//
//  SwiftUIView.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/17/25.
//

import SwiftUI

struct ModeComponent: View {
    @Binding public var controlMode: ControlMode
    var body: some View {
        VStack(spacing: 8) {
            ForEach(ControlMode.allCases) { mode in
                Button(action: { controlMode = mode }) {
                    Text(mode.rawValue)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 12)
                        .frame(width: 180, height: 30, alignment: .center)
                        .contentShape(Rectangle())
                }
                
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(.white, lineWidth: 1)
                )
                .background(Color.black.opacity(0.9))
                
            }
        }
    }
}

#Preview {
    @State @Previewable var temp: ControlMode = .autonomous
    ModeComponent(controlMode: $temp).padding(100).background(Color(.lightGray))
}
