import Foundation
import UIKit
import AsyncDisplayKit
import AnimatedStickerNode
import TelegramAnimatedStickerNode

/// The fire and the day count shown after a name. Its colour moves on with the streak, on the days in `levels`, round
/// the colour wheel from fire's own orange: gold, emerald, turquoise, blue, indigo, purple, pink, then black. It is one fire, recoloured per tier (`EcoStreakIcon1…9`,
/// animated `EcoStreak1…9.tgs`). A streak that ends tonight unless both write today is grey (`EcoStreakIcon0`).
public enum EcoStreakStyle {
    /// The day each colour starts on, tier 1 first.
    public static let levels: [Int] = [1, 10, 25, 30, 50, 100, 200, 365, 500]

    public static func tier(_ streak: Int) -> Int {
        return max(1, self.levels.filter { $0 <= streak }.count)
    }

    public static func icon(tier: Int) -> UIImage? {
        return UIImage(named: "EcoStreakIcon\(tier)")
    }

    public static func animationName(tier: Int) -> String {
        return "EcoStreak\(tier)"
    }

    public static func icon(_ streak: EcoStreak) -> UIImage? {
        return self.icon(tier: streak.isAtRisk ? 0 : self.tier(streak.count))
    }

    /// The same fire animated (`EcoStreak0…9.tgs`), its first frame the still icon.
    public static func animationName(_ streak: EcoStreak) -> String {
        return self.animationName(tier: streak.isAtRisk ? 0 : self.tier(streak.count))
    }

    /// The count's colour, the fire's own middle tone, darker on light backgrounds so it stays readable.
    public static func color(_ streak: EcoStreak, isDark: Bool) -> UIColor {
        if streak.isAtRisk {
            return isDark ? UIColor(rgb: 0x8E8E93) : UIColor(rgb: 0x8A8A8E)
        }
        return self.color(tier: self.tier(streak.count), isDark: isDark)
    }

    public static func color(tier: Int, isDark: Bool) -> UIColor {
        let light: UIColor
        let dark: UIColor
        switch tier {
        case 1:
            light = UIColor(rgb: 0xE8590C)
            dark = UIColor(rgb: 0xFF8A3D)
        case 2:
            light = UIColor(rgb: 0xB07800)
            dark = UIColor(rgb: 0xFFC933)
        case 3:
            light = UIColor(rgb: 0x2B8A3E)
            dark = UIColor(rgb: 0x51CF66)
        case 4:
            light = UIColor(rgb: 0x0C8599)
            dark = UIColor(rgb: 0x3BC9DB)
        case 5:
            light = UIColor(rgb: 0x1C7ED6)
            dark = UIColor(rgb: 0x4DABF7)
        case 6:
            light = UIColor(rgb: 0x4B3BDB)
            dark = UIColor(rgb: 0x8F85FF)
        case 7:
            light = UIColor(rgb: 0x9C36B5)
            dark = UIColor(rgb: 0xC77DFF)
        case 8:
            light = UIColor(rgb: 0xD6336C)
            dark = UIColor(rgb: 0xFF5C9A)
        default:
            light = UIColor(rgb: 0x1C1C1E)
            dark = UIColor(rgb: 0xF2F2F7)
        }
        return isDark ? dark : light
    }

    public static func font(size: CGFloat) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: .bold)
        if let rounded = base.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: rounded, size: size)
        }
        return base
    }

    /// The width a streak takes after a name: fire, a hairline gap, the count.
    public static func width(_ streak: EcoStreak, iconSide: CGFloat, fontSize: CGFloat) -> CGFloat {
        let text = NSAttributedString(string: "\(streak.count)", attributes: [.font: self.font(size: fontSize)])
        return iconSide + 1.0 + ceil(text.size().width)
    }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat((rgb >> 16) & 0xff) / 255.0, green: CGFloat((rgb >> 8) & 0xff) / 255.0, blue: CGFloat(rgb & 0xff) / 255.0, alpha: 1.0)
    }
}

