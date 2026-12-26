import Foundation
import Testing

@testable import SwiftCardanoCore

/// Plutus data caps a byte string at 64 bytes. Longer ones are written as an
/// indefinite-length string of 64-byte chunks; Aiken's `cbor.serialise` gives
/// the expected bytes here.
@Suite("Long Plutus byte strings")
struct PlutusDataLongBytesTests {
    let bytes = Data(0...0x43)
    let aiken = "5f5840000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f4440414243ff"

    @Test("Bytes over 64 are written in 64-byte chunks, as Aiken writes them")
    func chunked() throws {
        let data = PlutusData.bytes(try Bytes(from: bytes))
        #expect(try data.toCBORData().toHex == aiken)
    }

    @Test("Chunked bytes read back whole, and write the same again")
    func roundTrip() throws {
        let data = try PlutusData.fromCBOR(data: aiken.hexStringToData)
        guard case .bytes(let read) = data else {
            Issue.record("\(data)")
            return
        }
        #expect(read.data == bytes)
        #expect(try data.toCBORData().toHex == aiken)
    }

    @Test("64 bytes or fewer stay one definite string")
    func short() throws {
        let data = PlutusData.bytes(try Bytes(from: Data(repeating: 0xAB, count: 64)))
        #expect(try data.toCBORData().toHex == "5840" + String(repeating: "ab", count: 64))
    }

    /// The ledger refuses a transaction whose data is written this way.
    @Test("A string or chunk over 64 bytes is refused, also as a bignum")
    func tooLong() throws {
        let long = "5841" + String(repeating: "01", count: 65)
        let short = "5840" + String(repeating: "01", count: 64)
        for hex in [long, "5f\(long)ff", "5f41ff\(long)ff", "c2\(long)", "c35f\(long)ff", "9f\(long)ff"] {
            #expect(throws: (any Error).self) { try PlutusData.fromCBOR(data: hex.hexStringToData) }
        }
        for hex in [short, "5f\(short)\(short)ff", "c2\(short)", "c35f\(short)\(short)ff"] {
            #expect(throws: Never.self) { try PlutusData.fromCBOR(data: hex.hexStringToData) }
        }
    }

    @Test("A bignum's tag takes one byte")
    func bignumTag() throws {
        #expect(try PlutusData.fromCBOR(data: "c24101".hexStringToData) == .bigInt(.int(1)))
        for hex in ["d8024101", "d8034101", "d900024101", "da000000024101"] {
            #expect(throws: (any Error).self) { try PlutusData.fromCBOR(data: hex.hexStringToData) }
        }
    }
}
