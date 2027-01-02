import Foundation
import UIKit
import Display
import EcoPreferences
import EcoStrings

let ecoHasDynamicIsland = DeviceMetrics(screenSize: UIScreen.main.bounds.size, scale: UIScreen.main.scale, statusBarHeight: 0.0, onScreenNavigationHeight: nil).hasDynamicIsland

enum EcoFeatureCategory: String, CaseIterable {
    case appearance
    case profile
    case tabs
    case folders
    case chatList
    case stories
    case experiments
    case messages
    case photos
    case stickers
    case roundVideos
    case calls
    case translation
    case other
    case integrations

    static let interface: [EcoFeatureCategory] = {
        let categories: [EcoFeatureCategory] = [.profile, .tabs, .folders, .chatList, .stories, .experiments]
        // Before iOS 26 there is no Liquid Glass to turn off.
        if #available(iOS 26.0, *) {
            return [.appearance] + categories
        }
        return categories
    }()
    static let media: [EcoFeatureCategory] = [.photos, .stickers, .roundVideos, .calls, .translation]

    var icon: String {
        switch self {
        case .appearance:
            return "Chat/Context Menu/ApplyTheme"
        case .profile:
            return "Chat/Context Menu/User"
        case .tabs:
            return "Chat/Context Menu/Apps"
        case .folders:
            return "Chat/Context Menu/Folder"
        case .chatList:
            return "Chat/Context Menu/Chats"
        case .stories:
            return "Chat/Context Menu/Stories"
        case .experiments:
            return "Chat/Context Menu/Settings"
        case .messages:
            return "Chat/Context Menu/MessageBubble"
        case .photos:
            return "Chat/Context Menu/Image"
        case .stickers:
            return "Chat/Context Menu/Smile"
        case .roundVideos:
            return "Chat/Context Menu/VideoCall"
        case .calls:
            return "Chat/Context Menu/PhoneCall"
        case .translation:
            return "Chat/Context Menu/Translate"
        case .other:
            return "Chat/Context Menu/More"
        case .integrations:
            return "Chat/Context Menu/Link"
        }
    }

    func title(_ strings: EcoSettingsStrings) -> String {
        switch self {
        case .appearance:
            return strings.get(.appearance)
        case .profile:
            return strings.get(.profile)
        case .tabs:
            return strings.get(.tabs)
        case .folders:
            return strings.get(.folders)
        case .chatList:
            return strings.get(.chatList)
        case .stories:
            return strings.get(.stories)
        case .experiments:
            return strings.get(.experiments)
        case .messages:
            return strings.get(.messages)
        case .photos:
            return strings.get(.photos)
        case .stickers:
            return strings.get(.stickers)
        case .roundVideos:
            return strings.get(.roundVideos)
        case .calls:
            return strings.get(.calls)
        case .translation:
            return strings.get(.translation)
        case .other:
            return strings.get(.other)
        case .integrations:
            return strings.get(.integrations)
        }
    }
}

struct EcoFeatureEnvironment {
    let profileV2: Bool
    let setProfileV2: (Bool) -> Void
    var callsTabShown: Bool = true
    var newsTabAvailable: Bool = false
}

/// The Tabs summary's share of the tabs themselves: Contacts, Calls and (where the account has it) News can be hidden.
func ecoOptionalTabCounts(environment: EcoFeatureEnvironment) -> (enabled: Int, total: Int) {
    let preferences = EcoPreferences.shared
    var enabled = 0
    var total = 0
    for tab in EcoRootTab.allCases where !tab.isAlwaysShown {
        switch tab {
        case .calls:
            total += 1
            enabled += environment.callsTabShown ? 1 : 0
        case .news:
            if environment.newsTabAvailable {
                total += 1
                enabled += preferences.isTabShown(tab) ? 1 : 0
            }
        default:
            total += 1
            enabled += preferences.isTabShown(tab) ? 1 : 0
        }
    }
    return (enabled, total)
}

