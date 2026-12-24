import SwiftUI

enum Palette {
    static let night = Color(red: 0.08, green: 0.14, blue: 0.25)
    static let dusk = Color(red: 0.36, green: 0.27, blue: 0.42)
    static let coral = Color(red: 0.95, green: 0.49, blue: 0.36)
    static let sun = Color(red: 1.00, green: 0.76, blue: 0.36)
    static let cream = Color(red: 0.99, green: 0.95, blue: 0.88)
    static let day = Color(red: 0.70, green: 0.86, blue: 0.91)
    static let haze = Color(red: 0.93, green: 0.96, blue: 0.95)
    static let ink = Color(red: 0.09, green: 0.20, blue: 0.30)
    static let clear = Color(red: 0.30, green: 0.68, blue: 0.56)
}

/// A briefcase with the sun going down inside it.
struct Logo: View {
    var size: CGFloat

    var body: some View {
        let s = size
        ZStack {
            RoundedRectangle(cornerRadius: s * 0.225, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.13, green: 0.22, blue: 0.37), Palette.night],
                                     startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: s * 0.06, style: .continuous)
                .stroke(Palette.cream, lineWidth: s * 0.055)
                .frame(width: s * 0.26, height: s * 0.2)
                .offset(y: -s * 0.2)
            ZStack {
                LinearGradient(colors: [Palette.cream, Color(red: 1, green: 0.86, blue: 0.68)],
                               startPoint: .top, endPoint: .bottom)
                Circle().fill(Palette.coral)
                    .frame(width: s * 0.3).offset(y: s * 0.045)
                VStack(spacing: s * 0.022) {
                    Spacer(minLength: 0)
                    Rectangle().fill(Palette.night).frame(height: s * 0.05)
                    Rectangle().fill(Palette.night).frame(height: s * 0.09)
                }
            }
            .frame(width: s * 0.64, height: s * 0.42)
            .clipShape(RoundedRectangle(cornerRadius: s * 0.085, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: s * 0.085, style: .continuous)
                .stroke(Palette.cream, lineWidth: s * 0.028))
            .offset(y: s * 0.09)
        }
        .frame(width: s, height: s)
    }
}
