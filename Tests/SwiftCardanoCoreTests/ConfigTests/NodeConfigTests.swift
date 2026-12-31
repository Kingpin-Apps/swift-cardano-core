import Testing
import Foundation
import CBORCodable
@testable import SwiftCardanoCore

@Suite("NodeConfig Tests")
struct NodeConfigTests {
    let filePath = try! getFilePath(
        forResource: nodeConfigJSONFilePath.forResource,
        ofType: nodeConfigJSONFilePath.ofType,
        inDirectory: nodeConfigJSONFilePath.inDirectory
    )
    
    @Test func testInit() async throws {
        _ = try NodeConfig.load(from: filePath!)
    }

    /// Recent cardano-node releases drop fields such as `EnableP2P`, and the set
    /// of tracing flags shifts between versions. Decoding must tolerate a config
    /// that only carries the genesis-file references.
    @Test func testForgivingDecodeWithMissingFields() async throws {
        let json = """
        {
            "AlonzoGenesisFile": "alonzo-genesis.json",
            "ByronGenesisFile": "byron-genesis.json",
            "ConwayGenesisFile": "conway-genesis.json",
            "ShelleyGenesisFile": "shelley-genesis.json",
            "Protocol": "Cardano",
            "SomeFieldAddedInAFutureRelease": true
        }
        """
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("nodeConfig-minimal-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }
        try json.write(to: tempURL, atomically: true, encoding: .utf8)

        let config = try NodeConfig.load(from: tempURL.path)
        #expect(config.shelleyGenesisFile == "shelley-genesis.json")
        #expect(config.byronGenesisFile == "byron-genesis.json")
        #expect(config.enableP2P == nil)
        #expect(config.traceForge == nil)
    }

    @Test func testDecodeWithEmptyLoggingOptions() async throws {
        // The current preview/preprod node configs ship `"options": {}` — the
        // legacy iohk-monitoring `mapBackends`/`mapSubtrace` fields are absent.
        // Decoding must tolerate that (regression: it threw keyNotFound).
        let json = """
        {
            "AlonzoGenesisFile": "alonzo-genesis.json",
            "ByronGenesisFile": "byron-genesis.json",
            "ConwayGenesisFile": "conway-genesis.json",
            "ShelleyGenesisFile": "shelley-genesis.json",
            "Protocol": "Cardano",
            "options": {}
        }
        """
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("nodeConfig-empty-options-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }
        try json.write(to: tempURL, atomically: true, encoding: .utf8)

        let config = try NodeConfig.load(from: tempURL.path)
        #expect(config.shelleyGenesisFile == "shelley-genesis.json")
        #expect(config.options != nil)
        #expect(config.options?.mapBackends == nil)
        #expect(config.options?.mapSubtrace == nil)
    }

    @Test func testSaveLoad() async throws {
        let tempDirURL = FileManager.default.temporaryDirectory
        let tempFileURL = tempDirURL.appendingPathComponent(UUID().uuidString + "-nodeConfig.json")
        
        defer {
            try? FileManager.default.removeItem(at: tempFileURL)
        }
        
        let genesis = try NodeConfig.load(from: filePath!)
        
        try genesis.save(to: tempFileURL.path)
        let loadedGenesis = try NodeConfig.load(from: tempFileURL.path)
        
        #expect(genesis == loadedGenesis)
    }

    // MARK: The enveloped layout

    func networkPath(_ network: String, _ file: String) throws -> String {
        try #require(try getFilePath(forResource: file, ofType: "json", inDirectory: "data/config/\(network)"))
    }

    func decode(_ json: String) throws -> NodeConfig {
        try JSONDecoder().decode(NodeConfig.self, from: Data(json.utf8))
    }

    static let genesisFiles = """
        "AlonzoGenesisFile": "a.json", "ByronGenesisFile": "b.json",
        "ConwayGenesisFile": "c.json", "ShelleyGenesisFile": "s.json"
        """

    /// The configs cardano-node 11.2.4 ships.
    @Test("A shipped enveloped config matches the flat one", arguments: ["mainnet", "preprod", "preview"])
    func shippedEnvelopedConfig(_ network: String) throws {
        let flat = try NodeConfig.load(from: try networkPath(network, "config"))
        let enveloped = try NodeConfig.load(from: try networkPath(network, "config-v2"))

        #expect(enveloped.alonzoGenesisFile == flat.alonzoGenesisFile)
        #expect(enveloped.byronGenesisFile == flat.byronGenesisFile)
        #expect(enveloped.conwayGenesisFile == flat.conwayGenesisFile)
        #expect(enveloped.shelleyGenesisFile == flat.shelleyGenesisFile)
        #expect(enveloped.byronGenesisHash == flat.byronGenesisHash)
        #expect(enveloped.shelleyGenesisHash == flat.shelleyGenesisHash)
        #expect(enveloped.requiresNetworkMagic == flat.requiresNetworkMagic)
        #expect(enveloped.minNodeVersion == "11.2.0")
        #expect(enveloped._protocol == nil)
    }

    @Test("Preview's test hard forks are read from the Testing section")
    func envelopedTestingSection() throws {
        let config = try NodeConfig.load(from: try networkPath("preview", "config-v2"))
        #expect(config.experimentalHardForksEnabled == false)
        #expect(config.testShelleyHardForkAtEpoch == 0)
        #expect(config.testAlonzoHardForkAtEpoch == 0)
        #expect(config.testConwayHardForkAtEpoch == nil)
    }

    @Test("Genesis parameters load through an enveloped config")
    func envelopedGenesisParameters() throws {
        let parameters = try GenesisParameters(nodeConfigFilePath: try networkPath("mainnet", "config-v2"))
        #expect(parameters.shelleyGenesis?.networkMagic == 764_824_073)
    }

    @Test("Renamed peer targets and the older section names are read")
    func envelopedRenames() throws {
        let config = try decode("""
        { "Version": 5, "Configuration": {
            "ProtocolConfig": { \(Self.genesisFiles) },
            "Network": { "PeerSharing": true, "DeadlineTargetNumberOfActivePeers": 20,
                         "TargetNumberOfActivePeers": 1, "TargetNumberOfKnownPeers": 150 } } }
        """)
        #expect(config.shelleyGenesisFile == "s.json")
        #expect(config.peerSharing == true)
        #expect(config.targetNumberOfActivePeers == 20)
        #expect(config.targetNumberOfKnownPeers == 150)
    }

    @Test("A key in its section wins over one beside it")
    func envelopedPrecedence() throws {
        let config = try decode("""
        { "Version": 2, "PeerSharing": false, "ShelleyGenesisFile": "root.json", "Configuration": {
            "ShelleyGenesisFile": "beside.json", "Protocol": { \(Self.genesisFiles) } } }
        """)
        #expect(config.shelleyGenesisFile == "s.json")
        #expect(config.peerSharing == false)
    }

    @Test("An enveloped config survives a save and load")
    func envelopedSaveLoad() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let config = try NodeConfig.load(from: try networkPath("preview", "config-v2"))
        try config.save(to: url.path)
        #expect(try NodeConfig.load(from: url.path) == config)
    }

    @Test("A missing genesis file is named in the error, in both layouts", arguments: [
        #"{ "Protocol": "Cardano" }"#,
        #"{ "Version": 2, "Configuration": { "Protocol": {} } }"#,
    ])
    func missingGenesisFile(_ json: String) throws {
        let error = try #require(throws: DecodingError.self) { try decode(json) }
        guard case .keyNotFound(let key, _) = error else {
            Issue.record("Expected keyNotFound, got \(error)")
            return
        }
        #expect(key.stringValue == "AlonzoGenesisFile")
    }
}
