import Foundation
import Testing
@testable import SwiftCardanoCore

@Suite("Hex parsing")
struct HexParsingTests {
    @Test("Data(hexString:) accepts only whole pairs of hex digits")
    func strict() {
        #expect(Data(hexString: "00fFaB") == Data([0x00, 0xff, 0xab]))
        #expect(Data(hexString: "") == Data())
        for bad in ["abc", "abz", "+0", "-1", "0x00", "ab cd", "\u{FF10}\u{FF10}", "é1"] {
            #expect(Data(hexString: bad) == nil, "\(bad)")
        }
    }

    @Test("hexStringToData removes spaces before it pads")
    func lenient() {
        #expect("ab cd".hexStringToData == Data([0xab, 0xcd]))
        #expect("ab\ncd".hexStringToData == Data([0xab, 0xcd]))
        #expect("abc".hexStringToData == Data([0x0a, 0xbc]))
        for bad in ["zz", "+0", "ab-1"] {
            #expect(bad.hexStringToData.isEmpty, "\(bad)")
        }
    }
}
