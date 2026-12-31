import Foundation

/// A cardano-node configuration file (`config.json`), with the keys the node reads.
///
/// Reads both the flat layout and the enveloped one that cardano-node 11.2 ships.
public struct NodeConfig: JSONLoadable {
    /// The path to the Alonzo genesis file, `AlonzoGenesisFile`.
    public let alonzoGenesisFile: String
    /// The hash of the Alonzo genesis file, `AlonzoGenesisHash`.
    public let alonzoGenesisHash: String?
    /// The path to the Byron genesis file, `ByronGenesisFile`.
    public let byronGenesisFile: String
    /// The hash of the Byron genesis file, `ByronGenesisHash`.
    public let byronGenesisHash: String?
    /// The path to the Conway genesis file, `ConwayGenesisFile`.
    public let conwayGenesisFile: String
    /// The hash of the Conway genesis file, `ConwayGenesisHash`.
    public let conwayGenesisHash: String?
    /// Whether peer-to-peer networking is enabled, `EnableP2P`.
    public let enableP2P: Bool?
    /// The Byron protocol version the node supports: `Word8` for the alt
    /// version, `Word16` for the major and minor (cardano-node
    /// `NodeByronProtocolConfiguration`).
    public let lastKnownBlockVersionAlt: UInt8?
    /// The Byron protocol major version, `LastKnownBlockVersion-Major`.
    public let lastKnownBlockVersionMajor: UInt16?
    /// The Byron protocol minor version, `LastKnownBlockVersion-Minor`.
    public let lastKnownBlockVersionMinor: UInt16?
    /// A legacy field the node no longer reads; it was a `Natural`.
    public let maxKnownMajorProtocolVersion: UInt64?
    /// The lowest node version this config is for, `MinNodeVersion`.
    public let minNodeVersion: String?
    /// Whether peer sharing is enabled, `PeerSharing`.
    public let peerSharing: Bool?
    /// The consensus protocol, `Protocol`.
    public let _protocol: String?
    /// The `RequiresNetworkMagic` setting, as the file writes it.
    public let requiresNetworkMagic: String?
    /// The path to the Shelley genesis file, `ShelleyGenesisFile`.
    public let shelleyGenesisFile: String
    /// The hash of the Shelley genesis file, `ShelleyGenesisHash`.
    public let shelleyGenesisHash: String?
    /// The target number of active peers, `TargetNumberOfActivePeers`.
    public let targetNumberOfActivePeers: Int?
    /// The target number of established peers, `TargetNumberOfEstablishedPeers`.
    public let targetNumberOfEstablishedPeers: Int?
    /// The target number of known peers, `TargetNumberOfKnownPeers`.
    public let targetNumberOfKnownPeers: Int?
    /// The target number of root peers, `TargetNumberOfRootPeers`.
    public let targetNumberOfRootPeers: Int?

