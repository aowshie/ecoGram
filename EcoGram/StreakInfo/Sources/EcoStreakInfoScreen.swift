import Foundation
import UIKit
import Display
import ComponentFlow
import ViewControllerComponent
import SheetComponent
import BalancedTextComponent
import BundleIconComponent
import GlassBarButtonComponent
import ButtonComponent
import AccountContext
import TelegramPresentationData
import EcoStreaks
import EcoStrings

/// What a streak's fire in a profile opens: the fire, how many days in a row the user and this person have written, and
/// a button that closes it, with every colour the fire takes to swipe through (`EcoStreakCarouselComponent`), in the sheet Telegram's own info screens use (`PeerCopyProtectionInfoScreen`).
private final class EcoStreakInfoSheetContent: CombinedComponent {
    typealias EnvironmentType = ViewControllerComponentContainer.Environment

    let streak: EcoStreak
    let peerName: String
    let dismiss: () -> Void

    init(streak: EcoStreak, peerName: String, dismiss: @escaping () -> Void) {
        self.streak = streak
        self.peerName = peerName
        self.dismiss = dismiss
    }

    static func ==(lhs: EcoStreakInfoSheetContent, rhs: EcoStreakInfoSheetContent) -> Bool {
        if lhs.streak != rhs.streak {
            return false
        }
        if lhs.peerName != rhs.peerName {
            return false
        }
        return true
    }

    final class State: ComponentState {
        /// The fire swiped to, or nil for the streak's own.
        var selectedTier: Int?
    }

    func makeState() -> State {
        return State()
    }

    static var body: Body {
        let closeButton = Child(GlassBarButtonComponent.self)
        let carousel = Child(EcoStreakCarouselComponent.self)
        let title = Child(BalancedTextComponent.self)
        let text = Child(BalancedTextComponent.self)
        let button = Child(ButtonComponent.self)

        return { context in
            let environment = context.environment[ViewControllerComponentContainer.Environment.self].value
            let component = context.component
            let state = context.state
            let theme = environment.theme
            let strings = environment.strings
            let ecoStrings = EcoProfileStrings(languageCode: strings.baseLanguageCode)

            let textSideInset: CGFloat = 30.0 + environment.safeInsets.left
            let textColor = theme.actionSheet.primaryTextColor
            let secondaryTextColor = theme.actionSheet.secondaryTextColor

            let streak = component.streak
            let currentTier = EcoStreakStyle.tier(streak.count)
            let selectedTier = state.selectedTier
            let levelText: (Int?) -> String = { tier in
                if tier == nil && streak.isAtRisk {
                    return ecoStrings.get(.streakAtRisk)
                }
                let tier = tier ?? currentTier
                let start = EcoStreakStyle.levels[tier - 1]
                if tier > currentTier {
                    return ecoStrings.streakLevelText(.streakLevelLocked, days: start - streak.count)
                } else if tier < currentTier {
                    return ecoStrings.streakLevelText(.streakLevelOpen, days: start)
                } else if tier < EcoStreakStyle.levels.count {
                    return ecoStrings.streakLevelText(.streakNextLevel, days: EcoStreakStyle.levels[tier] - streak.count)
                } else {
                    return ecoStrings.get(.streakLastLevel)
                }
            }

            var contentSize = CGSize(width: context.availableSize.width, height: 33.0)

            let carousel = carousel.update(
                component: EcoStreakCarouselComponent(
                    streak: streak,
                    selectedTier: selectedTier ?? currentTier,
                    theme: theme,
                    accessibilityLabel: ecoStrings.streakDays(EcoStreakStyle.levels[(selectedTier ?? currentTier) - 1]),
                    accessibilityValue: levelText(selectedTier),
                    select: { [weak state] tier in
                        guard let state else {
                            return
                        }
                        state.selectedTier = tier == currentTier ? nil : tier
                        state.updated(transition: .immediate)
                    }
                ),
                availableSize: CGSize(width: context.availableSize.width, height: 174.0),
                transition: .immediate
            )
            context.add(carousel
                .position(CGPoint(x: context.availableSize.width / 2.0, y: contentSize.height + carousel.size.height / 2.0))
            )
            contentSize.height += carousel.size.height
            contentSize.height += 18.0

            let title = title.update(
                component: BalancedTextComponent(
                    text: .plain(NSAttributedString(string: ecoStrings.streakText(name: component.peerName, days: component.streak.count), font: Font.bold(24.0), textColor: textColor)),
                    horizontalAlignment: .center,
                    maximumNumberOfLines: 0,
                    lineSpacing: 0.1
                ),
                availableSize: CGSize(width: context.availableSize.width - textSideInset * 2.0, height: context.availableSize.height),
                transition: .immediate
            )
            context.add(title
                .position(CGPoint(x: context.availableSize.width / 2.0, y: contentSize.height + title.size.height / 2.0))
            )
            contentSize.height += title.size.height

            // The text is about the fire on show: a streak that ends tonight says what keeps it, as its grey fire does.
            contentSize.height += 12.0
            let text = text.update(
                component: BalancedTextComponent(
                    text: .plain(NSAttributedString(string: levelText(selectedTier), font: Font.regular(15.0), textColor: secondaryTextColor)),
                    horizontalAlignment: .center,
                    maximumNumberOfLines: 0,
                    lineSpacing: 0.2
                ),
                availableSize: CGSize(width: context.availableSize.width - textSideInset * 2.0, height: context.availableSize.height),
                transition: .immediate
            )
            context.add(text
                .position(CGPoint(x: context.availableSize.width / 2.0, y: contentSize.height + text.size.height / 2.0))
            )
            contentSize.height += text.size.height
            contentSize.height += 30.0

            let closeButton = closeButton.update(
                component: GlassBarButtonComponent(
                    size: CGSize(width: 44.0, height: 44.0),
                    backgroundColor: nil,
                    isDark: theme.overallDarkAppearance,
                    state: .glass,
                    component: AnyComponentWithIdentity(id: "close", component: AnyComponent(
                        BundleIconComponent(
                            name: "Navigation/Close",
                            tintColor: theme.chat.inputPanel.panelControlColor
                        )
                    )),
                    action: { _ in
                        component.dismiss()
                    }
                ),
                availableSize: CGSize(width: 44.0, height: 44.0),
                transition: .immediate
            )
            context.add(closeButton
                .position(CGPoint(x: 16.0 + closeButton.size.width / 2.0, y: 16.0 + closeButton.size.height / 2.0))
            )

            let button = button.update(
                component: ButtonComponent(
                    background: ButtonComponent.Background(
                        style: .glass,
                        color: theme.list.itemCheckColors.fillColor,
                        foreground: theme.list.itemCheckColors.foregroundColor,
                        pressedColor: theme.list.itemCheckColors.fillColor.withMultipliedAlpha(0.9)
                    ),
                    content: AnyComponentWithIdentity(id: "ok", component: AnyComponent(
                        ButtonTextContentComponent(
                            text: strings.Common_OK,
                            badge: 0,
                            textColor: theme.list.itemCheckColors.foregroundColor,
                            badgeBackground: theme.list.itemCheckColors.foregroundColor,
                            badgeForeground: theme.list.itemCheckColors.fillColor
                        )
                    )),
                    isEnabled: true,
                    displaysProgress: false,
                    action: {
                        component.dismiss()
                    }
                ),
                availableSize: CGSize(width: context.availableSize.width - 30.0 * 2.0, height: 52.0),
                transition: .immediate
            )
            context.add(button
                .position(CGPoint(x: context.availableSize.width / 2.0, y: contentSize.height + button.size.height / 2.0))
            )
            contentSize.height += button.size.height
            contentSize.height += 30.0

            return contentSize
        }
    }
}

