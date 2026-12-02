import Foundation
import UIKit
import Display
import AsyncDisplayKit
import SwiftSignalKit
import TelegramPresentationData
import LegacyComponents
import ItemListUI

final class EcoSliderItem: ListViewItem, ItemListItem {
    let theme: PresentationTheme
    let value: Int32
    let range: ClosedRange<Int32>
    let sectionId: ItemListSectionId
    let updated: (Int32) -> Void

    init(theme: PresentationTheme, value: Int32, range: ClosedRange<Int32>, sectionId: ItemListSectionId, updated: @escaping (Int32) -> Void) {
        self.theme = theme
        self.value = value
        self.range = range
        self.sectionId = sectionId
        self.updated = updated
    }

    func nodeConfiguredForParams(async: @escaping (@escaping () -> Void) -> Void, params: ListViewItemLayoutParams, synchronousLoads: Bool, neighbors: ListViewItemNeighbors, completion: @escaping (ListViewItemNode, @escaping () -> (Signal<Void, NoError>?, (ListViewItemApply) -> Void)) -> Void) {
        async {
            let node = EcoSliderItemNode()
            let (layout, apply) = node.asyncLayout()(self, params, itemListNeighbors(item: self, topFacet: neighbors.previous?.base(ItemListNeighborFacet.self), bottomFacet: neighbors.next?.base(ItemListNeighborFacet.self)))
            node.contentSize = layout.contentSize
            node.insets = layout.insets
            Queue.mainQueue().async {
                completion(node, {
                    return (nil, { _ in apply() })
                })
            }
        }
    }

    func updateNode(async: @escaping (@escaping () -> Void) -> Void, node: @escaping () -> ListViewItemNode, params: ListViewItemLayoutParams, neighbors: ListViewItemNeighbors, animation: ListViewItemUpdateAnimation, completion: @escaping (ListViewItemNodeLayout, @escaping (ListViewItemApply) -> Void) -> Void) {
        Queue.mainQueue().async {
            guard let nodeValue = node() as? EcoSliderItemNode else {
                return
            }
            let makeLayout = nodeValue.asyncLayout()
            async {
                let (layout, apply) = makeLayout(self, params, itemListNeighbors(item: self, topFacet: neighbors.previous?.base(ItemListNeighborFacet.self), bottomFacet: neighbors.next?.base(ItemListNeighborFacet.self)))
                Queue.mainQueue().async {
                    completion(layout, { _ in
                        apply()
                    })
                }
            }
        }
    }
}

private final class EcoSliderItemNode: ListViewItemNode {
    private let backgroundNode: ASDisplayNode
    private let topStripeNode: ASDisplayNode
    private let bottomStripeNode: ASDisplayNode
    private let maskNode: ASImageNode
    private let minimumTextNode: ImmediateTextNode
    private let maximumTextNode: ImmediateTextNode
    private let valueTextNode: ImmediateTextNode
    private let activateArea: AccessibilityAreaNode
    private var sliderView: TGPhotoEditorSliderView?

    private var item: EcoSliderItem?
    private var layoutParams: ListViewItemLayoutParams?

    init() {
        self.backgroundNode = ASDisplayNode()
        self.backgroundNode.isLayerBacked = true
        self.topStripeNode = ASDisplayNode()
        self.topStripeNode.isLayerBacked = true
        self.bottomStripeNode = ASDisplayNode()
        self.bottomStripeNode.isLayerBacked = true
        self.maskNode = ASImageNode()
        self.minimumTextNode = ImmediateTextNode()
        self.maximumTextNode = ImmediateTextNode()
        self.valueTextNode = ImmediateTextNode()
        self.activateArea = AccessibilityAreaNode()

        super.init(layerBacked: false)

        self.addSubnode(self.minimumTextNode)
        self.addSubnode(self.maximumTextNode)
        self.addSubnode(self.valueTextNode)
        self.addSubnode(self.activateArea)

        self.activateArea.increment = { [weak self] in
            self?.step(by: 1)
        }
        self.activateArea.decrement = { [weak self] in
            self?.step(by: -1)
        }
    }

