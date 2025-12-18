//
//  SwiftUIView.swift
//  BetterMacDS
//
//  Created by Pranav Vanparty on 12/17/25.
//

import SwiftUI

struct Control: View {
    @Binding public var controlMode: ControlMode
    var body: some View {
        VStack {
            VStack(spacing: 8) {
                ForEach(ControlMode.allCases) { mode in
                    Button(action: { controlMode = mode }) {
                        Text(mode.rawValue)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 12)
                            .frame(width: 180, height: 30, alignment: .center)
                            .contentShape(Rectangle())
                    }
                    .background(Color(.black).opacity(0.90))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
        }
        
    }
}

#Preview {
    @State @Previewable var temp: ControlMode = .autonomous
    Control(controlMode: $temp).padding(100).background(Color(.lightGray))
}
