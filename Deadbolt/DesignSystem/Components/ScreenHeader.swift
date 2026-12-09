import SwiftUI
import UIKit

/// Deadbolt's own top bar: verdigris chevron, engraved Bodoni title, hairline rule.
///
/// Replaces the system navigation bar, whose iOS 26+ back button is a frosted
/// glass bubble (the spec bans glass as decoration). The system edge-swipe
/// back gesture keeps working: see the UINavigationController extension below.
struct ScreenHeader<Trailing: View>: View {
    let title: String
    var showsBack: Bool = true
    @ViewBuilder var trailing: Trailing

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text(title)
                    .font(.dbHeading)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 56)
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    if showsBack {
                        Button {
                            dismiss()
                        } label: {
                            IconView(icon: .back, size: 22)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Back")
                    }
                    Spacer()
                    trailing
                }
            }
            .padding(.horizontal, Theme.Space.xs)
            .frame(minHeight: 52)
            Rectangle().fill(Theme.border).frame(height: Theme.Stroke.hairline)
        }
        .background(Theme.background)
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(title: String, showsBack: Bool = true) {
        self.init(title: title, showsBack: showsBack) { EmptyView() }
    }
}

extension View {
    /// Hides the system bar and pins a `ScreenHeader` to the top safe area.
    func deadboltScreen(title: String, showsBack: Bool = true) -> some View {
        self
            .safeAreaInset(edge: .top, spacing: 0) {
                ScreenHeader(title: title, showsBack: showsBack)
            }
            .toolbar(.hidden, for: .navigationBar)
    }
}

/// With the navigation bar hidden, UIKit disables the edge-swipe back gesture.
/// Re-enable it for every stack deeper than its root.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
