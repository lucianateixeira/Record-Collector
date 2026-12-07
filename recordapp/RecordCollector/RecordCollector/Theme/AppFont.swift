import SwiftUI
import UIKit

/// Custom fonts need the PostScript name, NOT the file name.
/// Run AppFont.printInstalled() once (e.g. in RecordCollectorApp.init)
/// and copy the exact names from the Xcode console into the constants below.
enum AppFont {
    static let heading = "Borel-Regular"        // check with printInstalled()
    static let body    = "Montserrat-Regular"   // check with printInstalled()
    static let script  = "CedarvilleCursive"    // check with printInstalled()

    static func printInstalled() {
        for family in UIFont.familyNames.sorted() {
            print(family, UIFont.fontNames(forFamilyName: family))
        }
    }
}