    /// Whether hard forks to unreleased eras are enabled.
    public let experimentalHardForksEnabled: Bool?
    /// The epoch of the test hard fork to Shelley, `TestShelleyHardForkAtEpoch`.
    ///
    /// Each test hard-fork epoch is an `EpochNo`, a `Word64`.
    public let testShelleyHardForkAtEpoch: EpochNumber?
    /// The epoch of the test hard fork to Allegra, `TestAllegraHardForkAtEpoch`.
    public let testAllegraHardForkAtEpoch: EpochNumber?
    /// The epoch of the test hard fork to Mary, `TestMaryHardForkAtEpoch`.
    public let testMaryHardForkAtEpoch: EpochNumber?
    /// The epoch of the test hard fork to Alonzo, `TestAlonzoHardForkAtEpoch`.
    public let testAlonzoHardForkAtEpoch: EpochNumber?
    /// The epoch of the test hard fork to Babbage, `TestBabbageHardForkAtEpoch`.
    public let testBabbageHardForkAtEpoch: EpochNumber?
    /// The epoch of the test hard fork to Conway, `TestConwayHardForkAtEpoch`.
    public let testConwayHardForkAtEpoch: EpochNumber?
    /// The epoch of the test hard fork to Dijkstra, `TestDijkstraHardForkAtEpoch`.
    public let testDijkstraHardForkAtEpoch: EpochNumber?
    /// The protocol version of the test hard fork to Shelley, `TestShelleyHardForkAtVersion`.
    ///
    /// Each test hard-fork protocol version is a `Word`.
    public let testShelleyHardForkAtVersion: UInt64?
    /// The protocol version of the test hard fork to Allegra, `TestAllegraHardForkAtVersion`.
    public let testAllegraHardForkAtVersion: UInt64?
    /// The protocol version of the test hard fork to Mary, `TestMaryHardForkAtVersion`.
    public let testMaryHardForkAtVersion: UInt64?
    /// The protocol version of the test hard fork to Alonzo, `TestAlonzoHardForkAtVersion`.
    public let testAlonzoHardForkAtVersion: UInt64?
    /// The protocol version of the test hard fork to Babbage, `TestBabbageHardForkAtVersion`.
    public let testBabbageHardForkAtVersion: UInt64?
    /// The protocol version of the test hard fork to Conway, `TestConwayHardForkAtVersion`.
    public let testConwayHardForkAtVersion: UInt64?
    /// The protocol version of the test hard fork to Dijkstra, `TestDijkstraHardForkAtVersion`.
    public let testDijkstraHardForkAtVersion: UInt64?
    
    // Tracing configurations
    /// Whether the `TraceAcceptPolicy` tracer is on.
    public let traceAcceptPolicy: Bool?
    /// Whether the `TraceBlockFetchClient` tracer is on.
    public let traceBlockFetchClient: Bool?
    /// Whether the `TraceBlockFetchDecisions` tracer is on.
    public let traceBlockFetchDecisions: Bool?
    /// Whether the `TraceBlockFetchProtocol` tracer is on.
    public let traceBlockFetchProtocol: Bool?
    /// Whether the `TraceBlockFetchProtocolSerialised` tracer is on.
    public let traceBlockFetchProtocolSerialised: Bool?
    /// Whether the `TraceBlockFetchServer` tracer is on.
    public let traceBlockFetchServer: Bool?
    /// Whether the `TraceChainDb` tracer is on.
    public let traceChainDb: Bool?
    /// Whether the `TraceChainSyncBlockServer` tracer is on.
    public let traceChainSyncBlockServer: Bool?
    /// Whether the `TraceChainSyncClient` tracer is on.
    public let traceChainSyncClient: Bool?
    /// Whether the `TraceChainSyncHeaderServer` tracer is on.
    public let traceChainSyncHeaderServer: Bool?
    /// Whether the `TraceChainSyncProtocol` tracer is on.
    public let traceChainSyncProtocol: Bool?
    /// Whether the `TraceConnectionManager` tracer is on.
    public let traceConnectionManager: Bool?
    /// Whether the `TraceDNSResolver` tracer is on.
    public let traceDNSResolver: Bool?
    /// Whether the `TraceDNSSubscription` tracer is on.
    public let traceDNSSubscription: Bool?
    /// Whether the `TraceDiffusionInitialization` tracer is on.
    public let traceDiffusionInitialization: Bool?
    /// Whether the `TraceErrorPolicy` tracer is on.
    public let traceErrorPolicy: Bool?
    /// Whether the `TraceForge` tracer is on.
    public let traceForge: Bool?
    /// Whether the `TraceHandshake` tracer is on.
    public let traceHandshake: Bool?
    /// Whether the `TraceInboundGovernor` tracer is on.
    public let traceInboundGovernor: Bool?
    /// Whether the `TraceIpSubscription` tracer is on.
    public let traceIpSubscription: Bool?
    /// Whether the `TraceLedgerPeers` tracer is on.
    public let traceLedgerPeers: Bool?
    /// Whether the `TraceLocalChainSyncProtocol` tracer is on.
    public let traceLocalChainSyncProtocol: Bool?
    /// Whether the `TraceLocalConnectionManager` tracer is on.
    public let traceLocalConnectionManager: Bool?
    /// Whether the `TraceLocalErrorPolicy` tracer is on.
    public let traceLocalErrorPolicy: Bool?
    /// Whether the `TraceLocalHandshake` tracer is on.
    public let traceLocalHandshake: Bool?
    /// Whether the `TraceLocalRootPeers` tracer is on.
    public let traceLocalRootPeers: Bool?
    /// Whether the `TraceLocalTxSubmissionProtocol` tracer is on.
    public let traceLocalTxSubmissionProtocol: Bool?
    /// Whether the `TraceLocalTxSubmissionServer` tracer is on.
    public let traceLocalTxSubmissionServer: Bool?
    /// Whether the `TraceMempool` tracer is on.
    public let traceMempool: Bool?
    /// Whether the `TraceMux` tracer is on.
    public let traceMux: Bool?
    /// Whether the `TracePeerSelection` tracer is on.
    public let tracePeerSelection: Bool?
    /// Whether the `TracePeerSelectionActions` tracer is on.
    public let tracePeerSelectionActions: Bool?
    /// Whether the `TracePublicRootPeers` tracer is on.
    public let tracePublicRootPeers: Bool?
    /// Whether the `TraceServer` tracer is on.
    public let traceServer: Bool?
    /// Whether the `TraceTxInbound` tracer is on.
    public let traceTxInbound: Bool?
    /// Whether the `TraceTxOutbound` tracer is on.
    public let traceTxOutbound: Bool?
    /// Whether the `TraceTxSubmissionProtocol` tracer is on.
    public let traceTxSubmissionProtocol: Bool?
    /// The tracing verbosity, `TracingVerbosity`.
    public let tracingVerbosity: String?
    /// Whether log metrics are on, `TurnOnLogMetrics`.
    public let turnOnLogMetrics: Bool?
    /// Whether logging is on, `TurnOnLogging`.
    public let turnOnLogging: Bool?
    
