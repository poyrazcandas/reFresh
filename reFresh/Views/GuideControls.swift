import SwiftUI

struct GuideButton: View {
    enum Role { case primary, secondary, quiet }
    var title: String
    var symbol: String?
    var role: Role = .secondary
    var action: () -> Void

    var body: some View {
        Button(action: action) { GuideButtonLabel(title: title, symbol: symbol, role: role) }
            .buttonStyle(.plain)
    }
}

struct GuideButtonLabel: View {
    var title: String
    var symbol: String?
    var role: GuideButton.Role

    var body: some View {
        HStack(spacing: 6) {
            if let symbol { Image(systemName: symbol).font(.system(size: 11, weight: .semibold)) }
            Text(title).font(.system(size: 13, weight: role == .primary ? .semibold : .medium)).lineLimit(1).fixedSize()
        }
        .foregroundStyle(role == .primary ? AppTheme.background : (role == .secondary ? AppTheme.text : AppTheme.mutedText))
        .padding(.horizontal, role == .quiet ? 6 : 12)
        .frame(height: 30)
        .background(role == .primary ? AppTheme.cyan : (role == .secondary ? AppTheme.raised : .clear), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .contentShape(Rectangle())
    }
}

/// The small heading over one kind of rite.
struct CategoryCaption: View {
    var category: RiteCategory

    var body: some View {
        Text(category.title)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(AppTheme.mutedText)
            .padding(.horizontal, 8)
            .padding(.top, 7)
            .padding(.bottom, 2)
            .accessibilityAddTraits(.isHeader)
    }
}
