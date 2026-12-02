import Foundation

public func ecoBaseBundleIdentifier() -> String {
    guard let bundleId = Bundle.main.bundleIdentifier else {
        return ""
    }
    if Bundle.main.bundlePath.hasSuffix(".appex"), let lastDot = bundleId.range(of: ".", options: .backwards) {
        return String(bundleId[..<lastDot.lowerBound])
    }
    return bundleId
}

public func ecoAppGroupIdentifier() -> String {
    return "group." + ecoBaseBundleIdentifier()
}