    /// The legacy logging `defaultBackends`.
    public let defaultBackends: [String]?
    /// The legacy logging `defaultScribes`: each a scribe kind and name.
    public let defaultScribes: [[String]]?
    /// The legacy logging `hasEKG` port.
    public let hasEKG: Int?
    /// The legacy logging `hasPrometheus` host and port.
    public let hasPrometheus: PrometheusConfig?
    /// The legacy logging `minSeverity`.
    public let minSeverity: String?
    /// The legacy logging `options` block.
    public let options: Options?
    /// The legacy logging `rotation` settings.
    public let rotation: Rotation?
    /// The legacy logging `setupBackends`.
    public let setupBackends: [String]?
    /// The legacy logging `setupScribes`.
    public let setupScribes: [SetupScribe]?
    
    private enum CodingKeys: String, CodingKey {
        case alonzoGenesisFile = "AlonzoGenesisFile"
        case alonzoGenesisHash = "AlonzoGenesisHash"
        case byronGenesisFile = "ByronGenesisFile"
        case byronGenesisHash = "ByronGenesisHash"
        case conwayGenesisFile = "ConwayGenesisFile"
        case conwayGenesisHash = "ConwayGenesisHash"
        case enableP2P = "EnableP2P"
        case lastKnownBlockVersionAlt = "LastKnownBlockVersion-Alt"
        case lastKnownBlockVersionMajor = "LastKnownBlockVersion-Major"
        case lastKnownBlockVersionMinor = "LastKnownBlockVersion-Minor"
        case maxKnownMajorProtocolVersion = "MaxKnownMajorProtocolVersion"
        case minNodeVersion = "MinNodeVersion"
        case peerSharing = "PeerSharing"
        case _protocol = "Protocol"
        case requiresNetworkMagic = "RequiresNetworkMagic"
        case shelleyGenesisFile = "ShelleyGenesisFile"
        case shelleyGenesisHash = "ShelleyGenesisHash"
        case targetNumberOfActivePeers = "TargetNumberOfActivePeers"
        case targetNumberOfEstablishedPeers = "TargetNumberOfEstablishedPeers"
        case targetNumberOfKnownPeers = "TargetNumberOfKnownPeers"
        case targetNumberOfRootPeers = "TargetNumberOfRootPeers"
        case experimentalHardForksEnabled = "ExperimentalHardForksEnabled"
        case testShelleyHardForkAtEpoch = "TestShelleyHardForkAtEpoch"
        case testAllegraHardForkAtEpoch = "TestAllegraHardForkAtEpoch"
        case testMaryHardForkAtEpoch = "TestMaryHardForkAtEpoch"
        case testAlonzoHardForkAtEpoch = "TestAlonzoHardForkAtEpoch"
        case testBabbageHardForkAtEpoch = "TestBabbageHardForkAtEpoch"
        case testConwayHardForkAtEpoch = "TestConwayHardForkAtEpoch"
        case testDijkstraHardForkAtEpoch = "TestDijkstraHardForkAtEpoch"
        case testShelleyHardForkAtVersion = "TestShelleyHardForkAtVersion"
        case testAllegraHardForkAtVersion = "TestAllegraHardForkAtVersion"
        case testMaryHardForkAtVersion = "TestMaryHardForkAtVersion"
        case testAlonzoHardForkAtVersion = "TestAlonzoHardForkAtVersion"
        case testBabbageHardForkAtVersion = "TestBabbageHardForkAtVersion"
        case testConwayHardForkAtVersion = "TestConwayHardForkAtVersion"
        case testDijkstraHardForkAtVersion = "TestDijkstraHardForkAtVersion"
        case traceAcceptPolicy = "TraceAcceptPolicy"
        case traceBlockFetchClient = "TraceBlockFetchClient"
        case traceBlockFetchDecisions = "TraceBlockFetchDecisions"
        case traceBlockFetchProtocol = "TraceBlockFetchProtocol"
        case traceBlockFetchProtocolSerialised = "TraceBlockFetchProtocolSerialised"
        case traceBlockFetchServer = "TraceBlockFetchServer"
        case traceChainDb = "TraceChainDb"
        case traceChainSyncBlockServer = "TraceChainSyncBlockServer"
        case traceChainSyncClient = "TraceChainSyncClient"
        case traceChainSyncHeaderServer = "TraceChainSyncHeaderServer"
        case traceChainSyncProtocol = "TraceChainSyncProtocol"
        case traceConnectionManager = "TraceConnectionManager"
        case traceDNSResolver = "TraceDNSResolver"
        case traceDNSSubscription = "TraceDNSSubscription"
        case traceDiffusionInitialization = "TraceDiffusionInitialization"
        case traceErrorPolicy = "TraceErrorPolicy"
        case traceForge = "TraceForge"
        case traceHandshake = "TraceHandshake"
        case traceInboundGovernor = "TraceInboundGovernor"
        case traceIpSubscription = "TraceIpSubscription"
        case traceLedgerPeers = "TraceLedgerPeers"
        case traceLocalChainSyncProtocol = "TraceLocalChainSyncProtocol"
        case traceLocalConnectionManager = "TraceLocalConnectionManager"
        case traceLocalErrorPolicy = "TraceLocalErrorPolicy"
        case traceLocalHandshake = "TraceLocalHandshake"
        case traceLocalRootPeers = "TraceLocalRootPeers"
        case traceLocalTxSubmissionProtocol = "TraceLocalTxSubmissionProtocol"
        case traceLocalTxSubmissionServer = "TraceLocalTxSubmissionServer"
        case traceMempool = "TraceMempool"
        case traceMux = "TraceMux"
        case tracePeerSelection = "TracePeerSelection"
        case tracePeerSelectionActions = "TracePeerSelectionActions"
        case tracePublicRootPeers = "TracePublicRootPeers"
        case traceServer = "TraceServer"
        case traceTxInbound = "TraceTxInbound"
        case traceTxOutbound = "TraceTxOutbound"
        case traceTxSubmissionProtocol = "TraceTxSubmissionProtocol"
        case tracingVerbosity = "TracingVerbosity"
        case turnOnLogMetrics = "TurnOnLogMetrics"
        case turnOnLogging = "TurnOnLogging"
        case defaultBackends, defaultScribes, hasEKG, hasPrometheus, minSeverity
        case options, rotation, setupBackends, setupScribes
    }

