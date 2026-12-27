import Foundation
import CBORCodable
import OrderedCollections
import SwiftNaCl

/// A key witness: a verification key and its signature over the transaction id, written as `[vkey, signature]`.
public struct VerificationKeyWitness: Serializable, TextEnvelopable {
    public static var TYPE: String { "TxWitness ConwayEra" }
    public static var DESCRIPTION: String { "Key Witness ShelleyEra" }

    public var _payload: Data
    public var _type: String
    public var _description: String
    
    /// The text envelope `type` field.
    public var type: String { get { return _type } }
    public var description: String { get { return _description } }
    /// The CBOR of `[vkey, signature]`, as the text envelope holds it.
    public var payload: Data { get { return _payload } }
    
    /// The verification key that made the signature.
    public var vkey: VerificationKeyType
    /// The signature bytes.
    public var signature: Data
    
    enum CodingKeys: String, CodingKey {
        case vkey
        case signature
    }
    
    public init(payload: Data, type: String?, description: String?) throws {
        self._payload = payload
        self._type = type ?? Self.TYPE
        self._description = description ?? Self.DESCRIPTION
        
        let cbor = try CBORDecoder.ledger().decode(Self.self, from: payload)
        self.vkey = cbor.vkey
        self.signature = cbor.signature
    }
    
    /// Creates a key witness, with the default text envelope `type` and `description`.
    ///
    /// - Parameters:
    ///   - vkey: The verification key that made the signature.
    ///   - signature: The signature bytes.
    public init(vkey: VerificationKeyType, signature: Data) {
        self.vkey = vkey
        self.signature = signature
        
        self._payload =  try! CBORSerialization.data(from:
                .array(
                    [
                        try! CBOREncoder().encode(vkey).toCBOR,
                        try! CBOREncoder().encode(signature).toCBOR
                    ]
                )
        )
        self._type = Self.TYPE
        self._description = Self.DESCRIPTION
    }
    
    // MARK: - TextEnvelopable

    /// Reads a witness file: the bare `[vkey, signature]` this type and
    /// current cardano-cli versions write, or the `[0, [vkey, signature]]`
    /// older cardano-cli versions wrote, where `0` marks a key witness and
    /// `1` a Byron bootstrap witness.
    public static func fromEnvelopeCBOR(_ data: Data, type: String) throws -> VerificationKeyWitness {
        let primitive = try Primitive.fromCBOR(data: data)
        guard let elements = primitive.arrayElements, elements.count == 2,
              case let .uint(tag) = elements[0] else {
            return try VerificationKeyWitness(from: primitive)
        }
        guard tag == 0 else {
            throw CardanoCoreError.deserializeError(
                "Witness file holds witness kind \(tag), not a key witness (kind 0)")
        }
        return try VerificationKeyWitness(from: elements[1])
    }

    /// Returns the witness as a text envelope, with `cborHex` the
    /// `[vkey, signature]` of its current fields, the bytes a witness set
    /// holds it as.
    /// - Returns: The text envelope JSON.
    public func toTextEnvelope() throws -> String? {
        textEnvelopeJSON(type: _type, description: _description, cborHex: try toCBORHex())
    }

    // MARK: - Equatable

    /// Equal when they hold the same verification key and signature, the
    /// fields a witness set encodes. The text envelope `type` and
    /// `description` are left out.
    public static func == (lhs: VerificationKeyWitness, rhs: VerificationKeyWitness) -> Bool {
        lhs.vkey == rhs.vkey && lhs.signature == rhs.signature
    }

