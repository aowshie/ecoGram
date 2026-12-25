import Foundation
import UIKit
import Display
import ComponentFlow
import ViewControllerComponent
import TelegramCore
import TelegramPresentationData
import AccountContext
import StorageUsageScreen
import AppBundle
import EcoStrings

private extension AyuKeptCategory {
    var glyph: String {
        switch self {
        case .messages:
            return "Chat/Context Menu/ClearMessages"
        case .media:
            return "Chat/Context Menu/Image"
        case .disappearing:
            return "Chat/Context Menu/Timer"
        case .edits:
            return "Chat/Context Menu/Time"
        }
    }
}

extension EcoUsageScreenComponent.View {
    /// The rows that open the saved messages themselves, of this chat or of all chats.
    func updateKept(component: EcoUsageScreenComponent, environment: ViewControllerComponentContainer.Environment, strings: EcoStrings, layout: EcoUsageLayout, contentHeight: CGFloat, transition: ComponentTransition) -> CGFloat {
        let categories = AyuKeptCategory.allCases.filter { (self.keptCounts[$0] ?? 0) != 0 }
        for (category, itemView) in self.keptItemViews where !categories.contains(category) {
            itemView.view?.removeFromSuperview()
            self.keptItemViews.removeValue(forKey: category)
        }

        guard !categories.isEmpty else {
            self.keptTitleView.view?.removeFromSuperview()
            self.keptSectionContainerView.isHidden = true
            return contentHeight
        }
        self.keptSectionContainerView.isHidden = false
        // Kept between updates: a row redraws when its icon is another object.
        if self.keptIconsTheme !== environment.theme {
            self.keptIconsTheme = environment.theme
            self.keptIcons = Dictionary(uniqueKeysWithValues: AyuKeptCategory.allCases.compactMap { category in
                return generateTintedImage(image: UIImage(bundleImageName: category.glyph), color: environment.theme.list.itemAccentColor).map { (category, $0) }
            })
        }

        var contentHeight = contentHeight
        contentHeight += self.layoutFootnote(self.keptTitleView, text: strings.get(.usageBrowse).uppercased(), isCentered: false, x: nil, y: contentHeight, layout: layout, theme: environment.theme, transition: transition).height
        contentHeight += 8.0

        var itemsHeight: CGFloat = 0.0
        for (index, category) in categories.enumerated() {
            let itemView: ComponentView<Empty>
            var itemTransition = transition
            if let current = self.keptItemViews[category] {
                itemView = current
            } else {
                itemTransition = .immediate
                itemView = ComponentView()
                self.keptItemViews[category] = itemView
            }
            let itemSize = itemView.update(
                transition: itemTransition,
                component: AnyComponent(StoragePeerTypeItemComponent(
                    theme: environment.theme,
                    icon: self.keptIcons[category] ?? UIImage(),
                    title: category.title(strings: strings),
                    subtitle: strings.messageCount(self.keptCounts[category] ?? 0),
                    value: "",
                    hasNext: index != categories.count - 1,
                    action: { [weak self] _ in
                        self?.openKept(category: category)
                    }
                )),
                environment: {},
                containerSize: CGSize(width: layout.contentWidth, height: 10000.0)
            )
            if let itemComponentView = itemView.view {
                if itemComponentView.superview == nil {
                    self.keptSectionContainerView.addSubview(itemComponentView)
                }
                itemTransition.setFrame(view: itemComponentView, frame: CGRect(origin: CGPoint(x: 0.0, y: itemsHeight), size: itemSize))
            }
            itemsHeight += itemSize.height
        }
        self.keptSectionContainerView.backgroundColor = environment.theme.list.itemBlocksBackgroundColor
        transition.setFrame(view: self.keptSectionContainerView, frame: CGRect(origin: CGPoint(x: layout.sideInset, y: contentHeight), size: CGSize(width: layout.contentWidth, height: itemsHeight)))
        contentHeight += itemsHeight
        contentHeight += 40.0
        return contentHeight
    }

    private func openKept(category: AyuKeptCategory) {
        guard let component = self.component else {
            return
        }
        let context = component.context
        let presentationStrings = context.sharedContext.currentPresentationData.with { $0 }.strings
        let strings = EcoStrings(languageCode: presentationStrings.baseLanguageCode)
        let subtitle: String
        if let peer = component.peer {
            subtitle = peer.id == context.account.peerId ? presentationStrings.DialogList_SavedMessages : peer.displayTitle(strings: presentationStrings, displayOrder: .firstLast)
        } else {
            subtitle = strings.messageCount(self.keptCounts[category] ?? 0)
        }
        let contents = EcoKeptChatContents(context: context, peerId: component.peer?.id, category: category, title: category.title(strings: strings), subtitle: subtitle)
        self.controller?()?.push(context.sharedContext.makeChatController(context: context, chatLocation: .customChatContents, subject: .customChatContents(contents: contents), botStart: nil, mode: .standard(.default), params: nil))
    }
}