    /// Decodes either layout of a node config: the flat one, with every key at
    /// the top level, or the enveloped one (`Version` 2 and later), with the
    /// keys grouped in sections under `Configuration`.
    ///
    /// Encoding always writes the flat layout.
    public init(from decoder: Decoder) throws {
        let fields = try Fields(from: decoder)
        alonzoGenesisFile = try fields.decode(String.self, .alonzoGenesisFile)
        alonzoGenesisHash = try fields.decodeIfPresent(String.self, .alonzoGenesisHash)
        byronGenesisFile = try fields.decode(String.self, .byronGenesisFile)
        byronGenesisHash = try fields.decodeIfPresent(String.self, .byronGenesisHash)
        conwayGenesisFile = try fields.decode(String.self, .conwayGenesisFile)
        conwayGenesisHash = try fields.decodeIfPresent(String.self, .conwayGenesisHash)
        enableP2P = try fields.decodeIfPresent(Bool.self, .enableP2P)
        lastKnownBlockVersionAlt = try fields.decodeIfPresent(UInt8.self, .lastKnownBlockVersionAlt)
        lastKnownBlockVersionMajor = try fields.decodeIfPresent(UInt16.self, .lastKnownBlockVersionMajor)
        lastKnownBlockVersionMinor = try fields.decodeIfPresent(UInt16.self, .lastKnownBlockVersionMinor)
        maxKnownMajorProtocolVersion = try fields.decodeIfPresent(UInt64.self, .maxKnownMajorProtocolVersion)
        minNodeVersion = try fields.decodeIfPresent(String.self, .minNodeVersion)
        peerSharing = try fields.decodeIfPresent(Bool.self, .peerSharing)
        // `Protocol` names a section in an enveloped config, not the protocol.
        _protocol = fields.isEnveloped ? nil : try fields.decodeIfPresent(String.self, ._protocol)
        requiresNetworkMagic = try fields.decodeIfPresent(String.self, .requiresNetworkMagic)
        shelleyGenesisFile = try fields.decode(String.self, .shelleyGenesisFile)
        shelleyGenesisHash = try fields.decodeIfPresent(String.self, .shelleyGenesisHash)
        targetNumberOfActivePeers = try fields.decodeIfPresent(Int.self, .targetNumberOfActivePeers)
        targetNumberOfEstablishedPeers = try fields.decodeIfPresent(Int.self, .targetNumberOfEstablishedPeers)
        targetNumberOfKnownPeers = try fields.decodeIfPresent(Int.self, .targetNumberOfKnownPeers)
        targetNumberOfRootPeers = try fields.decodeIfPresent(Int.self, .targetNumberOfRootPeers)
        experimentalHardForksEnabled = try fields.decodeIfPresent(Bool.self, .experimentalHardForksEnabled)
        testShelleyHardForkAtEpoch = try fields.decodeIfPresent(EpochNumber.self, .testShelleyHardForkAtEpoch)
        testAllegraHardForkAtEpoch = try fields.decodeIfPresent(EpochNumber.self, .testAllegraHardForkAtEpoch)
        testMaryHardForkAtEpoch = try fields.decodeIfPresent(EpochNumber.self, .testMaryHardForkAtEpoch)
        testAlonzoHardForkAtEpoch = try fields.decodeIfPresent(EpochNumber.self, .testAlonzoHardForkAtEpoch)
        testBabbageHardForkAtEpoch = try fields.decodeIfPresent(EpochNumber.self, .testBabbageHardForkAtEpoch)
        testConwayHardForkAtEpoch = try fields.decodeIfPresent(EpochNumber.self, .testConwayHardForkAtEpoch)
        testDijkstraHardForkAtEpoch = try fields.decodeIfPresent(EpochNumber.self, .testDijkstraHardForkAtEpoch)
        testShelleyHardForkAtVersion = try fields.decodeIfPresent(UInt64.self, .testShelleyHardForkAtVersion)
        testAllegraHardForkAtVersion = try fields.decodeIfPresent(UInt64.self, .testAllegraHardForkAtVersion)
        testMaryHardForkAtVersion = try fields.decodeIfPresent(UInt64.self, .testMaryHardForkAtVersion)
        testAlonzoHardForkAtVersion = try fields.decodeIfPresent(UInt64.self, .testAlonzoHardForkAtVersion)
        testBabbageHardForkAtVersion = try fields.decodeIfPresent(UInt64.self, .testBabbageHardForkAtVersion)
        testConwayHardForkAtVersion = try fields.decodeIfPresent(UInt64.self, .testConwayHardForkAtVersion)
        testDijkstraHardForkAtVersion = try fields.decodeIfPresent(UInt64.self, .testDijkstraHardForkAtVersion)
        traceAcceptPolicy = try fields.decodeIfPresent(Bool.self, .traceAcceptPolicy)
        traceBlockFetchClient = try fields.decodeIfPresent(Bool.self, .traceBlockFetchClient)
        traceBlockFetchDecisions = try fields.decodeIfPresent(Bool.self, .traceBlockFetchDecisions)
        traceBlockFetchProtocol = try fields.decodeIfPresent(Bool.self, .traceBlockFetchProtocol)
        traceBlockFetchProtocolSerialised = try fields.decodeIfPresent(Bool.self, .traceBlockFetchProtocolSerialised)
        traceBlockFetchServer = try fields.decodeIfPresent(Bool.self, .traceBlockFetchServer)
        traceChainDb = try fields.decodeIfPresent(Bool.self, .traceChainDb)
        traceChainSyncBlockServer = try fields.decodeIfPresent(Bool.self, .traceChainSyncBlockServer)
        traceChainSyncClient = try fields.decodeIfPresent(Bool.self, .traceChainSyncClient)
        traceChainSyncHeaderServer = try fields.decodeIfPresent(Bool.self, .traceChainSyncHeaderServer)
        traceChainSyncProtocol = try fields.decodeIfPresent(Bool.self, .traceChainSyncProtocol)
        traceConnectionManager = try fields.decodeIfPresent(Bool.self, .traceConnectionManager)
        traceDNSResolver = try fields.decodeIfPresent(Bool.self, .traceDNSResolver)
        traceDNSSubscription = try fields.decodeIfPresent(Bool.self, .traceDNSSubscription)
        traceDiffusionInitialization = try fields.decodeIfPresent(Bool.self, .traceDiffusionInitialization)
        traceErrorPolicy = try fields.decodeIfPresent(Bool.self, .traceErrorPolicy)
        traceForge = try fields.decodeIfPresent(Bool.self, .traceForge)
        traceHandshake = try fields.decodeIfPresent(Bool.self, .traceHandshake)
        traceInboundGovernor = try fields.decodeIfPresent(Bool.self, .traceInboundGovernor)
        traceIpSubscription = try fields.decodeIfPresent(Bool.self, .traceIpSubscription)
        traceLedgerPeers = try fields.decodeIfPresent(Bool.self, .traceLedgerPeers)
        traceLocalChainSyncProtocol = try fields.decodeIfPresent(Bool.self, .traceLocalChainSyncProtocol)
        traceLocalConnectionManager = try fields.decodeIfPresent(Bool.self, .traceLocalConnectionManager)
        traceLocalErrorPolicy = try fields.decodeIfPresent(Bool.self, .traceLocalErrorPolicy)
        traceLocalHandshake = try fields.decodeIfPresent(Bool.self, .traceLocalHandshake)
        traceLocalRootPeers = try fields.decodeIfPresent(Bool.self, .traceLocalRootPeers)
        traceLocalTxSubmissionProtocol = try fields.decodeIfPresent(Bool.self, .traceLocalTxSubmissionProtocol)
        traceLocalTxSubmissionServer = try fields.decodeIfPresent(Bool.self, .traceLocalTxSubmissionServer)
        traceMempool = try fields.decodeIfPresent(Bool.self, .traceMempool)
        traceMux = try fields.decodeIfPresent(Bool.self, .traceMux)
        tracePeerSelection = try fields.decodeIfPresent(Bool.self, .tracePeerSelection)
        tracePeerSelectionActions = try fields.decodeIfPresent(Bool.self, .tracePeerSelectionActions)
        tracePublicRootPeers = try fields.decodeIfPresent(Bool.self, .tracePublicRootPeers)
        traceServer = try fields.decodeIfPresent(Bool.self, .traceServer)
        traceTxInbound = try fields.decodeIfPresent(Bool.self, .traceTxInbound)
        traceTxOutbound = try fields.decodeIfPresent(Bool.self, .traceTxOutbound)
        traceTxSubmissionProtocol = try fields.decodeIfPresent(Bool.self, .traceTxSubmissionProtocol)
        tracingVerbosity = try fields.decodeIfPresent(String.self, .tracingVerbosity)
        turnOnLogMetrics = try fields.decodeIfPresent(Bool.self, .turnOnLogMetrics)
        turnOnLogging = try fields.decodeIfPresent(Bool.self, .turnOnLogging)
        defaultBackends = try fields.decodeIfPresent([String].self, .defaultBackends)
        defaultScribes = try fields.decodeIfPresent([[String]].self, .defaultScribes)
        hasEKG = try fields.decodeIfPresent(Int.self, .hasEKG)
        hasPrometheus = try fields.decodeIfPresent(PrometheusConfig.self, .hasPrometheus)
        minSeverity = try fields.decodeIfPresent(String.self, .minSeverity)
        options = try fields.decodeIfPresent(Options.self, .options)
        rotation = try fields.decodeIfPresent(Rotation.self, .rotation)
        setupBackends = try fields.decodeIfPresent([String].self, .setupBackends)
        setupScribes = try fields.decodeIfPresent([SetupScribe].self, .setupScribes)
    }

