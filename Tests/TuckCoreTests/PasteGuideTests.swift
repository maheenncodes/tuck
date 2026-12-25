import Foundation
import Testing

@testable import TuckCore

@Suite struct PasteGuideTests {
    @Test func eachVersionGetsItsOwnSteps() {
        func guide(_ major: Int, _ minor: Int) -> PasteGuide {
            PasteGuide(OperatingSystemVersion(majorVersion: major, minorVersion: minor, patchVersion: 1))
        }
        #expect(guide(14, 0) == .accessibility && guide(26, 5) == .accessibility)
        #expect(guide(27, 0) == .deviceControl && guide(27, 2) == .deviceControl)
        #expect(guide(27, 3) == .protectionOverride && guide(28, 0) == .protectionOverride)
    }
}
