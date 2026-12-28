import CBORCodable
import Foundation
import OrderedCollections
import Testing

@testable import SwiftCardanoCore

// What the audits of swift-cardano-network and swift-cardano-chain needed from core.

/// `primitive` with every array written with an indefinite length.
private func indefinite(_ primitive: Primitive) -> Primitive {
    switch primitive {
    case .list(let items): return .indefiniteList(IndefiniteList(items.map(indefinite)))
    case .indefiniteList(let items): return .indefiniteList(IndefiniteList(items.getAll().map(indefinite)))
    case .cborTag(let tag) where tag.tag == 258:
        return .cborTag(CBORTag(tag: tag.tag, value: indefinite(tag.value)))
    case .orderedDict(let map), .indefiniteDictionary(let map):
        var copy = OrderedDictionary<Primitive, Primitive>()
        for (key, value) in map { copy[indefinite(key)] = indefinite(value) }
        return .indefiniteDictionary(copy)
    case .dict(let map):
        var copy = OrderedDictionary<Primitive, Primitive>()
        for (key, value) in map { copy[indefinite(key)] = indefinite(value) }
        return .indefiniteDictionary(copy)
    default: return primitive
    }
}

@Suite struct IndefiniteGovernanceRecordTests {
    private static let key = VerificationKeyHash(payload: Data(repeating: 1, count: 28))
    private static let script = ScriptHash(payload: Data(repeating: 2, count: 28))
    private static let id = GovActionID(
        transactionID: TransactionId(payload: Data(repeating: 3, count: 32)), govActionIndex: 1)

    private static func anchor() throws -> Anchor {
        Anchor(
            anchorUrl: try Url("https://example.com"),
            anchorDataHash: AnchorDataHash(payload: Data(repeating: 4, count: 32)))
    }

    @Test("Every governance action reads with either array length")
    func actions() throws {
        let half = Primitive.cborTag(CBORTag(tag: 30, value: .list([.uint(1), .uint(2)])))
        let cold = Primitive.list([.uint(0), .bytes(Self.key.payload)])
        let id = try Self.id.toPrimitive()
        let anchor = try Self.anchor().toPrimitive()
        let account = Data([0xe0]) + Self.key.payload
        let forms: [Primitive] = [
            .list([.uint(0), id, .orderedDict([.uint(0): .uint(44)]), .null]),
            .list([.uint(1), id, .list([.uint(11), .uint(0)])]),
            .list([.uint(2), .orderedDict([.bytes(account): .uint(5)]), .null]),
            .list([.uint(3), id]),
            .list([
                .uint(4), id, .cborTag(CBORTag(tag: 258, value: .list([cold]))),
                .orderedDict([cold: .uint(700)]), half,
            ]),
            .list([.uint(5), id, .list([anchor, .null])]),
            .list([.uint(6)]),
        ]
        for form in forms {
            let definite = try GovAction(from: form)
            #expect(try GovAction(from: indefinite(form)) == definite)

            let proposal = Primitive.list([.uint(1), .bytes(account), form, anchor])
            #expect(try ProposalProcedure(from: indefinite(proposal)) == ProposalProcedure(from: proposal))
        }
        // The element counts are still checked.
        #expect(throws: CardanoCoreError.self) {
            try GovAction(from: .indefiniteList(IndefiniteList([.uint(6), .uint(0)])))
        }
        #expect(throws: CardanoCoreError.self) {
            try ProtocolVersion(from: .indefiniteList(IndefiniteList([.uint(6)])))
        }
    }

    @Test("Voters and votes read with either array length")
    func votes() throws {
        for voter in [
            VoterType.constitutionalCommitteeHotKeyhash(Self.key), .constitutionalCommitteeHotScriptHash(Self.script),
            .drepKeyhash(Self.key), .drepScriptHash(Self.script), .stakePoolKeyhash(Self.key),
        ] {
            #expect(try Voter(from: indefinite(voter.toPrimitive())) == Voter(credential: voter))
        }
        let anchor = try Self.anchor()
        let vote = Primitive.list([.uint(1), try anchor.toPrimitive()])
        #expect(try VotingProcedure(from: indefinite(vote)) == VotingProcedure(vote: .yes, anchor: anchor))
    }

    @Test("A transaction whose proposal has an indefinite length decodes and keeps its id")
    func transaction() throws {
        let hex = "84a400d9010281825820b8b97ec99e37885f301fb34cd2bf3a04f31f7b603272f59bdae9ac1944467fad000181825839008cfb3d8164aa51874e2e2ffc52a2625e70e8aa5d3e0eb5aec427901d698f710b2858f49f48fce8cbe13ff6ef15ee10d985abf06d0bfcc6de1a7732d3c3021a0002c03d14d90102819f1a3b9aca00581de0698f710b2858f49f48fce8cbe13ff6ef15ee10d985abf06d0bfcc6de8106826968747470733a2f2f615820ff1d057de43f4f58adda2a31db958d3a8caf6982f44175116deb5cfa5b854912ffa0f5f6"
        let bytes = Data(hex: hex)
        let tx = try Transaction.fromCBOR(data: bytes)
        #expect(tx.transactionBody.proposalProcedures?.count == 1)
        #expect(tx.id?.payload.toHex == "cc770d72aa0dd53cf6b0947450f7b491cd6dc740d388765b148d594237d6aa44")
        #expect(try tx.toCBORData() == bytes)
    }
}

@Suite struct UnknownCostModelTests {
    private static let fixture = DecodeCrashGroupCParameterTests()

    @Test("Cost models of unknown languages are kept, compared and written back")
    func n2c() throws {
        let known: OrderedDictionary<Primitive, Primitive> = [.uint(0): .list([.uint(1), .int(-2)])]
        var more = known
        more[.uint(3)] = .list((7000..<7030).map { .uint(UInt64($0)) })
        more[.uint(200)] = .list([])
        let plain = try ProtocolParameters(from: Self.fixture.n2c(setting: 15, to: .orderedDict(known)))
        let params = try ProtocolParameters(from: Self.fixture.n2c(setting: 15, to: .orderedDict(more)))

        #expect(params.costModels.otherLanguages == [3: Array(7000..<7030), 200: []])
        #expect(plain.costModels.otherLanguages.isEmpty)
        #expect(params != plain)
        let again = try ProtocolParameters.fromCBOR(data: params.toCBORData())
        #expect(again.costModels == params.costModels)

        let json = try JSONEncoder().encode(params.costModels)
        #expect(String(decoding: json, as: UTF8.self).contains("\"Unknown\""))
        #expect(try JSONDecoder().decode(ProtocolParametersCostModels.self, from: json) == params.costModels)
        #expect(!String(decoding: try JSONEncoder().encode(plain.costModels), as: UTF8.self).contains("Unknown"))
    }

    @Test("JSON that names a known or impossible language as unknown is refused")
    func json() throws {
        for name in ["2", "256", "x", "-1"] {
            let json = Data(#"{"PlutusV1":[],"PlutusV2":[],"PlutusV3":[],"Unknown":{"\#(name)":[1]}}"#.utf8)
            #expect(throws: (any Error).self) {
                try JSONDecoder().decode(ProtocolParametersCostModels.self, from: json)
            }
        }
    }
}
