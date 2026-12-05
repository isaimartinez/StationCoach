import SwiftUI

enum Theme {
    static let background = Color(red: 0.071, green: 0.067, blue: 0.055)
    static let card = Color(red: 0.110, green: 0.102, blue: 0.086)
    static let ink = Color(red: 0.965, green: 0.945, blue: 0.906)
    static let muted = Color(red: 0.639, green: 0.608, blue: 0.557)
    static let amber = Color(red: 0.941, green: 0.635, blue: 0.008)
    static let rest = Color(red: 0.494, green: 0.722, blue: 0.831)
}

extension View {
    func coachScreen() -> some View {
        self
            .background(Theme.background.ignoresSafeArea())
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