    /// Looks a key up wherever the config's layout puts it.
    private struct Fields {
        private struct Name: CodingKey {
            let stringValue: String
            var intValue: Int? { nil }
            init(stringValue: String) { self.stringValue = stringValue }
            init?(intValue: Int) { nil }
        }

        /// The sections of an enveloped config that hold keys ``NodeConfig`` reads.
        private static let sections = [
            "Protocol", "Testing", "Network", "Consensus", "Storage", "Mempool", "LocalConnections",
        ]

        /// The names an enveloped config gives keys that the flat layout spells
        /// another way. The newer name wins when a file has both.
        private static let renamed: [String: String] = [
            "TargetNumberOfActivePeers": "DeadlineTargetNumberOfActivePeers",
            "TargetNumberOfEstablishedPeers": "DeadlineTargetNumberOfEstablishedPeers",
            "TargetNumberOfKnownPeers": "DeadlineTargetNumberOfKnownPeers",
            "TargetNumberOfRootPeers": "DeadlineTargetNumberOfRootPeers",
        ]

        /// The objects to search, the most specific first: a key inside its
        /// section wins over the same key beside the section or the envelope.
        private let objects: [KeyedDecodingContainer<Name>]
        private let codingPath: [any CodingKey]
        let isEnveloped: Bool

