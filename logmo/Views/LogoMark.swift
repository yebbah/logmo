import SwiftUI

/// The logmo mark (a ring around a wave with three readings) on a white rounded tile, the same artwork as the app icon.
/// The images are made from the designer's source by tools/make-logo-assets.swift.
struct LogoMark: View {
    var size: CGFloat = 56

    var body: some View {
        Image("LogoMark")
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous).stroke(Color.black.opacity(0.06), lineWidth: 0.5))
            .accessibilityHidden(true)
    }
}