private final class EcoStreakInfoSheetComponent: CombinedComponent {
    typealias EnvironmentType = ViewControllerComponentContainer.Environment

    let streak: EcoStreak
    let peerName: String

    init(streak: EcoStreak, peerName: String) {
        self.streak = streak
        self.peerName = peerName
    }

    static func ==(lhs: EcoStreakInfoSheetComponent, rhs: EcoStreakInfoSheetComponent) -> Bool {
        if lhs.streak != rhs.streak {
            return false
        }
        if lhs.peerName != rhs.peerName {
            return false
        }
        return true
    }

    static var body: Body {
        let sheet = Child(SheetComponent<EnvironmentType>.self)
        let animateOut = StoredActionSlot(Action<Void>.self)

        let sheetExternalState = SheetComponent<EnvironmentType>.ExternalState()

        return { context in
            let environment = context.environment[EnvironmentType.self]
            let controller = environment.controller

            let dismiss: (Bool) -> Void = { animated in
                if animated {
                    if let controller = controller() as? EcoStreakInfoScreen {
                        animateOut.invoke(Action { _ in
                            controller.dismiss(completion: nil)
                        })
                    }
                } else {
                    if let controller = controller() as? EcoStreakInfoScreen {
                        controller.dismiss(completion: nil)
                    }
                }
            }

            let sheet = sheet.update(
                component: SheetComponent<EnvironmentType>(
                    content: AnyComponent<EnvironmentType>(EcoStreakInfoSheetContent(
                        streak: context.component.streak,
                        peerName: context.component.peerName,
                        dismiss: {
                            dismiss(true)
                        }
                    )),
                    style: .glass,
                    backgroundColor: .color(environment.theme.actionSheet.opaqueItemBackgroundColor),
                    followContentSizeChanges: true,
                    clipsContent: true,
                    autoAnimateOut: false,
                    externalState: sheetExternalState,
                    animateOut: animateOut,
                    onPan: {},
                    willDismiss: {}
                ),
                environment: {
                    environment
                    SheetComponentEnvironment(
                        metrics: environment.metrics,
                        deviceMetrics: environment.deviceMetrics,
                        isDisplaying: environment.value.isVisible,
                        isCentered: environment.presentsFloatingPanels,
                        hasInputHeight: !environment.inputHeight.isZero,
                        regularMetricsSize: CGSize(width: 430.0, height: 900.0),
                        dismiss: { animated in
                            dismiss(animated)
                        }
                    )
                },
                availableSize: context.availableSize,
                transition: context.transition
            )

            context.add(sheet
                .position(CGPoint(x: context.availableSize.width / 2.0, y: context.availableSize.height / 2.0))
            )

            return context.availableSize
        }
    }
}

public final class EcoStreakInfoScreen: ViewControllerComponentContainer {
    public init(context: AccountContext, streak: EcoStreak, peerName: String) {
        super.init(
            context: context,
            component: EcoStreakInfoSheetComponent(
                streak: streak,
                peerName: peerName
            ),
            navigationBarAppearance: .none,
            statusBarStyle: .ignore,
            theme: .default
        )

        self.navigationPresentation = .flatModal
    }

    required public init(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
