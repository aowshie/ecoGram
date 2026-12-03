import Foundation
import UIKit
import Display
import AsyncDisplayKit
import SwiftSignalKit
import TelegramPresentationData
import ItemListUI
import ComponentFlow
import SliderComponent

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
    private let slider = ComponentView<Empty>()

    private var item: EcoSliderItem?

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

        super.init(layerBacked: false)

        self.addSubnode(self.minimumTextNode)
        self.addSubnode(self.maximumTextNode)
        self.addSubnode(self.valueTextNode)
    }

    func asyncLayout() -> (_ item: EcoSliderItem, _ params: ListViewItemLayoutParams, _ neighbors: ItemListNeighbors) -> (ListViewItemNodeLayout, () -> Void) {
        return { [weak self] item, params, neighbors in
            let separatorHeight = UIScreenPixel
            let separatorRightInset: CGFloat = 16.0
            let verticalInset: CGFloat = 4.0
            let contentSize = CGSize(width: params.width, height: 88.0 + verticalInset * 2.0)
            let insets = itemListNeighborsGroupedInsets(neighbors, params)
            let layout = ListViewItemNodeLayout(contentSize: contentSize, insets: insets)
            let layoutSize = layout.size

            return (layout, { [weak self] in
                guard let self else {
                    return
                }
                self.item = item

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
                let bottomStripeInset: CGFloat
                let bottomStripeOffset: CGFloat
                switch neighbors.bottom {
                case .sameSection(false):
                    bottomStripeInset = params.leftInset + 16.0
                    bottomStripeOffset = -separatorHeight
                    self.bottomStripeNode.isHidden = false
                default:
                    bottomStripeInset = 0.0
                    bottomStripeOffset = 0.0
                    hasBottomCorners = true
                    self.bottomStripeNode.isHidden = hasCorners
                }

                self.maskNode.image = hasCorners ? PresentationResourcesItemList.cornersImage(item.theme, top: hasTopCorners, bottom: hasBottomCorners, glass: true) : nil
                self.backgroundNode.frame = CGRect(origin: CGPoint(x: 0.0, y: -min(insets.top, separatorHeight)), size: CGSize(width: params.width, height: contentSize.height + min(insets.top, separatorHeight) + min(insets.bottom, separatorHeight)))
                self.maskNode.frame = self.backgroundNode.frame.inset(by: UIEdgeInsets(top: 0.0, left: params.leftInset, bottom: 0.0, right: params.rightInset))
                self.topStripeNode.frame = CGRect(origin: CGPoint(x: 0.0, y: -min(insets.top, separatorHeight)), size: CGSize(width: layoutSize.width, height: separatorHeight))
                self.bottomStripeNode.frame = CGRect(origin: CGPoint(x: bottomStripeInset, y: contentSize.height + bottomStripeOffset), size: CGSize(width: layoutSize.width - bottomStripeInset - params.rightInset - separatorRightInset, height: separatorHeight))

                let secondaryFont = Font.regular(13.0)
                self.minimumTextNode.attributedText = NSAttributedString(string: "\(item.range.lowerBound)", font: secondaryFont, textColor: item.theme.list.itemSecondaryTextColor)
                self.maximumTextNode.attributedText = NSAttributedString(string: "\(item.range.upperBound)", font: secondaryFont, textColor: item.theme.list.itemSecondaryTextColor)
                self.valueTextNode.attributedText = NSAttributedString(string: "\(item.value)", font: Font.regular(16.0), textColor: item.theme.list.itemPrimaryTextColor)

                let minimumSize = self.minimumTextNode.updateLayout(CGSize(width: 100.0, height: 100.0))
                let maximumSize = self.maximumTextNode.updateLayout(CGSize(width: 100.0, height: 100.0))
                let valueSize = self.valueTextNode.updateLayout(CGSize(width: 200.0, height: 100.0))
                let sideInset: CGFloat = 18.0
                self.minimumTextNode.frame = CGRect(origin: CGPoint(x: params.leftInset + sideInset, y: 15.0 + verticalInset), size: minimumSize)
                self.maximumTextNode.frame = CGRect(origin: CGPoint(x: params.width - params.rightInset - sideInset - maximumSize.width, y: 15.0 + verticalInset), size: maximumSize)
                self.valueTextNode.frame = CGRect(origin: CGPoint(x: params.leftInset + floor((params.width - params.leftInset - params.rightInset - valueSize.width) / 2.0), y: 11.0 + verticalInset), size: valueSize)

                let lowerBound = item.range.lowerBound
                let sliderSize = self.slider.update(
                    transition: .immediate,
                    component: AnyComponent(
                        SliderComponent(
                            content: .discrete(.init(
                                valueCount: Int(item.range.upperBound - lowerBound) + 1,
                                value: Int(item.value - lowerBound),
                                markPositions: false,
                                valueUpdated: { [weak self] position in
                                    guard let item = self?.item else {
                                        return
                                    }
                                    let value = lowerBound + Int32(position)
                                    if value != item.value {
                                        item.updated(value)
                                    }
                                }
                            )),
                            useNative: true,
                            trackBackgroundColor: item.theme.list.itemSwitchColors.frameColor,
                            trackForegroundColor: item.theme.list.itemAccentColor,
                            accessibilityValue: "\(item.value)"
                        )
                    ),
                    environment: {},
                    containerSize: CGSize(width: params.width - params.leftInset - params.rightInset - 15.0 * 2.0, height: 44.0)
                )
                if let sliderView = self.slider.view {
                    if sliderView.superview == nil {
                        self.view.addSubview(sliderView)
                    }
                    sliderView.frame = CGRect(origin: CGPoint(x: floorToScreenPixels(params.leftInset + (params.width - params.leftInset - params.rightInset - sliderSize.width) / 2.0), y: 36.0 + verticalInset), size: sliderSize)
                }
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