public final class EcoStreakView: UIView {
    private let iconView = UIImageView()
    private let label = UILabel()
    private var animationNode: AnimatedStickerNode?
    private var animationName: String?
    public private(set) var streak: EcoStreak?
    /// As `isVisibleForAnimations` of an emoji status after a name: the fire plays only while its row is on screen (and
    /// emoji animate in the energy settings); coming on screen again plays it twice more.
    public var isVisibleForAnimations: Bool = true {
        didSet {
            if self.isVisibleForAnimations != oldValue {
                self.animationNode?.visibility = self.isVisibleForAnimations
            }
        }
    }

    override public init(frame: CGRect) {
        super.init(frame: frame)
        self.isUserInteractionEnabled = false
        self.iconView.contentMode = .scaleAspectFit
        self.addSubview(self.iconView)
        self.addSubview(self.label)
    }

    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Lays the streak out at the top left of its bounds and returns its size. `animated` plays the fire twice, then
    /// leaves it still, as an emoji status after a name does (`loopMode: .count(2)`); it plays again when the view
    /// comes back on screen or the fire changes colour. The still image stands in until the first frame is drawn.
    @discardableResult
    public func update(streak: EcoStreak, iconSide: CGFloat, fontSize: CGFloat, isDark: Bool, animated: Bool = true) -> CGSize {
        self.streak = streak
        self.iconView.image = EcoStreakStyle.icon(streak)
        self.label.attributedText = NSAttributedString(string: "\(streak.count)", attributes: [.font: EcoStreakStyle.font(size: fontSize), .foregroundColor: EcoStreakStyle.color(streak, isDark: isDark)])
        let textSize = self.label.attributedText?.size() ?? .zero
        let height = max(iconSide, ceil(textSize.height))
        let iconFrame = CGRect(x: 0.0, y: floor((height - iconSide) / 2.0), width: iconSide, height: iconSide)
        self.iconView.frame = iconFrame
        // The fire's flame sits low in its frame; the count lines up with its body.
        self.label.frame = CGRect(x: iconSide + 1.0, y: floor((height - ceil(textSize.height)) / 2.0) + 0.5, width: ceil(textSize.width), height: ceil(textSize.height))

        let name = EcoStreakStyle.animationName(streak)
        if animated {
            let animationNode: AnimatedStickerNode
            if let current = self.animationNode {
                animationNode = current
            } else {
                animationNode = DefaultAnimatedStickerNodeImpl()
                animationNode.isUserInteractionEnabled = false
                self.animationNode = animationNode
                self.insertSubview(animationNode.view, aboveSubview: self.iconView)
            }
            if self.animationName != name || animationNode.bounds.size != iconFrame.size {
                self.animationName = name
                // The still fire shows until the new animation draws, not the last frame of an earlier colour.
                self.iconView.isHidden = false
                animationNode.isHidden = true
                animationNode.started = { [weak self, weak animationNode] in
                    animationNode?.isHidden = false
                    self?.iconView.isHidden = true
                }
                let pixelSide = Int(ceil(iconSide * UIScreen.main.scale))
                animationNode.setup(source: AnimatedStickerNodeLocalFileSource(name: name), width: pixelSide, height: pixelSide, playbackMode: .count(2), mode: .direct(cachePathPrefix: nil))
                // A node that already played to its end is stopped: going through hidden starts it again once on screen.
                animationNode.visibility = false
                animationNode.visibility = self.isVisibleForAnimations
            }
            animationNode.frame = iconFrame
            animationNode.updateLayout(size: iconFrame.size)
        } else if let animationNode = self.animationNode {
            self.animationNode = nil
            self.animationName = nil
            animationNode.view.removeFromSuperview()
            self.iconView.isHidden = false
        }
        return CGSize(width: iconSide + 1.0 + ceil(textSize.width), height: height)
    }
}
