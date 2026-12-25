import Foundation
import UIKit
import Display
import ComponentFlow
import LottieComponent
import TelegramPresentationData
import EcoStreaks

/// Every colour the fire takes, one at a time: a swipe, or a tap on a neighbour, goes to the previous or the next. The
/// neighbours show faded at the sides, the day a fire starts on is under it, with a lock while it is ahead.
final class EcoStreakCarouselComponent: Component {
    let streak: EcoStreak
    let selectedTier: Int
    let theme: PresentationTheme
    let accessibilityLabel: String
    let accessibilityValue: String
    let select: (Int) -> Void

    init(streak: EcoStreak, selectedTier: Int, theme: PresentationTheme, accessibilityLabel: String, accessibilityValue: String, select: @escaping (Int) -> Void) {
        self.streak = streak
        self.selectedTier = selectedTier
        self.theme = theme
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityValue = accessibilityValue
        self.select = select
    }

    static func ==(lhs: EcoStreakCarouselComponent, rhs: EcoStreakCarouselComponent) -> Bool {
        return lhs.streak == rhs.streak && lhs.selectedTier == rhs.selectedTier && lhs.theme === rhs.theme && lhs.accessibilityLabel == rhs.accessibilityLabel && lhs.accessibilityValue == rhs.accessibilityValue
    }

    final class View: UIView, UIScrollViewDelegate {
        private static let pageSize = CGSize(width: 130.0, height: 150.0)

        private let scrollView = UIScrollView()
        private let feedback = UISelectionFeedbackGenerator()
        private var pages: [PageView] = []
        private var dots: [UIView] = []
        /// The page the last swipe or tap went to, from which the next swipe counts.
        private var settledPage = 0
        private var component: EcoStreakCarouselComponent?