    /// Hashes what `==` compares.
    /// - Parameter hasher: The hasher.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(vkey)
        hasher.combine(signature)
    }

    // MARK: - CBORSerializable

    public init(from primitive: Primitive) throws {
        guard let elements = primitive.arrayElements else {
            throw CardanoCoreError.deserializeError("Invalid VerificationKeyWitness primitive")
        }
        
        guard elements.count == 2 else {
            throw CardanoCoreError.deserializeError("VerificationKeyWitness requires exactly 2 elements")
        }
        
        // vkey (VerificationKeyType)
        self.vkey = try VerificationKeyType(from: elements[0])
        
        // signature (Data)
        guard case let .bytes(signatureData) = elements[1] else {
            throw CardanoCoreError.deserializeError("Invalid signature in VerificationKeyWitness")
        }
        self.signature = signatureData
        
        // Initialize the PayloadCBORSerializable properties
        self._payload = try CBORSerialization.data(from:
                .array(
                    [
                        try CBOREncoder().encode(vkey).toCBOR,
                        try CBOREncoder().encode(signature).toCBOR
                    ]
                )
        )
        self._type = Self.TYPE
        self._description = Self.DESCRIPTION
    }
    
    public func toPrimitive() throws -> Primitive {
        var elements: [Primitive] = []
        
        // vkey (VerificationKeyType)
        elements.append(try vkey.toPrimitive())
        
        // signature (Data)
        elements.append(.bytes(signature))
        
        return .list(elements)
    }
    
    // MARK: - JSONSerializable
    
    public static func fromDict(_ dict: Primitive) throws -> VerificationKeyWitness {
        guard case let .orderedDict(dictValue) = dict else {
            throw CardanoCoreError.deserializeError("Invalid VerificationKeyWitness dict")
        }
        
        guard let vkeyPrimitive = dictValue[.string(CodingKeys.vkey.rawValue)],
              case let .string(vkeyHex) = vkeyPrimitive else {
            throw CardanoCoreError.deserializeError("Missing or invalid vkey in VerificationKeyWitness")
        }
        guard let vkeyData = Data(hexString: vkeyHex) else {
            throw CardanoCoreError.deserializeError("Invalid hex string for vkey in VerificationKeyWitness")
        }
        let vkey = try VerificationKeyType(from: .bytes(vkeyData))
        
        guard let signaturePrimitive = dictValue[.string(CodingKeys.signature.rawValue)] else {
            throw CardanoCoreError.deserializeError("Missing signature in VerificationKeyWitness")
        }
        
        // An Ed25519 signature is 64 bytes; asking for that keeps a hex
        // signature, which is also valid base64, from being misread.
        let signatureData = try signaturePrimitive.jsonBytes("VerificationKeyWitness signature", count: 64)
        
        return VerificationKeyWitness(vkey: vkey, signature: signatureData)
    }
    
    public func toDict() throws -> Primitive {
        var dict = OrderedDictionary<Primitive, Primitive>()
        dict[.string(CodingKeys.vkey.rawValue)] = .string(vkey.payload.toHex)
        dict[.string(CodingKeys.signature.rawValue)] = .bytes(signature)
        return .orderedDict(dict)
    }

}

/// The witnesses of a transaction: a CBOR map from field numbers to lists or sets of witnesses.
///
/// Setting any property clears ``TransactionWitnessSet/originalCBOR``.
public struct TransactionWitnessSet: Serializable, Equatable {
    /// The key witnesses. Key 0 in the witness set map.
    public var vkeyWitnesses: ListOrNonEmptyOrderedSet<VerificationKeyWitness>? {
        didSet { originalCBOR = nil }
    }
    /// The native scripts. Key 1 in the witness set map.
    public var nativeScripts: ListOrNonEmptyOrderedSet<NativeScript>? {
        didSet { originalCBOR = nil }
    }
    /// The Byron bootstrap witnesses. Key 2 in the witness set map.
    public var bootstrapWitness: ListOrNonEmptyOrderedSet<BootstrapWitness>? {
        didSet { originalCBOR = nil }
    }
    /// The Plutus V1 scripts. Key 3 in the witness set map.
    public var plutusV1Script: ListOrNonEmptyOrderedSet<PlutusV1Script>? {
        didSet { originalCBOR = nil }
    }
    /// The datums. Key 4 in the witness set map. Setting it also clears ``originalPlutusDataCBOR``
    /// and the bytes ``plutusDataHashes()`` hashes.
    public var plutusData: ListOrNonEmptyOrderedSet<PlutusData>? {
        didSet { originalCBOR = nil; originalPlutusDataCBOR = nil; originalDatumCBOR = nil }
    }
    /// The redeemers. Key 5 in the witness set map. Setting it also clears ``originalRedeemersCBOR``.
    public var redeemers: Redeemers? {
        didSet { originalCBOR = nil; originalRedeemersCBOR = nil }
    }
    /// The Plutus V2 scripts. Key 6 in the witness set map.
    public var plutusV2Script: ListOrNonEmptyOrderedSet<PlutusV2Script>? {
        didSet { originalCBOR = nil }
    }
    /// The Plutus V3 scripts. Key 7 in the witness set map.
    public var plutusV3Script: ListOrNonEmptyOrderedSet<PlutusV3Script>? {
        didSet { originalCBOR = nil }
    }