func ecoFeatureSections(_ category: EcoFeatureCategory, strings: EcoSettingsStrings, legacyStrings: EcoStrings, environment: EcoFeatureEnvironment) -> [EcoFeatureSection] {
    let s = strings.get
    switch category {
    case .appearance:
        return [
            EcoFeatureSection(.toggles([EcoFeatureToggle(s(.disableLiquidGlass), \.disableLiquidGlass, requiresRestart: true)]), footer: s(.disableLiquidGlassFooter))
        ]
    case .profile:
        var appearance = [EcoFeatureToggle(legacyStrings.get(.hideProfileShortcuts), \.hideProfileShortcuts)]
        var appearanceFooter: String?
        if !ecoHasDynamicIsland {
            appearance.append(EcoFeatureToggle(legacyStrings.get(.islandAvatarAnimation), \.islandAvatarAnimation))
            appearanceFooter = environment.profileV2 ? s(.islandEffectProfileV2Footer) : legacyStrings.get(.islandAvatarFooter)
        }
        return [
            EcoFeatureSection(.toggles(appearance), footer: appearanceFooter),
            EcoFeatureSection(header: s(.profileHeader), .toggles([
                EcoFeatureToggle(s(.showProfileId), \.showProfileId),
                EcoFeatureToggle(s(.showDataCenter), \.showDataCenter),
                EcoFeatureToggle(s(.showCreationDate), \.showCreationDate),
                EcoFeatureToggle(s(.showRegistrationDate), \.showRegistrationDate)
            ]), footer: s(.showCreationDateFooter) + " " + s(.showRegistrationDateFooter)),
            EcoFeatureSection(.toggles([EcoFeatureToggle(s(.hidePhoneInSettings), \.hidePhoneInSettings)]), footer: s(.hidePhoneInSettingsFooter)),
            EcoFeatureSection(header: s(.accountColorsHeader), .slider(EcoFeatureSlider(\.accountColorsSaturation, range: 0 ... 100)), footer: s(.accountColorsFooter))
        ]
    case .experiments:
        var profileV2Footer = s(.profileV2Footer)
        if !ecoHasDynamicIsland {
            profileV2Footer += " " + s(.islandEffectProfileV2Footer)
        }
        return [
            EcoFeatureSection(.toggles([EcoFeatureToggle(id: "profileV2", title: s(.profileV2), value: environment.profileV2, apply: environment.setProfileV2)]), footer: profileV2Footer)
        ]
    case .tabs:
        return [
            EcoFeatureSection(.toggles([
                EcoFeatureToggle(s(.hideTabBar), \.hideTabBar),
                EcoFeatureToggle(s(.showTabNames), \.showTabNames),
                EcoFeatureToggle(s(.wideTabBar), \.wideTabBar)
            ]), footer: s(.wideTabBarFooter))
        ]
    case .folders:
        return [
            EcoFeatureSection(.toggles([
                EcoFeatureToggle(s(.compactFolderNames), \.compactFolderNames),
                EcoFeatureToggle(s(.allChatsHidden), \.allChatsHidden),
                EcoFeatureToggle(s(.rememberLastFolder), \.rememberLastFolder)
            ]), footer: s(.rememberLastFolderFooter)),
            EcoFeatureSection(header: s(.allChatsTitleHeader), .choice(EcoFeatureChoice(\.allChatsTitleLength, title: { length in
                switch length {
                case .none:
                    return s(.allChatsTitleDefault)
                case .short:
                    return s(.allChatsTitleShort)
                case .long:
                    return s(.allChatsTitleLong)
                }
            })))
        ]
    case .chatList:
        var swipeOptions = [EcoFeatureToggle(s(.disableChatSwipeOptions), \.disableChatSwipeOptions)]
        if !EcoPreferences.shared.disableChatSwipeOptions {
            swipeOptions.append(EcoFeatureToggle(s(.disableDeleteChatSwipeOption), \.disableDeleteChatSwipeOption))
        }
        return [
            EcoFeatureSection(header: s(.chatSwipeHeader), .toggles(swipeOptions))
        ]
    case .stories:
        return [
            EcoFeatureSection(.toggles([
                EcoFeatureToggle(s(.hideStories), \.hideStories)
            ]))
        ]
    case .messages:
        return [
            EcoFeatureSection(.toggles([
                EcoFeatureToggle(s(.secondsInMessages), \.secondsInMessages),
                EcoFeatureToggle(s(.wideChannelPosts), \.wideChannelPosts),
                EcoFeatureToggle(s(.compactReactions), \.compactReactions),
                EcoFeatureToggle(s(.disableDeletionEffect), \.disableDeletionEffect)
            ])),
            EcoFeatureSection(.toggles([
                EcoFeatureToggle(s(.sendWithReturnKey), \.sendWithReturnKey),
                EcoFeatureToggle(s(.disableSendAsButton), \.disableSendAsButton),
                EcoFeatureToggle(s(.hideRecordingButton), \.hideRecordingButton),
                EcoFeatureToggle(s(.hideChannelBottomButton), \.hideChannelBottomButton)
            ])),
            EcoFeatureSection(.toggles([
                EcoFeatureToggle(s(.disableScrollToNextChannel), \.disableScrollToNextChannel),
                EcoFeatureToggle(s(.disableScrollToNextTopic), \.disableScrollToNextTopic)
            ])),
            EcoFeatureSection(header: s(.doubleTapHeader), .choice(EcoFeatureChoice(\.outgoingDoubleTapAction, title: { action in
                switch action {
                case .default:
                    return s(.doubleTapDefault)
                case .none:
                    return s(.doubleTapNone)
                case .edit:
                    return s(.doubleTapEdit)
                }
            })))
        ]
    case .photos:
        return [
            EcoFeatureSection(.toggles([EcoFeatureToggle(s(.sendLargePhotos), \.sendLargePhotos)]), footer: s(.sendLargePhotosFooter)),
            EcoFeatureSection(header: s(.photoQualityHeader), .slider(EcoFeatureSlider(\.outgoingPhotoQuality, range: EcoPreferences.photoQualityRange)), footer: s(.photoQualityFooter))
        ]
    case .stickers:
        return [
            EcoFeatureSection(header: s(.stickerSizeHeader), .slider(EcoFeatureSlider(\.stickerSize, range: EcoPreferences.stickerSizeRange))),
            EcoFeatureSection(.toggles([
                EcoFeatureToggle(s(.stickerTimestamp), \.stickerTimestamp),
                EcoFeatureToggle(s(.forceEmojiTab), \.forceEmojiTab),
                EcoFeatureToggle(s(.defaultEmojisFirst), \.defaultEmojisFirst)
            ]), footer: s(.defaultEmojisFirstFooter))
        ]
    case .roundVideos:
        return [
            EcoFeatureSection(.toggles([EcoFeatureToggle(s(.roundVideosRearCamera), \.roundVideosStartWithRearCamera)]))
        ]
    case .calls:
        return [
            EcoFeatureSection(.toggles([EcoFeatureToggle(s(.confirmCalls), \.confirmCalls)]), footer: s(.confirmCallsFooter)),
            EcoFeatureSection(.toggles([EcoFeatureToggle(s(.forceBuiltInMicrophone), \.forceBuiltInMicrophone)]), footer: s(.forceBuiltInMicrophoneFooter))
        ]
    case .translation:
        return [
            EcoFeatureSection(header: s(.translationServiceHeader), .choice(EcoFeatureChoice(\.translationService, title: { service in
                switch service {
                case .telegram:
                    return s(.translationServiceTelegram)
                case .google:
                    return s(.translationServiceGoogle)
                case .system:
                    return s(.translationServiceSystem)
                }
            })), footer: s(.translationServiceFooter))
        ]
    case .other:
        var gallery = [EcoFeatureToggle(s(.disableGalleryCamera), \.disableGalleryCamera)]
        if !EcoPreferences.shared.disableGalleryCamera {
            gallery.append(EcoFeatureToggle(s(.disableGalleryCameraPreview), \.disableGalleryCameraPreview))
        }
        return [
            EcoFeatureSection(header: s(.galleryHeader), .toggles(gallery), footer: s(.galleryFooter)),
            EcoFeatureSection(header: s(.pipSwipeHeader), .choice(EcoFeatureChoice(\.videoPictureInPictureSwipe, title: { direction in
                switch direction {
                case .up:
                    return s(.pipSwipeUp)
                case .down:
                    return s(.pipSwipeDown)
                case .none:
                    return s(.pipSwipeNone)
                }
            })), footer: s(.pipSwipeFooter)),
            EcoFeatureSection(header: s(.notificationsSectionHeader), .toggles([EcoFeatureToggle(s(.hideAccountInNotifications), \.hideAccountInNotifications)]), footer: s(.hideAccountInNotificationsFooter)),
            EcoFeatureSection(header: s(.networkHeader), .toggles([EcoFeatureToggle(s(.uploadSpeedBoost), \.uploadSpeedBoost)]), footer: s(.uploadSpeedBoostFooter)),
            EcoFeatureSection(header: s(.downloadBoostHeader), .choice(EcoFeatureChoice(\.downloadSpeedBoost, title: { boost in
                switch boost {
                case .none:
                    return s(.downloadBoostNone)
                case .medium:
                    return s(.downloadBoostMedium)
                case .maximum:
                    return s(.downloadBoostMaximum)
                }
            })), footer: s(.downloadBoostFooter))
        ]
    case .integrations:
        var streaks = [EcoFeatureToggle(s(.streaks), \.streaks)]
        if EcoPreferences.shared.streaks {
            streaks.append(EcoFeatureToggle(s(.streaksInChat), \.streaksInChat))
            streaks.append(EcoFeatureToggle(s(.streaksInProfile), \.streaksInProfile))
        }
        return [
            EcoFeatureSection(header: s(.madHeader), .toggles([EcoFeatureToggle(s(.madIntegrations), \.madIntegrations)]), footer: s(.madIntegrationsFooter)),
            EcoFeatureSection(header: s(.streaksHeader), .toggles(streaks))
        ]
    }
}