    override func didLoad() {
        super.didLoad()

        let sliderView = TGPhotoEditorSliderView()
        sliderView.enablePanHandling = true
        sliderView.enableEdgeTap = true
        sliderView.trackCornerRadius = 2.0
        sliderView.lineSize = 4.0
        sliderView.minimumValue = 0.0
        sliderView.startValue = 0.0
        sliderView.maximumValue = 1.0
        sliderView.disablesInteractiveTransitionGestureRecognizer = true
        self.view.addSubview(sliderView)
        sliderView.addTarget(self, action: #selector(self.sliderValueChanged), for: .valueChanged)
        self.sliderView = sliderView

        if let item = self.item, let params = self.layoutParams {
            self.applyTheme(item.theme)
            self.updateSlider(item: item, params: params)
        }
    }

    private func applyTheme(_ theme: PresentationTheme) {
        guard let sliderView = self.sliderView else {
            return
        }
        sliderView.backgroundColor = theme.list.itemBlocksBackgroundColor
        sliderView.backColor = theme.list.itemSwitchColors.frameColor
        sliderView.startColor = theme.list.itemSwitchColors.frameColor
        sliderView.trackColor = theme.list.itemAccentColor
        sliderView.knobImage = PresentationResourcesItemList.knobImage(theme)
    }

    private func updateSlider(item: EcoSliderItem, params: ListViewItemLayoutParams) {
        guard let sliderView = self.sliderView else {
            return
        }
        let span = CGFloat(item.range.upperBound - item.range.lowerBound)
        sliderView.value = span > 0.0 ? CGFloat(item.value - item.range.lowerBound) / span : 0.0
        sliderView.frame = CGRect(origin: CGPoint(x: params.leftInset + 15.0, y: 37.0), size: CGSize(width: params.width - params.leftInset - params.rightInset - 15.0 * 2.0, height: 44.0))
        sliderView.hitTestEdgeInsets = UIEdgeInsets(top: -sliderView.frame.minX, left: 0.0, bottom: 0.0, right: -(params.rightInset + 15.0))
    }

    private func value(for position: CGFloat, item: EcoSliderItem) -> Int32 {
        let span = CGFloat(item.range.upperBound - item.range.lowerBound)
        let raw = Int32((max(0.0, min(1.0, position)) * span).rounded()) + item.range.lowerBound
        return min(item.range.upperBound, max(item.range.lowerBound, raw))
    }

    private func step(by delta: Int32) {
        guard let item = self.item else {
            return
        }
        let stepSize = max(1, (item.range.upperBound - item.range.lowerBound) / 10)
        item.updated(min(item.range.upperBound, max(item.range.lowerBound, item.value + delta * stepSize)))
    }

    @objc private func sliderValueChanged() {
        guard let sliderView = self.sliderView, let item = self.item else {
            return
        }
        let value = self.value(for: sliderView.value, item: item)
        if value != item.value {
            item.updated(value)
        }
    }

    func asyncLayout() -> (_ item: EcoSliderItem, _ params: ListViewItemLayoutParams, _ neighbors: ItemListNeighbors) -> (ListViewItemNodeLayout, () -> Void) {
        let currentItem = self.item
        return { [weak self] item, params, neighbors in
            let themeUpdated = currentItem?.theme !== item.theme
            let separatorHeight = UIScreenPixel
            let contentSize = CGSize(width: params.width, height: 88.0)
            let insets = itemListNeighborsGroupedInsets(neighbors, params)
            let layout = ListViewItemNodeLayout(contentSize: contentSize, insets: insets)
            let layoutSize = layout.size

            return (layout, { [weak self] in
                guard let self else {
                    return
                }
                self.item = item
                self.layoutParams = params

                self.backgroundNode.backgroundColor = item.theme.list.itemBlocksBackgroundColor
                self.topStripeNode.backgroundColor = item.theme.list.itemBlocksSeparatorColor
                self.bottomStripeNode.backgroundColor = item.theme.list.itemBlocksSeparatorColor
                if self.backgroundNode.supernode == nil {
                    self.insertSubnode(self.backgroundNode, at: 0)
                }
                if self.topStripeNode.supernode == nil {
                    self.insertSubnode(self.topStripeNode, at: 1)
                }
                if self.bottomStripeNode.supernode == nil {
                    self.insertSubnode(self.bottomStripeNode, at: 2)
                }
                if self.maskNode.supernode == nil {
                    self.insertSubnode(self.maskNode, at: 3)
                }

                let hasCorners = itemListHasRoundedBlockLayout(params)
                var hasTopCorners = false
                var hasBottomCorners = false
                switch neighbors.top {
                case .sameSection(false):
                    self.topStripeNode.isHidden = true
                default:
                    hasTopCorners = true
                    self.topStripeNode.isHidden = hasCorners
                }
                let bottomStripeOffset: CGFloat
                switch neighbors.bottom {
                case .sameSection(false):
                    bottomStripeOffset = -separatorHeight
                    self.bottomStripeNode.isHidden = false
                default:
                    bottomStripeOffset = 0.0
                    hasBottomCorners = true
                    self.bottomStripeNode.isHidden = hasCorners
                }

                self.maskNode.image = hasCorners ? PresentationResourcesItemList.cornersImage(item.theme, top: hasTopCorners, bottom: hasBottomCorners, glass: true) : nil
                self.backgroundNode.frame = CGRect(origin: CGPoint(x: 0.0, y: -min(insets.top, separatorHeight)), size: CGSize(width: params.width, height: contentSize.height + min(insets.top, separatorHeight) + min(insets.bottom, separatorHeight)))
                self.maskNode.frame = self.backgroundNode.frame.inset(by: UIEdgeInsets(top: 0.0, left: params.leftInset, bottom: 0.0, right: params.rightInset))
                self.topStripeNode.frame = CGRect(origin: CGPoint(x: 0.0, y: -min(insets.top, separatorHeight)), size: CGSize(width: layoutSize.width, height: separatorHeight))
                self.bottomStripeNode.frame = CGRect(origin: CGPoint(x: 0.0, y: contentSize.height + bottomStripeOffset), size: CGSize(width: layoutSize.width, height: separatorHeight))

                let secondaryFont = Font.regular(13.0)
                self.minimumTextNode.attributedText = NSAttributedString(string: "\(item.range.lowerBound)", font: secondaryFont, textColor: item.theme.list.itemSecondaryTextColor)
                self.maximumTextNode.attributedText = NSAttributedString(string: "\(item.range.upperBound)", font: secondaryFont, textColor: item.theme.list.itemSecondaryTextColor)
                self.valueTextNode.attributedText = NSAttributedString(string: "\(item.value)", font: Font.regular(16.0), textColor: item.theme.list.itemPrimaryTextColor)

                let minimumSize = self.minimumTextNode.updateLayout(CGSize(width: 100.0, height: 100.0))
                let maximumSize = self.maximumTextNode.updateLayout(CGSize(width: 100.0, height: 100.0))
                let valueSize = self.valueTextNode.updateLayout(CGSize(width: 200.0, height: 100.0))
                let sideInset: CGFloat = 18.0
                self.minimumTextNode.frame = CGRect(origin: CGPoint(x: params.leftInset + sideInset, y: 15.0), size: minimumSize)
                self.maximumTextNode.frame = CGRect(origin: CGPoint(x: params.width - params.rightInset - sideInset - maximumSize.width, y: 15.0), size: maximumSize)
                self.valueTextNode.frame = CGRect(origin: CGPoint(x: floor((params.width - valueSize.width) / 2.0), y: 11.0), size: valueSize)

                if themeUpdated {
                    self.applyTheme(item.theme)
                }
                self.updateSlider(item: item, params: params)

                self.activateArea.accessibilityValue = "\(item.value)"
                self.activateArea.accessibilityTraits = .adjustable
                self.activateArea.frame = CGRect(origin: CGPoint(x: params.leftInset, y: 0.0), size: CGSize(width: params.width - params.leftInset - params.rightInset, height: contentSize.height))
            })
        }
    }

    override func animateInsertion(_ currentTimestamp: Double, duration: Double, options: ListViewItemAnimationOptions) {
        self.layer.animateAlpha(from: 0.0, to: 1.0, duration: 0.4)
    }

    override func animateRemoved(_ currentTimestamp: Double, duration: Double) {
        self.layer.animateAlpha(from: 1.0, to: 0.0, duration: 0.15, removeOnCompletion: false)
    }
}