        init(from decoder: Decoder) throws {
            let root = try decoder.container(keyedBy: Name.self)
            codingPath = decoder.codingPath
            let envelope = Name(stringValue: "Configuration")
            isEnveloped = root.contains(envelope)
            guard isEnveloped else {
                objects = [root]
                return
            }
            let configuration = try root.nestedContainer(keyedBy: Name.self, forKey: envelope)
            // Early enveloped files spelled the sections `ProtocolConfig` and so on.
            let sections = try Self.sections
                .flatMap { [Name(stringValue: $0), Name(stringValue: $0 + "Config")] }
                .filter { configuration.contains($0) }
                .map { try configuration.nestedContainer(keyedBy: Name.self, forKey: $0) }
            objects = sections + [configuration, root]
        }

        func decodeIfPresent<T: Decodable>(_ type: T.Type, _ key: CodingKeys) throws -> T? {
            let names = [Self.renamed[key.rawValue], key.rawValue].compactMap { $0 }
            for object in objects {
                for name in names.map(Name.init(stringValue:)) {
                    if let value = try object.decodeIfPresent(type, forKey: name) { return value }
                }
            }
            return nil
        }

        func decode<T: Decodable>(_ type: T.Type, _ key: CodingKeys) throws -> T {
            guard let value = try decodeIfPresent(type, key) else {
                throw DecodingError.keyNotFound(key, .init(
                    codingPath: codingPath,
                    debugDescription: "The node config has no \(key.rawValue)."
                ))
            }
            return value
        }
    }
}