    /// The exact bytes this witness set was decoded from, while it is unchanged.
    public internal(set) var originalCBOR: Data? = nil
    /// The bytes the witness datums (key 4) were decoded from, while they are
    /// unchanged.
    ///
    /// `script_data_hash` is taken over the datums and redeemers *as written*,
    /// and decoding cannot keep every detail of them — the width of an
    /// integer's header, for one — so adding a witness keeps these bytes
    /// rather than re-encoding them.
    public internal(set) var originalPlutusDataCBOR: Data? = nil
    /// The bytes the redeemers (key 5) were decoded from, while they are
    /// unchanged. See ``originalPlutusDataCBOR``.
    public internal(set) var originalRedeemersCBOR: Data? = nil
    /// The bytes each witness datum was decoded from, in the order of
    /// `plutusData`, while the datums are unchanged.
    var originalDatumCBOR: [Data]? = nil

    /// The hash of each witness datum, in the order of `plutusData`: Blake2b-256
    /// of the datum as written while the datums are unchanged, otherwise of its
    /// encoding; `nil` when there are none.
    ///
    /// The ledger keys a witness datum by the hash of the bytes it was written
    /// as. A typed ``PlutusData`` does not keep those bytes — the width of an
    /// integer's header, for one — so ``PlutusData/hash()`` of a decoded datum
    /// can differ from the hash an output's datum hash names. Match witness
    /// datums to datum hashes with these instead.
    /// - Returns: One datum hash per datum, or `nil` when there are no datums.
    /// - Throws: When a datum built in code cannot be encoded.
    public func plutusDataHashes() throws -> [DatumHash]? {
        guard let plutusData else { return nil }
        let datums = plutusData.asList
        if let originalDatumCBOR, originalDatumCBOR.count == datums.count {
            return try originalDatumCBOR.map {
                DatumHash(payload: try Hash().blake2b(
                    data: $0, digestSize: DATUM_HASH_SIZE, encoder: RawEncoder.self))
            }
        }
        return try datums.map { try $0.hash() }
    }

    /// The bytes of each witness datum, in the order of `plutusData`: as
    /// written while the datums are unchanged, otherwise its encoding; `nil`
    /// when there are none.
    ///
    /// These are the bytes ``plutusDataHashes()`` hashes.
    /// - Throws: When a datum built in code cannot be encoded.
    public func plutusDataItemsCBOR() throws -> [Data]? {
        guard let plutusData else { return nil }
        let datums = plutusData.asList
        if let originalDatumCBOR, originalDatumCBOR.count == datums.count {
            return originalDatumCBOR
        }
        return try datums.map { try $0.toCBORData() }
    }

    /// The witness datums as `script_data_hash` takes them: as written while
    /// they are unchanged, otherwise freshly encoded; `nil` when there are none.
    public func plutusDataCBOR() throws -> Data? {
        guard let plutusData else { return nil }
        return try originalPlutusDataCBOR ?? Self.encoded(plutusData)
    }

    /// The witness datums as `plutusData` holds them — a list or a `#6.258`
    /// set, definite or indefinite — each datum written by
    /// ``PlutusData/toCBORData(deterministic:)``, which does not recurse.
    /// The same bytes as encoding their primitive.
    static func encoded(_ datums: ListOrNonEmptyOrderedSet<PlutusData>) throws -> Data {
        let tagged: Bool
        let indefinite: Bool
        let elements: [PlutusData]
        switch datums {
            case .list(let list): (tagged, indefinite, elements) = (false, false, list)
            case .indefiniteList(let list): (tagged, indefinite, elements) = (false, true, list.map { $0 })
            case .nonEmptyOrderedSet(let set): (tagged, indefinite, elements) = (true, false, set.elementsOrdered)
            case .indefiniteNonEmptyOrderedSet(let list): (tagged, indefinite, elements) = (true, true, list.map { $0 })
        }
        var data = tagged ? CBORItemScanner.head(major: 6, argument: 258) : Data()
        data.append(indefinite ? Data([0x9F]) : CBORItemScanner.definiteHeader(major: 4, count: elements.count))
        for datum in elements {
            data.append(try datum.toCBORData())
        }
        if indefinite { data.append(0xFF) }
        return data
    }

