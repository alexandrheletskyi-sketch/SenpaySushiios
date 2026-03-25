import SwiftUI

enum AppFont {
    static func light(_ size: CGFloat) -> Font {
        .custom("Unbounded-Light", size: size)
    }

    static func regular(_ size: CGFloat) -> Font {
        .custom("Unbounded-Regular", size: size)
    }

    static func medium(_ size: CGFloat) -> Font {
        .custom("Unbounded-Medium", size: size)
    }

    static func semibold(_ size: CGFloat) -> Font {
        .custom("Unbounded-SemiBold", size: size)
    }

    static func bold(_ size: CGFloat) -> Font {
        .custom("Unbounded-Bold", size: size)
    }

    static func black(_ size: CGFloat) -> Font {
        .custom("Unbounded-Black", size: size)
    }

    static func extraBold(_ size: CGFloat) -> Font {
        .custom("Unbounded-ExtraBold", size: size)
    }
}
