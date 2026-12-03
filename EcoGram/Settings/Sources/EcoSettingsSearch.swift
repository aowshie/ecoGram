import Foundation
import UIKit
import AsyncDisplayKit
import Display
import TelegramPresentationData
import ItemListUI
import SearchBarNode
import GlassBackgroundComponent
import ComponentFlow
import ComponentDisplayAdapters
import AppBundle

final class EcoSettingsSearchItem: ItemListControllerSearch {
    private let theme: PresentationTheme
    private let strings: PresentationStrings
    private let cancel: () -> Void
    private let queryUpdated: (String) -> Void

    init(theme: PresentationTheme, strings: PresentationStrings, cancel: @escaping () -> Void, queryUpdated: @escaping (String) -> Void) {
        self.theme = theme
        self.strings = strings
        self.cancel = cancel
        self.queryUpdated = queryUpdated
    }

    func isEqual(to: ItemListControllerSearch) -> Bool {
        guard let to = to as? EcoSettingsSearchItem else {
            return false
        }
        return self.theme === to.theme && self.strings === to.strings
    }

    func titleContentNode(current: (NavigationBarContentNode & ItemListControllerSearchNavigationContentNode)?) -> (NavigationBarContentNode & ItemListControllerSearchNavigationContentNode)? {
        if let current = current as? EcoSettingsSearchNavigationContentNode {
            current.updateTheme(self.theme)
            return current
        }
        return EcoSettingsSearchNavigationContentNode(theme: self.theme, strings: self.strings, cancel: self.cancel)
    }

    func node(current: ItemListControllerSearchNode?, titleContentNode: (NavigationBarContentNode & ItemListControllerSearchNavigationContentNode)?) -> ItemListControllerSearchNode {
        if let current = current as? EcoSettingsSearchItemNode {
            return current
        }
        return EcoSettingsSearchItemNode(queryUpdated: self.queryUpdated)
    }
}

private final class EcoSettingsSearchItemNode: ItemListControllerSearchNode {
    private let queryUpdatedImpl: (String) -> Void

    init(queryUpdated: @escaping (String) -> Void) {
        self.queryUpdatedImpl = queryUpdated
        super.init()
    }

    override func queryUpdated(_ query: String) {
        self.queryUpdatedImpl(query)
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        return nil
    }
}

private final class EcoSettingsSearchNavigationContentNode: NavigationBarContentNode, ItemListControllerSearchNavigationContentNode {
    private var theme: PresentationTheme
    private let strings: PresentationStrings
    private let cancel: () -> Void

    private let backgroundContainer: GlassBackgroundContainerView
    private let backgroundView: GlassBackgroundView
    private let iconView: UIImageView
    private let searchBar: SearchBarNode
    private let closeBackgroundView: GlassBackgroundView
    private let closeIconView: UIImageView

    private var queryUpdated: ((String) -> Void)?

