import SwiftUI

public enum BottomNavTab {
    case home
    case profile
}

public struct FloatingBottomNavBar: View {
    public let currentTab: BottomNavTab
    public let onSelectTab: (BottomNavTab) -> Void
    public let onCameraTap: () -> Void

    public init(
        currentTab: BottomNavTab,
        onSelectTab: @escaping (BottomNavTab) -> Void,
        onCameraTap: @escaping () -> Void
    ) {
        self.currentTab = currentTab
        self.onSelectTab = onSelectTab
        self.onCameraTap = onCameraTap
    }

    public var body: some View {
        HStack {
            // Home Tab
            Button(action: { onSelectTab(.home) }) {
                Image(systemName: currentTab == .home ? "house.fill" : "house")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(currentTab == .home ? AppTheme.primaryBlue : Color(hex: 0xB0B7C3))
                    .scaleEffect(currentTab == .home ? 1.12 : 1.0)
                    .frame(width: 48, height: 48)
            }

            Spacer()

            // Center Camera CTA
            Button(action: onCameraTap) {
                ZStack {
                    Circle()
                        .fill(AppTheme.primaryBlue)
                        .frame(width: 52, height: 52)
                    Image(systemName: "camera.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                }
            }

            Spacer()

            // Profile Tab
            Button(action: { onSelectTab(.profile) }) {
                Image(systemName: currentTab == .profile ? "person.fill" : "person")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(currentTab == .profile ? AppTheme.primaryBlue : Color(hex: 0xB0B7C3))
                    .scaleEffect(currentTab == .profile ? 1.12 : 1.0)
                    .frame(width: 48, height: 48)
            }
        }
        .padding(.horizontal, 20)
        .frame(width: 264, height: 64)
        .background(
            Capsule()
                .fill(AppTheme.surfaceWhite)
                .shadow(color: AppTheme.primaryBlue.opacity(0.20), radius: 14, x: 0, y: 6)
        )
        .padding(.bottom, 14)
    }
}