    /// The redeemers as `script_data_hash` takes them: as written while they
    /// are unchanged, otherwise freshly encoded; `nil` when there are none.
    public func redeemersCBOR() throws -> Data? {
        guard let redeemers else { return nil }
        return try originalRedeemersCBOR ?? CBOREncoder().encode(redeemers.toPrimitive())
    }

    public static func == (lhs: TransactionWitnessSet, rhs: TransactionWitnessSet) -> Bool {
        lhs.vkeyWitnesses == rhs.vkeyWitnesses && lhs.nativeScripts == rhs.nativeScripts
            && lhs.bootstrapWitness == rhs.bootstrapWitness
            && lhs.plutusV1Script == rhs.plutusV1Script && lhs.plutusData == rhs.plutusData
            && lhs.redeemers == rhs.redeemers && lhs.plutusV2Script == rhs.plutusV2Script
            && lhs.plutusV3Script == rhs.plutusV3Script
    }

    /// Hashes what `==` compares, leaving out the bytes it was read from.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(vkeyWitnesses)
        hasher.combine(plutusData)
        hasher.combine(redeemers)
    }

    /// Decodes a witness set as the current era's ledger reads it, keeping the
    /// bytes of it and of its datums and redeemers.
    public static func fromCBOR(data: Data) throws -> TransactionWitnessSet {
        try fromCBOR(data: data, era: .conway)
    }

    /// Decodes a witness set as the ledger of `era` reads it, keeping the bytes
    /// of it and of its datums and redeemers.
    public static func fromCBOR(data: Data, era: Era) throws -> TransactionWitnessSet {
        let scanner = CBORItemScanner(data)
        guard try scanner.end(ofItemAt: 0) == scanner.bytes.count else {
            throw CardanoCoreError.deserializeError("Trailing bytes after TransactionWitnessSet")
        }
        try LedgerDuplicateRules(scanner.bytes, era: era).checkWitnessSet(at: 0)
        var witnessSet = try Transaction.decoder().decode(TransactionWitnessSet.self, from: data)
        try witnessSet.keepBytes(scanner.bytes)
        return witnessSet
    }

    /// Decodes a witness set from CBOR bytes with Conway's ledger rules, keeping its bytes as ``fromCBOR(data:)`` does.
    ///
    /// - Parameter cbor: The CBOR bytes of the witness set.
    /// - Throws: An error when bytes follow the witness set or it is not valid.
    public init(from cbor: Data) throws {
        self = try Self.fromCBOR(data: cbor)
    }

    /// Records `bytes` as what this witness set was decoded from, and reads
    /// its datums and redeemer data again from them, so that a map that
    /// repeats a key keeps every pair.
    mutating func keepBytes(_ bytes: Data) throws {
        let scanner = CBORItemScanner(bytes)
        var datums: Data?
        var datumBytes: [Data]?
        var redeemers: Data?
        for (key, value) in try scanner.entries(ofMapAt: scanner.untagged(at: 0)) {
            switch try scanner.unsignedInteger(at: key.lowerBound) {
                case UInt64(CodingKeys.nativeScripts.rawValue):
                    try readNativeScripts(scanner, at: value.lowerBound)
                case UInt64(CodingKeys.plutusData.rawValue):
                    datumBytes = try readDatums(scanner, at: value.lowerBound)
                    datums = scanner.bytes.subdata(in: value)
                case UInt64(CodingKeys.redeemers.rawValue):
                    try readRedeemerData(scanner, at: value.lowerBound)
                    redeemers = scanner.bytes.subdata(in: value)
                default:
                    break
            }
        }
        // Set after the values above, whose setters clear them.
        originalPlutusDataCBOR = datums
        originalDatumCBOR = datumBytes
        originalRedeemersCBOR = redeemers
        originalCBOR = scanner.bytes
    }

    /// Reads the native scripts again from their bytes, which they keep: a
    /// script's hash is taken over the bytes it was written as.
    ///
    /// A definite `#6.258` set keeps every script whose bytes differ, even
    /// when two are the same script written differently: their hashes
    /// differ, and the ledger keeps both. Only byte-identical repeats are
    /// dropped, as the ledger does. Lists keep every element.
    private mutating func readNativeScripts(_ scanner: CBORItemScanner, at offset: Int) throws {
        var spans = try scanner.elements(ofArrayAt: scanner.untagged(at: offset))
        if case .nonEmptyOrderedSet = nativeScripts {
            spans = Self.distinctSpans(spans, in: scanner.bytes)
        }
        let scripts = try spans.map { try NativeScriptReader.read(scanner.bytes.subdata(in: $0)) }
        switch nativeScripts {
            case .list: nativeScripts = .list(scripts)
            case .indefiniteList: nativeScripts = .indefiniteList(IndefiniteList(scripts))
            case .nonEmptyOrderedSet where !scripts.isEmpty:
                nativeScripts = .nonEmptyOrderedSet(NonEmptyOrderedSet(keepingEvery: scripts))
            case .indefiniteNonEmptyOrderedSet: nativeScripts = .indefiniteNonEmptyOrderedSet(IndefiniteList(scripts))
            default: break
        }
    }

    /// Reads the datums again from their bytes, keeping, as for native
    /// scripts, every datum of a definite `#6.258` set whose bytes differ.
    /// - Returns: The bytes of each datum kept, in order.
    private mutating func readDatums(_ scanner: CBORItemScanner, at offset: Int) throws -> [Data] {
        let reader = PlutusDataReader(scanner.bytes)
        var spans = try scanner.elements(ofArrayAt: scanner.untagged(at: offset))
        if case .nonEmptyOrderedSet = plutusData {
            spans = Self.distinctSpans(spans, in: scanner.bytes)
        }
        let datums = try spans.map { try reader.read(at: $0.lowerBound).0 }
        switch plutusData {
            case .list: plutusData = .list(datums)
            case .indefiniteList: plutusData = .indefiniteList(IndefiniteList(datums))
            case .nonEmptyOrderedSet where !datums.isEmpty:
                plutusData = .nonEmptyOrderedSet(NonEmptyOrderedSet(keepingEvery: datums))
            case .indefiniteNonEmptyOrderedSet: plutusData = .indefiniteNonEmptyOrderedSet(IndefiniteList(datums))
            default: break
        }
        return spans.map { scanner.bytes.subdata(in: $0) }
    }

    /// `spans` without the later of any two whose bytes are the same.
    private static func distinctSpans(_ spans: [Range<Int>], in bytes: Data) -> [Range<Int>] {
        var seen = Set<Data>()
        return spans.filter { seen.insert(bytes.subdata(in: $0)).inserted }
    }

    private mutating func readRedeemerData(_ scanner: CBORItemScanner, at offset: Int) throws {
        let reader = PlutusDataReader(scanner.bytes)
        switch redeemers {
            case .list(var list):
                let spans = try scanner.elements(ofArrayAt: offset)
                guard spans.count == list.count else { return }
                for (index, span) in spans.enumerated() {
                    let parts = try scanner.elements(ofArrayAt: span.lowerBound)
                    guard parts.count == 4 else { continue }
                    list[index].data = try reader.read(at: parts[2].lowerBound).0
                }
                redeemers = .list(list)
            case .map(var map):
                // In order, so a repeated key ends with its later value, as
                // the typed map was decoded.
                for (key, value) in try scanner.entries(ofMapAt: offset) {
                    let redeemerKey = try Transaction.decoder().decode(
                        RedeemerKey.self, from: scanner.bytes.subdata(in: key))
                    let parts = try scanner.elements(ofArrayAt: value.lowerBound)
                    guard let data = parts.first else { continue }
                    map[redeemerKey]?.data = try reader.read(at: data.lowerBound).0
                }
                redeemers = .map(map)
            case nil:
                break
        }
    }

    /// The bytes this witness set was decoded from while it is unchanged;
    /// otherwise a fresh encoding that keeps the datums and redeemers as
    /// written while they are unchanged.
    public func toCBORData(deterministic: Bool = false) throws -> Data {
        _ = deterministic
        if let originalCBOR { return originalCBOR }
        guard case let .orderedDict(fields) = try toPrimitive() else {
            return try CBOREncoder().encode(self)
        }
        // The datums and redeemers come out of `toPrimitive()` as written
        // while they are unchanged.
        let encoder = CBOREncoder()
        var data = CBORItemScanner.definiteHeader(major: 5, count: fields.count)
        for (key, value) in fields {
            data.append(try encoder.encode(key))
            data.append(try encoder.encode(value))
        }
        return data
    }

    /// Creates a witness set from its parts; every part defaults to `nil`.
    ///
    /// - Parameters:
    ///   - vkeyWitnesses: The key witnesses. Key 0.
    ///   - nativeScripts: The native scripts. Key 1.
    ///   - bootstrapWitness: The Byron bootstrap witnesses. Key 2.
    ///   - plutusV1Script: The Plutus V1 scripts. Key 3.
    ///   - plutusV2Script: The Plutus V2 scripts. Key 6.
    ///   - plutusData: The datums. Key 4.
    ///   - redeemers: The redeemers. Key 5.
    ///   - plutusV3Script: The Plutus V3 scripts. Key 7.
    public init(
        vkeyWitnesses: ListOrNonEmptyOrderedSet<VerificationKeyWitness>? = nil,
        nativeScripts: ListOrNonEmptyOrderedSet<NativeScript>? = nil,
        bootstrapWitness: ListOrNonEmptyOrderedSet<BootstrapWitness>? = nil,
        plutusV1Script: ListOrNonEmptyOrderedSet<PlutusV1Script>? = nil,
        plutusV2Script: ListOrNonEmptyOrderedSet<PlutusV2Script>? = nil,
        plutusData: ListOrNonEmptyOrderedSet<PlutusData>? = nil,
        redeemers: Redeemers? = nil,
        plutusV3Script: ListOrNonEmptyOrderedSet<PlutusV3Script>? = nil
    ) {
        self.vkeyWitnesses = vkeyWitnesses
        self.nativeScripts = nativeScripts
        self.bootstrapWitness = bootstrapWitness
        self.plutusV1Script = plutusV1Script
        self.plutusV2Script = plutusV2Script
        self.plutusData = plutusData
        self.redeemers = redeemers
        self.plutusV3Script = plutusV3Script
    }

    enum CodingKeys: Int, CodingKey {
        case vkeyWitnesses = 0
        case nativeScripts = 1
        case bootstrapWitness = 2
        case plutusV1Script = 3
        case plutusData = 4
        case redeemers = 5
        case plutusV2Script = 6
        case plutusV3Script = 7
        
        var stringValue: String {
            switch self {
            case .vkeyWitnesses: return "vkeyWitnesses"
            case .nativeScripts: return "nativeScripts"
            case .bootstrapWitness: return "bootstrapWitness"
            case .plutusV1Script: return "plutusV1Script"
            case .plutusData: return "plutusData"
            case .redeemers: return "redeemers"
            case .plutusV2Script: return "plutusV2Script"
            case .plutusV3Script: return "plutusV3Script"
            }
        }
    }
    
    /// Returns `true` when the witness set holds no part at all.
    public func isEmpty() -> Bool {
        return vkeyWitnesses == nil && nativeScripts == nil && bootstrapWitness == nil && plutusV1Script == nil && plutusData == nil && redeemers == nil && plutusV2Script == nil && plutusV3Script == nil
    }
    
    // MARK: - CBORSerializable

    /// Plutus data and redeemers are read as written, because adding a
    /// witness re-encodes the witness set and `script_data_hash` is taken over
    /// their bytes. Everything else is read in the usual form.
    public static var preservesEncoding: Bool { true }
    
    public init(from primitive: Primitive) throws {
        // Bytes kept as written, from this type's own `toPrimitive()`: read
        // them again, keeping them.
        if case .cborSimpleValue(.encoded(let bytes)) = primitive {
            self = try Self.fromCBOR(data: bytes)
            return
        }
        let dict: OrderedDictionary<Primitive, Primitive>
        switch primitive {
            case .orderedDict(let entries), .indefiniteDictionary(let entries):
                dict = entries
            default:
                throw CardanoCoreError.deserializeError("Invalid TransactionWitnessSet primitive")
        }
        
        func key(_ codingKey: CodingKeys) -> Primitive {
            return .uint(UInt64(codingKey.rawValue))
        }
        
        // vkeyWitnesses (key 0)
        if let vkeyWitnessesPrimitive = dict[key(CodingKeys.vkeyWitnesses)] {
            vkeyWitnesses = try ListOrNonEmptyOrderedSet<VerificationKeyWitness>(from: vkeyWitnessesPrimitive.normalized())
        } else {
            self.vkeyWitnesses = nil
        }
            
        
        // nativeScripts (key 1)
        if let nativeScriptsPrimitive = dict[key(CodingKeys.nativeScripts)] {
            nativeScripts = try ListOrNonEmptyOrderedSet<NativeScript>(from: nativeScriptsPrimitive.normalized())
        } else {
            self.nativeScripts = nil
        }
        
        // bootstrapWitness (key 2)
        if let bootstrapWitnessPrimitive = dict[key(CodingKeys.bootstrapWitness)] {
            bootstrapWitness = try ListOrNonEmptyOrderedSet<BootstrapWitness>(from: bootstrapWitnessPrimitive.normalized())
        } else {
            self.bootstrapWitness = nil
        }
        
        // plutusV1Script (key 3)
        if let plutusV1ScriptPrimitive = dict[key(CodingKeys.plutusV1Script)] {
            plutusV1Script = try ListOrNonEmptyOrderedSet<PlutusV1Script>(from: plutusV1ScriptPrimitive.normalized())
        } else {
            self.plutusV1Script = nil
        }
        
        // plutusData (key 4)
        if let plutusDataPrimitive = dict[key(CodingKeys.plutusData)] {
            plutusData = try ListOrNonEmptyOrderedSet<PlutusData>(from: plutusDataPrimitive.expandingEncoded())
        } else {
            self.plutusData = nil
        }
        
        // redeemers (key 5)
        if let redeemersPrimitive = dict[key(CodingKeys.redeemers)] {
            self.redeemers = try Redeemers(from: redeemersPrimitive.expandingEncoded())
        } else {
            self.redeemers = nil
        }
        
        // plutusV2Script (key 6)
        if let plutusV2ScriptPrimitive = dict[key(CodingKeys.plutusV2Script)] {
            plutusV2Script = try ListOrNonEmptyOrderedSet<PlutusV2Script>(from: plutusV2ScriptPrimitive.normalized())
        } else {
            self.plutusV2Script = nil
        }
        
        // plutusV3Script (key 7)
        if let plutusV3ScriptPrimitive = dict[key(CodingKeys.plutusV3Script)] {
            plutusV3Script = try ListOrNonEmptyOrderedSet<PlutusV3Script>(from: plutusV3ScriptPrimitive.normalized())
        } else {
            self.plutusV3Script = nil
        }
    }
    
    /// The bytes this witness set was decoded from while it is unchanged — so
    /// that encoding it, alone or inside a transaction, gives what was
    /// written — otherwise its fields, the datums and redeemers as written
    /// while they are unchanged.
    public func toPrimitive() throws -> Primitive {
        if let originalCBOR {
            return .cborSimpleValue(.encoded(originalCBOR))
        }
        // In ascending key order, so a witness set always encodes the same way.
        var dict = OrderedDictionary<Primitive, Primitive>()
        func put<T: CBORSerializable>(_ key: CodingKeys, _ value: T?, written: Data? = nil) throws {
            guard let value else { return }
            dict[.uint(UInt64(key.rawValue))] = try written.map { .cborSimpleValue(.encoded($0)) }
                ?? value.toPrimitive()
        }
        try put(.vkeyWitnesses, vkeyWitnesses)
        try put(.nativeScripts, nativeScripts)
        try put(.bootstrapWitness, bootstrapWitness)
        try put(.plutusV1Script, plutusV1Script)
        try put(.plutusData, plutusData, written: originalPlutusDataCBOR ?? plutusData.map(Self.encoded))
        try put(.redeemers, redeemers, written: originalRedeemersCBOR)
        try put(.plutusV2Script, plutusV2Script)
        try put(.plutusV3Script, plutusV3Script)
        return .orderedDict(dict)
    }
    
    // MARK: - JSONSerializable
    
    public static func fromDict(_ dict: Primitive) throws -> TransactionWitnessSet {
        guard case let .orderedDict(orderedDict) = dict else {
            throw CardanoCoreError.deserializeError("Invalid TransactionWitnessSet dict format")
        }
        var vkeyWitnesses: ListOrNonEmptyOrderedSet<VerificationKeyWitness>? = nil
        if let vkeyWitnessesPrimitive = orderedDict[.string(CodingKeys.vkeyWitnesses.stringValue)] {
            vkeyWitnesses = try ListOrNonEmptyOrderedSet<VerificationKeyWitness>.fromDict(vkeyWitnessesPrimitive)
        }
        
        var nativeScripts: ListOrNonEmptyOrderedSet<NativeScript>? = nil
        if let nativeScriptsPrimitive = orderedDict[.string(CodingKeys.nativeScripts.stringValue)] {
            nativeScripts = try ListOrNonEmptyOrderedSet<NativeScript>.fromDict(nativeScriptsPrimitive)
        }
        
        var bootstrapWitness: ListOrNonEmptyOrderedSet<BootstrapWitness>? = nil
        if let bootstrapWitnessPrimitive = orderedDict[.string(CodingKeys.bootstrapWitness.stringValue)] {
            bootstrapWitness = try ListOrNonEmptyOrderedSet<BootstrapWitness>.fromDict(bootstrapWitnessPrimitive)
        }
        
        var plutusV1Script: ListOrNonEmptyOrderedSet<PlutusV1Script>? = nil
        if let plutusV1ScriptPrimitive = orderedDict[.string(CodingKeys.plutusV1Script.stringValue)] {
            plutusV1Script = try ListOrNonEmptyOrderedSet<PlutusV1Script>.fromDict(plutusV1ScriptPrimitive)
        }
        
        var plutusData: ListOrNonEmptyOrderedSet<PlutusData>? = nil
        if let plutusDataPrimitive = orderedDict[.string(CodingKeys.plutusData.stringValue)] {
            plutusData = try ListOrNonEmptyOrderedSet<PlutusData>.fromDict(plutusDataPrimitive)
        }
        
        var redeemers: Redeemers? = nil
        if let redeemersPrimitive = orderedDict[.string(CodingKeys.redeemers.stringValue)] {
            redeemers = try Redeemers.fromDict(redeemersPrimitive)
        }
        
        var plutusV2Script: ListOrNonEmptyOrderedSet<PlutusV2Script>? = nil
        if let plutusV2ScriptPrimitive = orderedDict[.string(CodingKeys.plutusV2Script.stringValue)] {
            plutusV2Script = try ListOrNonEmptyOrderedSet<PlutusV2Script>.fromDict(plutusV2ScriptPrimitive)
        }
        
        var plutusV3Script: ListOrNonEmptyOrderedSet<PlutusV3Script>? = nil
        if let plutusV3ScriptPrimitive = orderedDict[.string(CodingKeys.plutusV3Script.stringValue)] {
            plutusV3Script = try ListOrNonEmptyOrderedSet<PlutusV3Script>.fromDict(plutusV3ScriptPrimitive)
        }
        
        return TransactionWitnessSet(
            vkeyWitnesses: vkeyWitnesses,
            nativeScripts: nativeScripts,
            bootstrapWitness: bootstrapWitness,
            plutusV1Script: plutusV1Script,
            plutusV2Script: plutusV2Script,
            plutusData: plutusData,
            redeemers: redeemers,
            plutusV3Script: plutusV3Script
        )
    }
    
    public func toDict() throws -> Primitive {
        var dict = OrderedCollections.OrderedDictionary<Primitive, Primitive>()
        
        // Helper to convert ListOrNonEmptyOrderedSet to list of primitives for JSON
        func listOrSetToList<T: CBORSerializable>(_ value: ListOrNonEmptyOrderedSet<T>) throws -> Primitive {
            // Convert to list representation for JSON (sets don't exist in JSON)
            let elements = value.asList
            return .list(try elements.map { try $0.toPrimitive() })
        }
        
        if let vkeyWitnesses = vkeyWitnesses {
            dict[.string(CodingKeys.vkeyWitnesses.stringValue)] = try vkeyWitnesses.toDict()
        }
        
        if let nativeScripts = nativeScripts {
            dict[.string(CodingKeys.nativeScripts.stringValue)] = try nativeScripts.toDict()
        }
        
        if let bootstrapWitness = bootstrapWitness {
            dict[.string(CodingKeys.bootstrapWitness.stringValue)] = try bootstrapWitness.toDict()
        }
        
        if let plutusV1Script = plutusV1Script {
            dict[.string(CodingKeys.plutusV1Script.stringValue)] = try plutusV1Script.toDict()
        }
        
        if let plutusData = plutusData {
            dict[.string(CodingKeys.plutusData.stringValue)] = try plutusData.toDict()
        }
        
        if let redeemers = redeemers {
            dict[.string(CodingKeys.redeemers.stringValue)] = try redeemers.toDict()
        }
        
        if let plutusV2Script = plutusV2Script {
            dict[.string(CodingKeys.plutusV2Script.stringValue)] = try plutusV2Script.toDict()
        }
        
        if let plutusV3Script = plutusV3Script {
            dict[.string(CodingKeys.plutusV3Script.stringValue)] = try plutusV3Script.toDict()
        }
        
        return .orderedDict(dict)
    }

}