        override init(frame: CGRect) {
            super.init(frame: frame)
            self.disablesInteractiveTransitionGestureRecognizer = true
            self.scrollView.decelerationRate = .fast
            self.scrollView.clipsToBounds = false
            self.scrollView.showsHorizontalScrollIndicator = false
            self.scrollView.showsVerticalScrollIndicator = false
            self.scrollView.contentInsetAdjustmentBehavior = .never
            self.scrollView.scrollsToTop = false
            self.scrollView.delegate = self
            self.scrollView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.tapped(_:))))
            self.addSubview(self.scrollView)
            self.isAccessibilityElement = true
            self.accessibilityTraits = .adjustable
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        /// The pages at the sides lie outside the scroll view, which is one page wide: they scroll it all the same.
        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            return self.bounds.contains(point) ? self.scrollView : nil
        }

        func update(component: EcoStreakCarouselComponent, availableSize: CGSize) -> CGSize {
            let isFirstUpdate = self.component == nil
            self.component = component
            let pageSize = View.pageSize
            let count = EcoStreakStyle.levels.count
            while self.pages.count < count {
                let page = PageView()
                self.pages.append(page)
                self.scrollView.addSubview(page)
            }

            let scrollFrame = CGRect(origin: CGPoint(x: floor((availableSize.width - pageSize.width) / 2.0), y: 0.0), size: pageSize)
            if self.scrollView.frame != scrollFrame {
                self.scrollView.frame = scrollFrame
                self.scrollView.contentSize = CGSize(width: pageSize.width * CGFloat(count), height: pageSize.height)
            }
            for (index, page) in self.pages.enumerated() {
                page.bounds = CGRect(origin: .zero, size: pageSize)
                page.center = CGPoint(x: (CGFloat(index) + 0.5) * pageSize.width, y: pageSize.height / 2.0)
                page.update(tier: index + 1, component: component)
            }
            if isFirstUpdate {
                self.settledPage = component.selectedTier - 1
                self.scrollView.contentOffset = CGPoint(x: CGFloat(self.settledPage) * pageSize.width, y: 0.0)
            }
            self.updatePages()

            self.updateDots(component: component, width: availableSize.width)

            self.accessibilityLabel = component.accessibilityLabel
            self.accessibilityValue = component.accessibilityValue
            return CGSize(width: availableSize.width, height: pageSize.height + 24.0)
        }

        /// One dot per fire, centred. Not a `UIPageControl`, which is off centre until its page first changes.
        private func updateDots(component: EcoStreakCarouselComponent, width: CGFloat) {
            let side: CGFloat = 7.0
            let step: CGFloat = 16.0
            while self.dots.count < self.pages.count {
                let dot = UIView()
                dot.layer.cornerRadius = side / 2.0
                self.dots.append(dot)
                self.addSubview(dot)
            }
            let originX = (width - step * CGFloat(self.dots.count - 1) - side) / 2.0
            for (index, dot) in self.dots.enumerated() {
                dot.frame = CGRect(x: originX + step * CGFloat(index), y: View.pageSize.height + 11.0, width: side, height: side)
                if index + 1 == component.selectedTier {
                    dot.backgroundColor = EcoStreakStyle.color(tier: component.selectedTier, isDark: component.theme.overallDarkAppearance)
                } else {
                    dot.backgroundColor = component.theme.actionSheet.secondaryTextColor.withAlphaComponent(0.3)
                }
            }
        }

        /// Fades and shrinks each page by how far it is from the middle.
        private func updatePages() {
            let position = self.scrollView.contentOffset.x / View.pageSize.width
            for (index, page) in self.pages.enumerated() {
                let distance = abs(CGFloat(index) - position)
                let scale = 1.0 - 0.45 * min(1.0, distance)
                page.transform = CGAffineTransform(scaleX: scale, y: scale)
                page.alpha = distance <= 1.0 ? 1.0 - 0.6 * distance : max(0.0, 0.4 * (2.0 - distance))
            }
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            guard let component = self.component else {
                return
            }
            if scrollView.isTracking {
                // A wide swipe covers two pages, but should turn one.
                let x = max(CGFloat(self.settledPage - 1) * View.pageSize.width, min(CGFloat(self.settledPage + 1) * View.pageSize.width, scrollView.contentOffset.x))
                if x != scrollView.contentOffset.x {
                    scrollView.contentOffset.x = x
                }
            }
            self.updatePages()
            let page = Int(round(scrollView.contentOffset.x / View.pageSize.width))
            let tier = max(1, min(EcoStreakStyle.levels.count, page + 1))
            if tier != component.selectedTier {
                self.feedback.selectionChanged()
                component.select(tier)
            }
        }

        /// The nearest page, or the next one after a flick, and never past a neighbour. Not `isPagingEnabled`: the pages
        /// are narrower than a swipe, so it would skip one.
        func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {
            let position = scrollView.contentOffset.x / View.pageSize.width
            var page: Int
            if velocity.x > 0.2 {
                page = Int(floor(position)) + 1
            } else if velocity.x < -0.2 {
                page = Int(ceil(position)) - 1
            } else {
                page = Int(round(position))
            }
            page = max(self.settledPage - 1, min(self.settledPage + 1, page))
            page = max(0, min(self.pages.count - 1, page))
            self.settledPage = page
            targetContentOffset.pointee = CGPoint(x: CGFloat(page) * View.pageSize.width, y: 0.0)
        }

        @objc private func tapped(_ recognizer: UITapGestureRecognizer) {
            let page = Int(floor(recognizer.location(in: self.scrollView).x / View.pageSize.width))
            self.scroll(to: page)
        }

        private func scroll(to page: Int) {
            guard page >= 0, page < self.pages.count else {
                return
            }
            self.settledPage = page
            self.scrollView.setContentOffset(CGPoint(x: CGFloat(page) * View.pageSize.width, y: 0.0), animated: true)
        }

        override func accessibilityIncrement() {
            if let component = self.component {
                self.scroll(to: component.selectedTier)
            }
        }

        override func accessibilityDecrement() {
            if let component = self.component {
                self.scroll(to: component.selectedTier - 2)
            }
        }
    }

    private final class PageView: UIView {
        private let fire = ComponentView<Empty>()
        private let lockView = UIImageView(image: UIImage(systemName: "lock.fill")?.withRenderingMode(.alwaysTemplate))
        private let label = UILabel()

        override init(frame: CGRect) {
            super.init(frame: frame)
            self.lockView.contentMode = .scaleAspectFit
            self.addSubview(self.lockView)
            self.addSubview(self.label)
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        func update(tier: Int, component: EcoStreakCarouselComponent) {
            let currentTier = EcoStreakStyle.tier(component.streak.count)
            let isLocked = tier > currentTier
            let name = tier == currentTier ? EcoStreakStyle.animationName(component.streak) : EcoStreakStyle.animationName(tier: tier)

            // Only the fire in the middle burns.
            let fireSize = self.fire.update(
                transition: .immediate,
                component: AnyComponent(LottieComponent(
                    content: LottieComponent.AppBundleContent(name: name),
                    startingPosition: .begin,
                    loop: tier == component.selectedTier
                )),
                environment: {},
                containerSize: CGSize(width: 120.0, height: 120.0)
            )
            if let fireView = self.fire.view {
                if fireView.superview == nil {
                    self.addSubview(fireView)
                }
                fireView.frame = CGRect(origin: CGPoint(x: floor((self.bounds.width - fireSize.width) / 2.0), y: 0.0), size: fireSize)
            }

            let color = isLocked ? component.theme.actionSheet.secondaryTextColor : EcoStreakStyle.color(tier: tier, isDark: component.theme.overallDarkAppearance)
            self.label.attributedText = NSAttributedString(string: "\(EcoStreakStyle.levels[tier - 1])", attributes: [.font: EcoStreakStyle.font(size: 19.0), .foregroundColor: color])
            let labelSize = self.label.sizeThatFits(self.bounds.size)
            let lockWidth: CGFloat = isLocked ? 18.0 : 0.0
            let originX = floor((self.bounds.width - labelSize.width - lockWidth) / 2.0)
            self.lockView.isHidden = !isLocked
            self.lockView.tintColor = color
            self.lockView.frame = CGRect(x: originX, y: 129.0, width: 14.0, height: 14.0)
            self.label.frame = CGRect(x: originX + lockWidth, y: 136.0 - labelSize.height / 2.0, width: labelSize.width, height: labelSize.height)
        }
    }

    func makeView() -> View {
        return View(frame: CGRect())
    }

    func update(view: View, availableSize: CGSize, state: EmptyComponentState, environment: Environment<Empty>, transition: ComponentTransition) -> CGSize {
        return view.update(component: self, availableSize: availableSize)
    }
}