/// The legacy logging `hasPrometheus` value, a JSON array of host and port.
public struct PrometheusConfig: Codable, Equatable, Hashable, Sendable {
    /// The host the Prometheus endpoint listens on.
    public let host: String
    /// The port the Prometheus endpoint listens on.
    public let port: Int
    
    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        host = try container.decode(String.self)
        port = try container.decode(Int.self)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(host)
        try container.encode(port)
    }
}

/// The legacy logging `options` block of a node config.
public struct Options: Codable, Equatable, Hashable, Sendable {
    // Optional: a node config's logging `options` block is frequently empty
    // (`"options": {}`) — e.g. the current preview/preprod configs — and these
    // legacy iohk-monitoring fields are irrelevant to everything we read from a
    // node config (genesis file paths, etc.). Requiring them made `NodeConfig.load`
    // (and `GenesisParameters(nodeConfigFilePath:)`) throw `keyNotFound`.
    /// The `mapBackends` option: backends by trace name.
    public let mapBackends: [String: [String]]?
    /// The `mapSubtrace` option: subtrace settings by trace name.
    public let mapSubtrace: [String: SubtraceConfig]?

    private enum CodingKeys: String, CodingKey {
        case mapBackends, mapSubtrace
    }
}

/// One entry of the logging `mapSubtrace` option.
public struct SubtraceConfig: Codable, Equatable, Hashable, Sendable {
    /// The `subtrace` setting.
    public let subtrace: String
}

/// iohk-monitoring's `RotationParameters`: `Word64` for the byte limit,
/// `Word` for the others.
public struct Rotation: Codable, Equatable, Hashable, Sendable {
    /// The number of rotated log files to keep, `rpKeepFilesNum`.
    public let rpKeepFilesNum: UInt64
    /// The size at which a log file is rotated, in bytes, `rpLogLimitBytes`.
    public let rpLogLimitBytes: UInt64
    /// The age at which a log file is rotated, in hours, `rpMaxAgeHours`.
    public let rpMaxAgeHours: UInt64
}

/// One entry of the legacy logging `setupScribes`.
public struct SetupScribe: Codable, Equatable, Hashable, Sendable {
    /// The scribe's output format, `scFormat`.
    public let scFormat: String
    /// The scribe's kind, `scKind`.
    public let scKind: String
    /// The scribe's name, `scName`.
    public let scName: String
    /// The scribe's rotation setting, `scRotation`.
    public let scRotation: String?
} 