    init(theme: PresentationTheme, strings: PresentationStrings, cancel: @escaping () -> Void) {
        self.theme = theme
        self.strings = strings
        self.cancel = cancel

        self.backgroundContainer = GlassBackgroundContainerView()
        self.backgroundView = GlassBackgroundView()
        self.backgroundContainer.contentView.addSubview(self.backgroundView)
        self.iconView = UIImageView()
        self.backgroundView.contentView.addSubview(self.iconView)

        self.closeBackgroundView = GlassBackgroundView()
        self.closeIconView = UIImageView()
        self.closeBackgroundView.contentView.addSubview(self.closeIconView)

        self.searchBar = SearchBarNode(
            theme: SearchBarNodeTheme(
                background: .clear,
                separator: .clear,
                inputFill: .clear,
                primaryText: theme.chat.inputPanel.panelControlColor,
                placeholder: theme.chat.inputPanel.inputPlaceholderColor,
                inputIcon: theme.chat.inputPanel.inputControlColor,
                inputClear: theme.chat.inputPanel.panelControlColor,
                accent: theme.chat.inputPanel.panelControlAccentColor,
                keyboard: theme.rootController.keyboardColor
            ),
            presentationTheme: theme,
            strings: strings,
            fieldStyle: .inlineNavigation,
            forceSeparator: false,
            displayBackground: false,
            cancelText: nil
        )

        super.init()

        self.view.addSubview(self.backgroundContainer)
        self.backgroundView.contentView.addSubview(self.searchBar.view)
        self.backgroundContainer.contentView.addSubview(self.closeBackgroundView)
        self.closeBackgroundView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.closeTapGesture(_:))))

        self.searchBar.cancel = { [weak self] in
            guard let self else {
                return
            }
            self.searchBar.deactivate(clear: false)
            self.cancel()
        }
        self.searchBar.textUpdated = { [weak self] query, _ in
            self?.queryUpdated?(query)
        }

        self.updatePlaceholder()
    }

    @objc private func closeTapGesture(_ recognizer: UITapGestureRecognizer) {
        if case .ended = recognizer.state {
            self.searchBar.cancel?()
        }
    }

    func setQueryUpdated(_ f: @escaping (String) -> Void) {
        self.queryUpdated = f
    }

    func updateTheme(_ theme: PresentationTheme) {
        guard self.theme !== theme else {
            return
        }
        self.theme = theme
        self.searchBar.updateThemeAndStrings(theme: SearchBarNodeTheme(theme: theme), presentationTheme: theme, strings: self.strings)
        self.updatePlaceholder()
    }

    private func updatePlaceholder() {
        self.searchBar.placeholderString = NSAttributedString(string: self.strings.Common_Search, font: Font.regular(17.0), textColor: self.theme.rootController.navigationSearchBar.inputPlaceholderTextColor)
    }

    override var nominalHeight: CGFloat {
        return 60.0
    }

    override func updateLayout(size: CGSize, leftInset: CGFloat, rightInset: CGFloat, transition: ContainedViewLayoutTransition) -> CGSize {
        let transition = ComponentTransition(transition)
        let isDark = self.theme.overallDarkAppearance

        let backgroundFrame = CGRect(origin: CGPoint(x: leftInset + 16.0, y: 6.0), size: CGSize(width: size.width - 16.0 * 2.0 - leftInset - rightInset - 44.0 - 8.0, height: 44.0))
        let closeFrame = CGRect(origin: CGPoint(x: size.width - 16.0 - rightInset - 44.0, y: backgroundFrame.minY), size: CGSize(width: 44.0, height: 44.0))

        transition.setFrame(view: self.backgroundContainer, frame: CGRect(origin: CGPoint(), size: size))
        self.backgroundContainer.update(size: size, isDark: isDark, transition: transition)

        transition.setFrame(view: self.backgroundView, frame: backgroundFrame)
        self.backgroundView.update(size: backgroundFrame.size, cornerRadius: backgroundFrame.height * 0.5, isDark: isDark, tintColor: .init(kind: .panel), isInteractive: true, transition: transition)

        if self.iconView.image == nil {
            self.iconView.image = UIImage(bundleImageName: "Navigation/Search")?.withRenderingMode(.alwaysTemplate)
        }
        transition.setTintColor(view: self.iconView, color: self.theme.rootController.navigationSearchBar.inputIconColor)
        if let image = self.iconView.image {
            let imageSize = CGSize(width: image.size.width * 0.8, height: image.size.height * 0.8)
            let iconFrame = CGRect(origin: CGPoint(x: 12.0, y: floor((backgroundFrame.height - imageSize.height) * 0.5)), size: imageSize)
            transition.setPosition(view: self.iconView, position: iconFrame.center)
            transition.setBounds(view: self.iconView, bounds: CGRect(origin: CGPoint(), size: iconFrame.size))
        }

        let searchBarFrame = CGRect(origin: CGPoint(x: 36.0, y: 0.0), size: CGSize(width: backgroundFrame.width - 36.0 - 4.0, height: 44.0))
        transition.setFrame(view: self.searchBar.view, frame: searchBarFrame)
        self.searchBar.updateLayout(boundingSize: searchBarFrame.size, leftInset: 0.0, rightInset: 0.0, transition: transition.containedViewLayoutTransition)

        if self.closeIconView.image == nil {
            self.closeIconView.image = UIImage(bundleImageName: "Navigation/Close")?.withRenderingMode(.alwaysTemplate)
        }
        if let image = self.closeIconView.image {
            self.closeIconView.frame = image.size.centered(in: CGRect(origin: CGPoint(), size: closeFrame.size))
        }
        self.closeIconView.tintColor = self.theme.chat.inputPanel.panelControlColor

        transition.setFrame(view: self.closeBackgroundView, frame: closeFrame)
        self.closeBackgroundView.update(size: closeFrame.size, cornerRadius: closeFrame.height * 0.5, isDark: isDark, tintColor: .init(kind: .panel), isInteractive: true, transition: transition)

        return size
    }

    func activate() {
        self.searchBar.activate()
    }

    func deactivate() {
        self.searchBar.deactivate(clear: false)
    }
}
