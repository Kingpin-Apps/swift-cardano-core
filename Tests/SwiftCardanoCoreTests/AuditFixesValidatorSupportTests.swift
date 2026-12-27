import CBORCodable
import CryptoSwift
import Foundation
import OrderedCollections
import Testing

@testable import SwiftCardanoCore

// Things swift-cardano-txvalidator needs to judge a transaction as the ledger does.

@Suite struct ByronAttributesSizeTests {
    private static func address(_ attributes: [(UInt64, Data)]) throws -> ByronAddress {
        let map = CBOR.map(OrderedDictionary(
            uniqueKeysWithValues: attributes.map { (CBOR.unsignedInt($0.0), CBOR.byteString($0.1)) }))
        let payload = try CBOREncoder().encode(
            CBOR.array([.byteString(Data(repeating: 1, count: 28)), map, .unsignedInt(0)]))
        let bytes = try CBOREncoder().encode(CBOR.array([
            .tagged(24, .byteString(payload)), .unsignedInt(UInt64(Checksum.crc32(Array(payload)))),
        ]))
        return try ByronAddress(from: .bytes(bytes))
    }

    private static func path(_ count: Int) throws -> Data {
        try CBOREncoder().encode(CBOR.byteString(Data(repeating: 7, count: count)))
    }

    @Test("The size is the derivation path without its header, and every unknown value")
    func sizes() throws {
        #expect(try Self.address([]).attributesSize == 0)
        #expect(try Self.address([(1, Self.path(28))]).attributesSize == 28)
        #expect(try Self.address([(1, Self.path(64))]).attributesSize == 64)
        #expect(try Self.address([(1, Self.path(65))]).attributesSize == 65)
        #expect(try Self.address([(3, Data(count: 65))]).attributesSize == 65)
        #expect(try Self.address([(1, Self.path(40)), (3, Data(count: 20)), (9, Data(count: 5))]).attributesSize == 65)
        // The protocol magic does not count.
        #expect(try Self.address([(2, Data([0x01]))]).attributesSize == 0)
    }

    @Test("An address made from its parts has the size it has when read back")
    func created() throws {
        let made = try ByronAddress.create(
            root: Data(repeating: 1, count: 28),
            attributes: ByronAddressAttributes(derivationPath: Self.path(30), protocolMagic: 1))
        #expect(made.attributesSize == 30)
        #expect(try ByronAddress(from: .bytes(made.toBytes())).attributesSize == 30)
    }
}

@Suite struct VoteDelegationKnownTests {
    @Test("Whether the vote delegation is known survives JSON, and is known unless said otherwise")
    func roundTrip() throws {
        let known = StakeAddressInfo(address: "stake1", rewardAccountBalance: 1)
        let unknown = StakeAddressInfo(address: "stake1", rewardAccountBalance: 1, isVoteDelegationKnown: false)
        #expect(known.isVoteDelegationKnown && known != unknown)
        for info in [known, unknown] {
            let json = try JSONEncoder().encode(info)
            #expect(try JSONDecoder().decode(StakeAddressInfo.self, from: json) == info)
        }
        #expect(!String(decoding: try JSONEncoder().encode(known), as: UTF8.self).contains("isVoteDelegationKnown"))
    }
}
