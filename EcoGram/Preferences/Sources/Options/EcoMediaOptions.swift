import Foundation

public enum EcoVideoPictureInPictureSwipe: String, CaseIterable {
    case up
    case down
    case none
}

extension EcoPreferences {
    public static let photoQualityRange: ClosedRange<Int32> = 10 ... 100
    public static let stickerSizeRange: ClosedRange<Int32> = 50 ... 100

    static let mediaDefaults: [String: Any] = [
        "stickerSize": 100,
        "stickerTimestamp": true,
        "forceEmojiTab": false,
        "defaultEmojisFirst": false,
        "startTelescopeWithRearCam": false,
        "disableGalleryCamera": false,
        "disableGalleryCameraPreview": false,
        "combinedMediaViewer": false,
        "videoControlsInFooter": false,
        "videoPIPSwipeDirection": EcoVideoPictureInPictureSwipe.up.rawValue
    ]

    static let sharedMediaDefaults: [String: Any] = [
        "sendLargePhotos": false,
        "outgoingPhotoQuality": 72
    ]

    public var sendLargePhotos: Bool {
        get { return self.sharedBool("sendLargePhotos") }
        set {
            self.defaults.set(newValue, forKey: "sendLargePhotos")
            self.setSharedOption(newValue, "sendLargePhotos")
        }
    }

    public var outgoingPhotoQuality: Int32 {
        get {
            let stored = Int32(clamping: (self.sharedDefaults ?? self.defaults).integer(forKey: "outgoingPhotoQuality"))
            return EcoPreferences.photoQualityRange.clamp(stored)
        }
        set {
            let value = Int(EcoPreferences.photoQualityRange.clamp(newValue))
            self.defaults.set(value, forKey: "outgoingPhotoQuality")
            self.setSharedOption(value, "outgoingPhotoQuality")
        }
    }

    public var stickerSize: Int32 {
        get { return EcoPreferences.stickerSizeRange.clamp(self.int32("stickerSize")) }
        set { self.setOption(Int(EcoPreferences.stickerSizeRange.clamp(newValue)), "stickerSize") }
    }

    public var stickerTimestamp: Bool {
        get { return self.bool("stickerTimestamp") }
        set { self.setOption(newValue, "stickerTimestamp") }
    }

    public var forceEmojiTab: Bool {
        get { return self.bool("forceEmojiTab") }
        set { self.setOption(newValue, "forceEmojiTab") }
    }

    public var defaultEmojisFirst: Bool {
        get { return self.bool("defaultEmojisFirst") }
        set { self.setOption(newValue, "defaultEmojisFirst") }
    }

    public var roundVideosStartWithRearCamera: Bool {
        get { return self.bool("startTelescopeWithRearCam") }
        set { self.setOption(newValue, "startTelescopeWithRearCam") }
    }

    public var disableGalleryCamera: Bool {
        get { return self.bool("disableGalleryCamera") }
        set { self.setOption(newValue, "disableGalleryCamera") }
    }

    public var disableGalleryCameraPreview: Bool {
        get { return self.bool("disableGalleryCameraPreview") }
        set { self.setOption(newValue, "disableGalleryCameraPreview") }
    }

    public var combinedMediaViewer: Bool {
        get { return self.bool("combinedMediaViewer") }
        set { self.setOption(newValue, "combinedMediaViewer") }
    }

    public var videoControlsInFooter: Bool {
        get { return self.bool("videoControlsInFooter") }
        set { self.setOption(newValue, "videoControlsInFooter") }
    }

    public var videoPictureInPictureSwipe: EcoVideoPictureInPictureSwipe {
        get { return self.choice("videoPIPSwipeDirection", fallback: .up) }
        set { self.setOption(newValue.rawValue, "videoPIPSwipeDirection") }
    }
}

private extension ClosedRange where Bound == Int32 {
    func clamp(_ value: Int32) -> Int32 {
        return Swift.max(self.lowerBound, Swift.min(self.upperBound, value))
    }
}
