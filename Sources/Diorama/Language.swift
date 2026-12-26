import Foundation

/// A text in the language of the Mac. The Catalan in the code is the key; the rest are in Resources/*.lproj, and tools/strings.py checks that none is missing.
/// `Text("…")`, `Button("…")` and the like already do this on their own.
func L(_ key: String.LocalizationValue) -> String { String(localized: key) }
