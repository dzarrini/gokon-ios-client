import SwiftUI

enum AppConstants {
    // MARK: - Colors
    enum Colors {
        static let primaryBlue = Color.blue
        static let secondaryGray = Color(.systemGray6)
        static let successGreen = Color.green
        static let warningOrange = Color.orange
        static let dangerRed = Color.red
    }

    // MARK: - Spacing
    enum Spacing {
        static let extraSmall: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
        static let extraLarge: CGFloat = 32
    }

    // MARK: - Corner Radius
    enum CornerRadius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
    }

    // MARK: - Icon Sizes
    enum IconSize {
        static let small: CGFloat = 20
        static let medium: CGFloat = 24
        static let large: CGFloat = 32
        static let extraLarge: CGFloat = 50
    }

    // MARK: - Image Sizes
    enum ImageSize {
        static let thumbnail: CGFloat = 40
        static let small: CGFloat = 60
        static let medium: CGFloat = 80
        static let large: CGFloat = 120
    }

    // MARK: - Age Range
    enum AgeRange {
        static let minimum = 18
        static let maximum = 100
    }

    // MARK: - Gender Options
    enum Gender {
        static let options = ["Male", "Female", "Other"]
    }

    // MARK: - Validation
    enum Validation {
        static let minNameLength = 1
        static let maxNameLength = 50
        static let maxBioLength = 500
    }
}
