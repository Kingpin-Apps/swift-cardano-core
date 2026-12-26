import Foundation
import OrderedCollections
import CBORCodable

/// The cost models of the Plutus languages, one per language version.
///
/// Each model maps parameter names to values, in parameter order; only the order of the values is written to CBOR. Language `0` is Plutus V1, `1` is Plutus V2 and `2` is Plutus V3.
///
/// Encoding with a CBOR encoder writes the ledger's language-views form, which the script integrity hash covers: the V1 key is a one-byte byte string and its value is the bytes of an indefinite-length array, while V2 and V3 have integer keys and definite-length arrays. ``toPrimitive()`` instead writes a map with integer keys and indefinite-length arrays for every language.
public struct CostModels: CBORSerializable, Sendable {
    typealias KEY_TYPE = Int
    typealias VALUE_TYPE = OrderedDictionary<String, Int64>

    /// The Plutus V1 cost model (language `0`), or `nil` when there is none.
    public let plutusV1: OrderedDictionary<String, Int64>?
    /// The Plutus V2 cost model (language `1`), or `nil` when there is none.
    public let plutusV2: OrderedDictionary<String, Int64>?
    /// The Plutus V3 cost model (language `2`), or `nil` when there is none.
    public let plutusV3: OrderedDictionary<String, Int64>?
    /// The cost models of languages this library does not know, by language and
    /// in its order: only their values, as there are no names for them.
    ///
    /// The ledger keeps these, so a protocol parameter update can carry them. They
    /// are not in the form that the script integrity hash covers.
    public let otherLanguages: OrderedDictionary<Int, [Int64]>

    enum CodingKeys: Int, CodingKey {
        case plutusV1 = 0
        case plutusV2 = 1
        case plutusV3 = 2
    }

    /// Creates cost models from named models, keyed by language: `0` for V1, `1` for V2, `2` for V3. Other keys are ignored.
    ///
    /// - Parameter data: The cost models by language.
    /// - Throws: Never; the initializer is marked `throws` but accepts every value.
    public init(_ data: [Int: OrderedDictionary<String, Int64>]) throws {
        plutusV1 = data[0]
        plutusV2 = data[1]
        plutusV3 = data[2]
        otherLanguages = [:]
    }

    /// Creates cost models from lists of values, keyed by language: `0` for V1, `1` for V2, `2` for V3. Other keys are ignored.
    ///
    /// Each value is named after the parameter at the same position in the built-in model for its language (``PLUTUS_V1_COST_MODEL``, ``PLUTUS_V2_COST_MODEL`` or ``PLUTUS_V3_COST_MODEL``). Values beyond the built-in model are kept and named `unnamedParam<index>`. An empty list gives the built-in model's parameters, all set to zero.
    ///
    /// - Parameter data: The cost model values by language, in parameter order.
    /// - Throws: When building a model fails.
    public init(_ data: [Int: [Int64]]) throws {
        plutusV1 = try data[0].map { try Self.modelFromValues($0, version: 0) }
        plutusV2 = try data[1].map { try Self.modelFromValues($0, version: 1) }
        plutusV3 = try data[2].map { try Self.modelFromValues($0, version: 2) }
        otherLanguages = [:]
    }

    public init(from decoder: Decoder) throws {
        if String(describing: type(of: decoder)).contains("JSONDecoder") {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            plutusV1 = try container.decodeIfPresent(VALUE_TYPE.self, forKey: .plutusV1)
            plutusV2 = try container.decodeIfPresent(VALUE_TYPE.self, forKey: .plutusV2)
            plutusV3 = try container.decodeIfPresent(VALUE_TYPE.self, forKey: .plutusV3)
            otherLanguages = [:]
        } else {
            let container = try decoder.singleValueContainer()
            let cbor = try container.decode(CBOR.self)

            guard case .map(let map) = cbor else {
                throw CardanoCoreError.deserializeError("Invalid CostModels CBOR")
            }

            var models: [Int: [Int64]] = [:]
            for (key, value) in map {
                let language: Int
                switch key {
                case .unsignedInt(let number) where number <= UInt64(UInt8.max): language = Int(number)
                // The V1 key of the language views.
                case CBOR(Data([0])): language = 0
                default:
                    throw CardanoCoreError.deserializeError("Invalid cost model language: \(key)")
                }
                models[language] = try Self.values(from: value)
            }
            (plutusV1, plutusV2, plutusV3, otherLanguages) = try Self.models(from: models)
        }
    }

    /// The models of `values`, exactly as they are: an empty list is an empty
    /// model here.
    private static func models(from values: [Int: [Int64]]) throws -> (
        VALUE_TYPE?, VALUE_TYPE?, VALUE_TYPE?, OrderedDictionary<Int, [Int64]>
    ) {
        func model(_ language: Int) throws -> VALUE_TYPE? {
            try values[language].map { $0.isEmpty ? [:] : try modelFromValues($0, version: language) }
        }
        let others = values.filter { $0.key > 2 }.sorted { $0.key < $1.key }
        return (
            try model(0), try model(1), try model(2),
            OrderedDictionary(uniqueKeysWithValues: others.map { ($0.key, $0.value) })
        )
    }

    public func encode(to encoder: Encoder) throws {
        if String(describing: type(of: encoder)).contains("JSONEncoder") {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encodeIfPresent(plutusV1, forKey: .plutusV1)
            try container.encodeIfPresent(plutusV2, forKey: .plutusV2)
            try container.encodeIfPresent(plutusV3, forKey: .plutusV3)
        } else {
            // This is the ledger's "language views" encoding, the one the
            // script integrity hash is taken over.
            //
            // PlutusV1 keeps a legacy shape (cardano-ledger#2512): its
            // language id is wrapped in a byte string, and its cost model is
            // the *serialised bytes* of an indefinite-length array.
            //
            // PlutusV2 and PlutusV3 use the plain shape: an unsigned-integer
            // key and a definite-length array of costs. Encoding them the V1
            // way produces a hash that no node will agree with.
            var pairs: [(key: CBOR, value: CBOR)] = []

            if let v1 = plutusV1 {
                let v1Array = CBOR.indefiniteArray(v1.values.map { CBOR($0) })
                pairs.append(
                    (CBOR(Data([0])), CBOR(try CBORSerialization.data(from: v1Array)))
                )
            }

            if let v2 = plutusV2 {
                pairs.append((CBOR.unsignedInt(1), CBOR.array(v2.values.map { CBOR($0) })))
            }

            if let v3 = plutusV3 {
                pairs.append((CBOR.unsignedInt(2), CBOR.array(v3.values.map { CBOR($0) })))
            }

            // Canonical map-key order: shorter encodings first, then bytewise.
            // A V1 key is a 2-byte byte string, so it sorts after the 1-byte
            // integer keys of V2 and V3.
            let sorted = try pairs.sorted { lhs, rhs in
                let lhsKey = try CBORSerialization.data(from: lhs.key)
                let rhsKey = try CBORSerialization.data(from: rhs.key)
                if lhsKey.count != rhsKey.count { return lhsKey.count < rhsKey.count }
                return lhsKey.lexicographicallyPrecedes(rhsKey)
            }

            let entries = OrderedDictionary<CBOR, CBOR>(
                uniqueKeysWithValues: sorted.map { ($0.key, $0.value) }
            )

            let cbor: CBOR = .map(entries)
            var container = encoder.singleValueContainer()
            try container.encode(cbor)
        }
    }

    /// Cost models holding only the built-in Plutus V1 model, ``PLUTUS_V1_COST_MODEL``.
    ///
    /// - Returns: The cost models.
    /// - Throws: When building the cost models fails.
    public static func forScriptDataHash() throws -> CostModels {
        return try CostModels([
            0: PLUTUS_V1_COST_MODEL
        ])
    }

    /// Cost models holding the built-in V1, V2 and V3 models.
    ///
    /// - Returns: The cost models.
    /// - Throws: When building the cost models fails.
    public static func fromStaticData() throws -> CostModels {
        return try CostModels([
            0: PLUTUS_V1_COST_MODEL,
            1: PLUTUS_V2_COST_MODEL,
            2: PLUTUS_V3_COST_MODEL,
        ])
    }

    public init(from primitive: Primitive) throws {
        var pairs: [(Primitive, Primitive)]
        switch primitive {
        case .dict(let d): pairs = Array(d)
        case .orderedDict(let od): pairs = od.map { ($0.key, $0.value) }
        default:
            throw CardanoCoreError.deserializeError("Invalid CostModels primitive")
        }

        var models: [Int: [Int64]] = [:]
        for (key, value) in pairs {
            // The ledger keys cost models by a `Word8` language, and refuses
            // any other key.
            let language = try key.integer("Cost model language", as: UInt8.self)
            models[Int(language)] = try Self.intsFromPrimitiveList(value)
        }
        (plutusV1, plutusV2, plutusV3, otherLanguages) = try Self.models(from: models)
    }

    public func toPrimitive() throws -> Primitive {
        var models: OrderedDictionary<Primitive, Primitive> = [:]
        for (language, model) in [plutusV1, plutusV2, plutusV3].enumerated() {
            guard let model else { continue }
            models[.int(Int64(language))] = .indefiniteList(IndefiniteList(model.values.map { .int($0) }))
        }
        for (language, values) in otherLanguages {
            models[.int(Int64(language))] = .indefiniteList(IndefiniteList(values.map { .int($0) }))
        }
        return .orderedDict(models)
    }

    private static func templateForVersion(_ version: Int) throws -> OrderedDictionary<String, Int64>
    {
        switch version {
        case 0: return PLUTUS_V1_COST_MODEL
        case 1: return PLUTUS_V2_COST_MODEL
        case 2: return PLUTUS_V3_COST_MODEL
        default:
            throw CardanoCoreError.deserializeError(
                "Unsupported plutus language version: \(version)")
        }
    }

    private static func modelFromValues(_ values: [Int64], version: Int) throws -> OrderedDictionary<
        String, Int64
    > {
        let template = try templateForVersion(version)
        // Allow an empty array as a convenience — fills all entries with 0.
        if values.isEmpty {
            return OrderedDictionary(
                uniqueKeys: template.keys, values: Array(repeating: 0, count: template.count))
        }

        // The built-in templates name the parameters of the protocol version
        // they were written for, but a cost model grows with every Plutus
        // release — mainnet's PlutusV3 model has outgrown its template more
        // than once. Rejecting a longer array makes the library unable to read
        // current protocol parameters at all, and rejecting a shorter one
        // makes it unable to read older ones.
        //
        // Only the *order* of the values matters for encoding and for the
        // script integrity hash, so keep every value the node sent and name
        // the ones the template does not cover positionally.
        var model = OrderedDictionary<String, Int64>()
        for (index, value) in values.enumerated() {
            if index < template.count {
                model[template.keys[index]] = value
            } else {
                model["unnamedParam\(index)"] = value
            }
        }
        return model
    }

    private static func intsFromPrimitiveList(_ primitive: Primitive) throws -> [Int64] {
        let items: [Primitive]
        switch primitive {
        case .list(let list):
            items = list
        case .indefiniteList(let indefiniteList):
            items = indefiniteList.getAll()
        default:
            throw CardanoCoreError.deserializeError(
                "Invalid cost model primitive list: \(primitive)")
        }

        return try items.map {
            switch $0 {
            case .int(let value): return value
            case .uint(let value):
                // Cost model values are `Int64` in the ledger. A larger
                // unsigned value throws instead of trapping.
                guard let narrowed = Int64(exactly: value) else {
                    throw CardanoCoreError.deserializeError(
                        "Cost model parameter value \(value) is out of range for Int64")
                }
                return narrowed
            default:
                throw CardanoCoreError.deserializeError("Invalid cost model parameter value: \($0)")
            }
        }
    }

    private static func intsFromCBORList(_ cbor: CBOR) throws -> [Int64] {
        let list: [CBOR]
        switch cbor {
        case .array(let array):
            list = array
        case .indefiniteArray(let array):
            list = array
        default:
            throw CardanoCoreError.deserializeError("Invalid cost model CBOR list: \(cbor)")
        }

        return try list.map {
            switch $0 {
            case .unsignedInt(let value) where value <= UInt64(Int64.max):
                return Int64(value)
            case .negativeInt(let value) where value <= UInt64(Int64.max):
                return -1 - Int64(value)
            default:
                throw CardanoCoreError.deserializeError(
                    "Invalid cost model CBOR parameter value: \($0)")
            }
        }
    }

    /// The values of one model: a list, or the bytes of one, as the V1 language
    /// view has it.
    private static func values(from cbor: CBOR) throws -> [Int64] {
        guard case .byteString(let encoded) = cbor else { return try intsFromCBORList(cbor) }
        return try intsFromCBORList(CBORSerialization.cbor(from: encoded))
    }
}

extension CostModels: CustomStringConvertible, CustomDebugStringConvertible {
    public var debugDescription: String {
        do {
            var jsonObject: [String: Any] = [:]

            if let plutusV1 {
                jsonObject["plutusV1"] = Dictionary(
                    uniqueKeysWithValues: plutusV1.map { ($0.key, $0.value) })
            }
            if let plutusV2 {
                jsonObject["plutusV2"] = Dictionary(
                    uniqueKeysWithValues: plutusV2.map { ($0.key, $0.value) })
            }
            if let plutusV3 {
                jsonObject["plutusV3"] = Dictionary(
                    uniqueKeysWithValues: plutusV3.map { ($0.key, $0.value) })
            }

            let data = try JSONSerialization.data(
                withJSONObject: jsonObject,
                options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            )
            return String(data: data, encoding: .utf8) ?? "{}"
        } catch {
            return "Error generating JSON description for CostModels: \(error)"
        }
    }

    public var description: String {
        debugDescription
    }
}

/// A built-in Plutus V1 cost model: every parameter name, in order, with a fixed set of values.
///
/// ``CostModels`` uses its names for positional values. Read current values from the protocol parameters of the network you use.
public let PLUTUS_V1_COST_MODEL: OrderedDictionary<String, Int64> = [
    "addInteger-cpu-arguments-intercept": 197209,
    "addInteger-cpu-arguments-slope": 0,
    "addInteger-memory-arguments-intercept": 1,
    "addInteger-memory-arguments-slope": 1,
    "appendByteString-cpu-arguments-intercept": 396231,
    "appendByteString-cpu-arguments-slope": 621,
    "appendByteString-memory-arguments-intercept": 0,
    "appendByteString-memory-arguments-slope": 1,
    "appendString-cpu-arguments-intercept": 150000,
    "appendString-cpu-arguments-slope": 1000,
    "appendString-memory-arguments-intercept": 0,
    "appendString-memory-arguments-slope": 1,
    "bData-cpu-arguments": 150000,
    "bData-memory-arguments": 32,
    "blake2b-cpu-arguments-intercept": 2_477_736,
    "blake2b-cpu-arguments-slope": 29175,
    "blake2b-memory-arguments": 4,
    "cekApplyCost-exBudgetCPU": 29773,
    "cekApplyCost-exBudgetMemory": 100,
    "cekBuiltinCost-exBudgetCPU": 29773,
    "cekBuiltinCost-exBudgetMemory": 100,
    "cekConstCost-exBudgetCPU": 29773,
    "cekConstCost-exBudgetMemory": 100,
    "cekDelayCost-exBudgetCPU": 29773,
    "cekDelayCost-exBudgetMemory": 100,
    "cekForceCost-exBudgetCPU": 29773,
    "cekForceCost-exBudgetMemory": 100,
    "cekLamCost-exBudgetCPU": 29773,
    "cekLamCost-exBudgetMemory": 100,
    "cekStartupCost-exBudgetCPU": 100,
    "cekStartupCost-exBudgetMemory": 100,
    "cekVarCost-exBudgetCPU": 29773,
    "cekVarCost-exBudgetMemory": 100,
    "chooseData-cpu-arguments": 150000,
    "chooseData-memory-arguments": 32,
    "chooseList-cpu-arguments": 150000,
    "chooseList-memory-arguments": 32,
    "chooseUnit-cpu-arguments": 150000,
    "chooseUnit-memory-arguments": 32,
    "consByteString-cpu-arguments-intercept": 150000,
    "consByteString-cpu-arguments-slope": 1000,
    "consByteString-memory-arguments-intercept": 0,
    "consByteString-memory-arguments-slope": 1,
    "constrData-cpu-arguments": 150000,
    "constrData-memory-arguments": 32,
    "decodeUtf8-cpu-arguments-intercept": 150000,
    "decodeUtf8-cpu-arguments-slope": 1000,
    "decodeUtf8-memory-arguments-intercept": 0,
    "decodeUtf8-memory-arguments-slope": 8,
    "divideInteger-cpu-arguments-constant": 148000,
    "divideInteger-cpu-arguments-model-arguments-intercept": 425507,
    "divideInteger-cpu-arguments-model-arguments-slope": 118,
    "divideInteger-memory-arguments-intercept": 0,
    "divideInteger-memory-arguments-minimum": 1,
    "divideInteger-memory-arguments-slope": 1,
    "encodeUtf8-cpu-arguments-intercept": 150000,
    "encodeUtf8-cpu-arguments-slope": 1000,
    "encodeUtf8-memory-arguments-intercept": 0,
    "encodeUtf8-memory-arguments-slope": 8,
    "equalsByteString-cpu-arguments-constant": 150000,
    "equalsByteString-cpu-arguments-intercept": 112536,
    "equalsByteString-cpu-arguments-slope": 247,
    "equalsByteString-memory-arguments": 1,
    "equalsData-cpu-arguments-intercept": 150000,
    "equalsData-cpu-arguments-slope": 10000,
    "equalsData-memory-arguments": 1,
    "equalsInteger-cpu-arguments-intercept": 136542,
    "equalsInteger-cpu-arguments-slope": 1326,
    "equalsInteger-memory-arguments": 1,
    "equalsString-cpu-arguments-constant": 1000,
    "equalsString-cpu-arguments-intercept": 150000,
    "equalsString-cpu-arguments-slope": 1000,
    "equalsString-memory-arguments": 1,
    "fstPair-cpu-arguments": 150000,
    "fstPair-memory-arguments": 32,
    "headList-cpu-arguments": 150000,
    "headList-memory-arguments": 32,
    "iData-cpu-arguments": 150000,
    "iData-memory-arguments": 32,
    "ifThenElse-cpu-arguments": 1,
    "ifThenElse-memory-arguments": 1,
    "indexByteString-cpu-arguments": 150000,
    "indexByteString-memory-arguments": 1,
    "lengthOfByteString-cpu-arguments": 150000,
    "lengthOfByteString-memory-arguments": 4,
    "lessThanByteString-cpu-arguments-intercept": 103599,
    "lessThanByteString-cpu-arguments-slope": 248,
    "lessThanByteString-memory-arguments": 1,
    "lessThanEqualsByteString-cpu-arguments-intercept": 103599,
    "lessThanEqualsByteString-cpu-arguments-slope": 248,
    "lessThanEqualsByteString-memory-arguments": 1,
    "lessThanEqualsInteger-cpu-arguments-intercept": 145276,
    "lessThanEqualsInteger-cpu-arguments-slope": 1366,
    "lessThanEqualsInteger-memory-arguments": 1,
    "lessThanInteger-cpu-arguments-intercept": 179690,
    "lessThanInteger-cpu-arguments-slope": 497,
    "lessThanInteger-memory-arguments": 1,
    "listData-cpu-arguments": 150000,
    "listData-memory-arguments": 32,
    "mapData-cpu-arguments": 150000,
    "mapData-memory-arguments": 32,
    "mkCons-cpu-arguments": 150000,
    "mkCons-memory-arguments": 32,
    "mkNilData-cpu-arguments": 150000,
    "mkNilData-memory-arguments": 32,
    "mkNilPairData-cpu-arguments": 150000,
    "mkNilPairData-memory-arguments": 32,
    "mkPairData-cpu-arguments": 150000,
    "mkPairData-memory-arguments": 32,
    "modInteger-cpu-arguments-constant": 148000,
    "modInteger-cpu-arguments-model-arguments-intercept": 425507,
    "modInteger-cpu-arguments-model-arguments-slope": 118,
    "modInteger-memory-arguments-intercept": 0,
    "modInteger-memory-arguments-minimum": 1,
    "modInteger-memory-arguments-slope": 1,
    "multiplyInteger-cpu-arguments-intercept": 61516,
    "multiplyInteger-cpu-arguments-slope": 11218,
    "multiplyInteger-memory-arguments-intercept": 0,
    "multiplyInteger-memory-arguments-slope": 1,
    "nullList-cpu-arguments": 150000,
    "nullList-memory-arguments": 32,
    "quotientInteger-cpu-arguments-constant": 148000,
    "quotientInteger-cpu-arguments-model-arguments-intercept": 425507,
    "quotientInteger-cpu-arguments-model-arguments-slope": 118,
    "quotientInteger-memory-arguments-intercept": 0,
    "quotientInteger-memory-arguments-minimum": 1,
    "quotientInteger-memory-arguments-slope": 1,
    "remainderInteger-cpu-arguments-constant": 148000,
    "remainderInteger-cpu-arguments-model-arguments-intercept": 425507,
    "remainderInteger-cpu-arguments-model-arguments-slope": 118,
    "remainderInteger-memory-arguments-intercept": 0,
    "remainderInteger-memory-arguments-minimum": 1,
    "remainderInteger-memory-arguments-slope": 1,
    "sha2_256-cpu-arguments-intercept": 2_477_736,
    "sha2_256-cpu-arguments-slope": 29175,
    "sha2_256-memory-arguments": 4,
    "sha3_256-cpu-arguments-intercept": 0,
    "sha3_256-cpu-arguments-slope": 82363,
    "sha3_256-memory-arguments": 4,
    "sliceByteString-cpu-arguments-intercept": 150000,
    "sliceByteString-cpu-arguments-slope": 5000,
    "sliceByteString-memory-arguments-intercept": 0,
    "sliceByteString-memory-arguments-slope": 1,
    "sndPair-cpu-arguments": 150000,
    "sndPair-memory-arguments": 32,
    "subtractInteger-cpu-arguments-intercept": 197209,
    "subtractInteger-cpu-arguments-slope": 0,
    "subtractInteger-memory-arguments-intercept": 1,
    "subtractInteger-memory-arguments-slope": 1,
    "tailList-cpu-arguments": 150000,
    "tailList-memory-arguments": 32,
    "trace-cpu-arguments": 150000,
    "trace-memory-arguments": 32,
    "unBData-cpu-arguments": 150000,
    "unBData-memory-arguments": 32,
    "unConstrData-cpu-arguments": 150000,
    "unConstrData-memory-arguments": 32,
    "unIData-cpu-arguments": 150000,
    "unIData-memory-arguments": 32,
    "unListData-cpu-arguments": 150000,
    "unListData-memory-arguments": 32,
    "unMapData-cpu-arguments": 150000,
    "unMapData-memory-arguments": 32,
    "verifySignature-cpu-arguments-intercept": 3_345_831,
    "verifySignature-cpu-arguments-slope": 1,
    "verifySignature-memory-arguments": 1,
]

/// A built-in Plutus V2 cost model: every parameter name, in order, with a fixed set of values.
///
/// ``CostModels`` uses its names for positional values. Read current values from the protocol parameters of the network you use.
public let PLUTUS_V2_COST_MODEL: OrderedDictionary<String, Int64> = [
    "addInteger-cpu-arguments-intercept": 205665,
    "addInteger-cpu-arguments-slope": 812,
    "addInteger-memory-arguments-intercept": 1,
    "addInteger-memory-arguments-slope": 1,
    "appendByteString-cpu-arguments-intercept": 1000,
    "appendByteString-cpu-arguments-slope": 571,
    "appendByteString-memory-arguments-intercept": 0,
    "appendByteString-memory-arguments-slope": 1,
    "appendString-cpu-arguments-intercept": 1000,
    "appendString-cpu-arguments-slope": 24177,
    "appendString-memory-arguments-intercept": 4,
    "appendString-memory-arguments-slope": 1,
    "bData-cpu-arguments": 1000,
    "bData-memory-arguments": 32,
    "blake2b_256-cpu-arguments-intercept": 117366,
    "blake2b_256-cpu-arguments-slope": 10475,
    "blake2b_256-memory-arguments": 4,
    "cekApplyCost-exBudgetCPU": 23000,
    "cekApplyCost-exBudgetMemory": 100,
    "cekBuiltinCost-exBudgetCPU": 23000,
    "cekBuiltinCost-exBudgetMemory": 100,
    "cekConstCost-exBudgetCPU": 23000,
    "cekConstCost-exBudgetMemory": 100,
    "cekDelayCost-exBudgetCPU": 23000,
    "cekDelayCost-exBudgetMemory": 100,
    "cekForceCost-exBudgetCPU": 23000,
    "cekForceCost-exBudgetMemory": 100,
    "cekLamCost-exBudgetCPU": 23000,
    "cekLamCost-exBudgetMemory": 100,
    "cekStartupCost-exBudgetCPU": 100,
    "cekStartupCost-exBudgetMemory": 100,
    "cekVarCost-exBudgetCPU": 23000,
    "cekVarCost-exBudgetMemory": 100,
    "chooseData-cpu-arguments": 19537,
    "chooseData-memory-arguments": 32,
    "chooseList-cpu-arguments": 175354,
    "chooseList-memory-arguments": 32,
    "chooseUnit-cpu-arguments": 46417,
    "chooseUnit-memory-arguments": 4,
    "consByteString-cpu-arguments-intercept": 221973,
    "consByteString-cpu-arguments-slope": 511,
    "consByteString-memory-arguments-intercept": 0,
    "consByteString-memory-arguments-slope": 1,
    "constrData-cpu-arguments": 89141,
    "constrData-memory-arguments": 32,
    "decodeUtf8-cpu-arguments-intercept": 497525,
    "decodeUtf8-cpu-arguments-slope": 14068,
    "decodeUtf8-memory-arguments-intercept": 4,
    "decodeUtf8-memory-arguments-slope": 2,
    "divideInteger-cpu-arguments-constant": 196500,
    "divideInteger-cpu-arguments-model-arguments-intercept": 453240,
    "divideInteger-cpu-arguments-model-arguments-slope": 220,
    "divideInteger-memory-arguments-intercept": 0,
    "divideInteger-memory-arguments-minimum": 1,
    "divideInteger-memory-arguments-slope": 1,
    "encodeUtf8-cpu-arguments-intercept": 1000,
    "encodeUtf8-cpu-arguments-slope": 28662,
    "encodeUtf8-memory-arguments-intercept": 4,
    "encodeUtf8-memory-arguments-slope": 2,
    "equalsByteString-cpu-arguments-constant": 245000,
    "equalsByteString-cpu-arguments-intercept": 216773,
    "equalsByteString-cpu-arguments-slope": 62,
    "equalsByteString-memory-arguments": 1,
    "equalsData-cpu-arguments-intercept": 1_060_367,
    "equalsData-cpu-arguments-slope": 12586,
    "equalsData-memory-arguments": 1,
    "equalsInteger-cpu-arguments-intercept": 208512,
    "equalsInteger-cpu-arguments-slope": 421,
    "equalsInteger-memory-arguments": 1,
    "equalsString-cpu-arguments-constant": 187000,
    "equalsString-cpu-arguments-intercept": 1000,
    "equalsString-cpu-arguments-slope": 52998,
    "equalsString-memory-arguments": 1,
    "fstPair-cpu-arguments": 80436,
    "fstPair-memory-arguments": 32,
    "headList-cpu-arguments": 43249,
    "headList-memory-arguments": 32,
    "iData-cpu-arguments": 1000,
    "iData-memory-arguments": 32,
    "ifThenElse-cpu-arguments": 80556,
    "ifThenElse-memory-arguments": 1,
    "indexByteString-cpu-arguments": 57667,
    "indexByteString-memory-arguments": 4,
    "lengthOfByteString-cpu-arguments": 1000,
    "lengthOfByteString-memory-arguments": 10,
    "lessThanByteString-cpu-arguments-intercept": 197145,
    "lessThanByteString-cpu-arguments-slope": 156,
    "lessThanByteString-memory-arguments": 1,
    "lessThanEqualsByteString-cpu-arguments-intercept": 197145,
    "lessThanEqualsByteString-cpu-arguments-slope": 156,
    "lessThanEqualsByteString-memory-arguments": 1,
    "lessThanEqualsInteger-cpu-arguments-intercept": 204924,
    "lessThanEqualsInteger-cpu-arguments-slope": 473,
    "lessThanEqualsInteger-memory-arguments": 1,
    "lessThanInteger-cpu-arguments-intercept": 208896,
    "lessThanInteger-cpu-arguments-slope": 511,
    "lessThanInteger-memory-arguments": 1,
    "listData-cpu-arguments": 52467,
    "listData-memory-arguments": 32,
    "mapData-cpu-arguments": 64832,
    "mapData-memory-arguments": 32,
    "mkCons-cpu-arguments": 65493,
    "mkCons-memory-arguments": 32,
    "mkNilData-cpu-arguments": 22558,
    "mkNilData-memory-arguments": 32,
    "mkNilPairData-cpu-arguments": 16563,
    "mkNilPairData-memory-arguments": 32,
    "mkPairData-cpu-arguments": 76511,
    "mkPairData-memory-arguments": 32,
    "modInteger-cpu-arguments-constant": 196500,
    "modInteger-cpu-arguments-model-arguments-intercept": 453240,
    "modInteger-cpu-arguments-model-arguments-slope": 220,
    "modInteger-memory-arguments-intercept": 0,
    "modInteger-memory-arguments-minimum": 1,
    "modInteger-memory-arguments-slope": 1,
    "multiplyInteger-cpu-arguments-intercept": 69522,
    "multiplyInteger-cpu-arguments-slope": 11687,
    "multiplyInteger-memory-arguments-intercept": 0,
    "multiplyInteger-memory-arguments-slope": 1,
    "nullList-cpu-arguments": 60091,
    "nullList-memory-arguments": 32,
    "quotientInteger-cpu-arguments-constant": 196500,
    "quotientInteger-cpu-arguments-model-arguments-intercept": 453240,
    "quotientInteger-cpu-arguments-model-arguments-slope": 220,
    "quotientInteger-memory-arguments-intercept": 0,
    "quotientInteger-memory-arguments-minimum": 1,
    "quotientInteger-memory-arguments-slope": 1,
    "remainderInteger-cpu-arguments-constant": 196500,
    "remainderInteger-cpu-arguments-model-arguments-intercept": 453240,
    "remainderInteger-cpu-arguments-model-arguments-slope": 220,
    "remainderInteger-memory-arguments-intercept": 0,
    "remainderInteger-memory-arguments-minimum": 1,
    "remainderInteger-memory-arguments-slope": 1,
    "serialiseData-cpu-arguments-intercept": 1_159_724,
    "serialiseData-cpu-arguments-slope": 392670,
    "serialiseData-memory-arguments-intercept": 0,
    "serialiseData-memory-arguments-slope": 2,
    "sha2_256-cpu-arguments-intercept": 806990,
    "sha2_256-cpu-arguments-slope": 30482,
    "sha2_256-memory-arguments": 4,
    "sha3_256-cpu-arguments-intercept": 1_927_926,
    "sha3_256-cpu-arguments-slope": 82523,
    "sha3_256-memory-arguments": 4,
    "sliceByteString-cpu-arguments-intercept": 265318,
    "sliceByteString-cpu-arguments-slope": 0,
    "sliceByteString-memory-arguments-intercept": 4,
    "sliceByteString-memory-arguments-slope": 0,
    "sndPair-cpu-arguments": 85931,
    "sndPair-memory-arguments": 32,
    "subtractInteger-cpu-arguments-intercept": 205665,
    "subtractInteger-cpu-arguments-slope": 812,
    "subtractInteger-memory-arguments-intercept": 1,
    "subtractInteger-memory-arguments-slope": 1,
    "tailList-cpu-arguments": 41182,
    "tailList-memory-arguments": 32,
    "trace-cpu-arguments": 212342,
    "trace-memory-arguments": 32,
    "unBData-cpu-arguments": 31220,
    "unBData-memory-arguments": 32,
    "unConstrData-cpu-arguments": 32696,
    "unConstrData-memory-arguments": 32,
    "unIData-cpu-arguments": 43357,
    "unIData-memory-arguments": 32,
    "unListData-cpu-arguments": 32247,
    "unListData-memory-arguments": 32,
    "unMapData-cpu-arguments": 38314,
    "unMapData-memory-arguments": 32,
    "verifyEcdsaSecp256k1Signature-cpu-arguments": 20_000_000_000,
    "verifyEcdsaSecp256k1Signature-memory-arguments": 20_000_000_000,
    "verifyEd25519Signature-cpu-arguments-intercept": 9_462_713,
    "verifyEd25519Signature-cpu-arguments-slope": 1021,
    "verifyEd25519Signature-memory-arguments": 10,
    "verifySchnorrSecp256k1Signature-cpu-arguments-intercept": 20_000_000_000,
    "verifySchnorrSecp256k1Signature-cpu-arguments-slope": 0,
    "verifySchnorrSecp256k1Signature-memory-arguments": 20_000_000_000,
]

/// A built-in Plutus V3 cost model: every parameter name, in order, with a fixed set of values.
///
/// ``CostModels`` uses its names for positional values. Read current values from the protocol parameters of the network you use.
public let PLUTUS_V3_COST_MODEL: OrderedDictionary<String, Int64> = [
    "addInteger-cpu-arguments-intercept": 100788,
    "addInteger-cpu-arguments-slope": 420,
    "addInteger-memory-arguments-intercept": 1,
    "addInteger-memory-arguments-slope": 1,
    "appendByteString-cpu-arguments-intercept": 1000,
    "appendByteString-cpu-arguments-slope": 173,
    "appendByteString-memory-arguments-intercept": 0,
    "appendByteString-memory-arguments-slope": 1,
    "appendString-cpu-arguments-intercept": 1000,
    "appendString-cpu-arguments-slope": 59957,
    "appendString-memory-arguments-intercept": 4,
    "appendString-memory-arguments-slope": 1,
    "bData-cpu-arguments": 11183,
    "bData-memory-arguments": 32,
    "blake2b_256-cpu-arguments-intercept": 201305,
    "blake2b_256-cpu-arguments-slope": 8356,
    "blake2b_256-memory-arguments": 4,
    "cekApplyCost-exBudgetCPU": 16000,
    "cekApplyCost-exBudgetMemory": 100,
    "cekBuiltinCost-exBudgetCPU": 16000,
    "cekBuiltinCost-exBudgetMemory": 100,
    "cekConstCost-exBudgetCPU": 16000,
    "cekConstCost-exBudgetMemory": 100,
    "cekDelayCost-exBudgetCPU": 16000,
    "cekDelayCost-exBudgetMemory": 100,
    "cekForceCost-exBudgetCPU": 16000,
    "cekForceCost-exBudgetMemory": 100,
    "cekLamCost-exBudgetCPU": 16000,
    "cekLamCost-exBudgetMemory": 100,
    "cekStartupCost-exBudgetCPU": 100,
    "cekStartupCost-exBudgetMemory": 100,
    "cekVarCost-exBudgetCPU": 16000,
    "cekVarCost-exBudgetMemory": 100,
    "chooseData-cpu-arguments": 94375,
    "chooseData-memory-arguments": 32,
    "chooseList-cpu-arguments": 132994,
    "chooseList-memory-arguments": 32,
    "chooseUnit-cpu-arguments": 61462,
    "chooseUnit-memory-arguments": 4,
    "consByteString-cpu-arguments-intercept": 72010,
    "consByteString-cpu-arguments-slope": 178,
    "consByteString-memory-arguments-intercept": 0,
    "consByteString-memory-arguments-slope": 1,
    "constrData-cpu-arguments": 22151,
    "constrData-memory-arguments": 32,
    "decodeUtf8-cpu-arguments-intercept": 91189,
    "decodeUtf8-cpu-arguments-slope": 769,
    "decodeUtf8-memory-arguments-intercept": 4,
    "decodeUtf8-memory-arguments-slope": 2,
    "divideInteger-cpu-arguments-constant": 85848,
    "divideInteger-cpu-arguments-model-arguments-c00": 123203,
    "divideInteger-cpu-arguments-model-arguments-c01": 7305,
    "divideInteger-cpu-arguments-model-arguments-c02": -900,
    "divideInteger-cpu-arguments-model-arguments-c10": 1716,
    "divideInteger-cpu-arguments-model-arguments-c11": 549,
    "divideInteger-cpu-arguments-model-arguments-c20": 57,
    "divideInteger-cpu-arguments-model-arguments-minimum": 85848,
    "divideInteger-memory-arguments-intercept": 0,
    "divideInteger-memory-arguments-minimum": 1,
    "divideInteger-memory-arguments-slope": 1,
    "encodeUtf8-cpu-arguments-intercept": 1000,
    "encodeUtf8-cpu-arguments-slope": 42921,
    "encodeUtf8-memory-arguments-intercept": 4,
    "encodeUtf8-memory-arguments-slope": 2,
    "equalsByteString-cpu-arguments-constant": 24548,
    "equalsByteString-cpu-arguments-intercept": 29498,
    "equalsByteString-cpu-arguments-slope": 38,
    "equalsByteString-memory-arguments": 1,
    "equalsData-cpu-arguments-intercept": 898148,
    "equalsData-cpu-arguments-slope": 27279,
    "equalsData-memory-arguments": 1,
    "equalsInteger-cpu-arguments-intercept": 51775,
    "equalsInteger-cpu-arguments-slope": 558,
    "equalsInteger-memory-arguments": 1,
    "equalsString-cpu-arguments-constant": 39184,
    "equalsString-cpu-arguments-intercept": 1000,
    "equalsString-cpu-arguments-slope": 60594,
    "equalsString-memory-arguments": 1,
    "fstPair-cpu-arguments": 141895,
    "fstPair-memory-arguments": 32,
    "headList-cpu-arguments": 83150,
    "headList-memory-arguments": 32,
    "iData-cpu-arguments": 15299,
    "iData-memory-arguments": 32,
    "ifThenElse-cpu-arguments": 76049,
    "ifThenElse-memory-arguments": 1,
    "indexByteString-cpu-arguments": 13169,
    "indexByteString-memory-arguments": 4,
    "lengthOfByteString-cpu-arguments": 22100,
    "lengthOfByteString-memory-arguments": 10,
    "lessThanByteString-cpu-arguments-intercept": 28999,
    "lessThanByteString-cpu-arguments-slope": 74,
    "lessThanByteString-memory-arguments": 1,
    "lessThanEqualsByteString-cpu-arguments-intercept": 28999,
    "lessThanEqualsByteString-cpu-arguments-slope": 74,
    "lessThanEqualsByteString-memory-arguments": 1,
    "lessThanEqualsInteger-cpu-arguments-intercept": 43285,
    "lessThanEqualsInteger-cpu-arguments-slope": 552,
    "lessThanEqualsInteger-memory-arguments": 1,
    "lessThanInteger-cpu-arguments-intercept": 44749,
    "lessThanInteger-cpu-arguments-slope": 541,
    "lessThanInteger-memory-arguments": 1,
    "listData-cpu-arguments": 33852,
    "listData-memory-arguments": 32,
    "mapData-cpu-arguments": 68246,
    "mapData-memory-arguments": 32,
    "mkCons-cpu-arguments": 72362,
    "mkCons-memory-arguments": 32,
    "mkNilData-cpu-arguments": 7243,
    "mkNilData-memory-arguments": 32,
    "mkNilPairData-cpu-arguments": 7391,
    "mkNilPairData-memory-arguments": 32,
    "mkPairData-cpu-arguments": 11546,
    "mkPairData-memory-arguments": 32,
    "modInteger-cpu-arguments-constant": 85848,
    "modInteger-cpu-arguments-model-arguments-c00": 123203,
    "modInteger-cpu-arguments-model-arguments-c01": 7305,
    "modInteger-cpu-arguments-model-arguments-c02": -900,
    "modInteger-cpu-arguments-model-arguments-c10": 1716,
    "modInteger-cpu-arguments-model-arguments-c11": 549,
    "modInteger-cpu-arguments-model-arguments-c20": 57,
    "modInteger-cpu-arguments-model-arguments-minimum": 85848,
    "modInteger-memory-arguments-intercept": 0,
    "modInteger-memory-arguments-slope": 1,
    "multiplyInteger-cpu-arguments-intercept": 90434,
    "multiplyInteger-cpu-arguments-slope": 519,
    "multiplyInteger-memory-arguments-intercept": 0,
    "multiplyInteger-memory-arguments-slope": 1,
    "nullList-cpu-arguments": 74433,
    "nullList-memory-arguments": 32,
    "quotientInteger-cpu-arguments-constant": 85848,
    "quotientInteger-cpu-arguments-model-arguments-c00": 123203,
    "quotientInteger-cpu-arguments-model-arguments-c01": 7305,
    "quotientInteger-cpu-arguments-model-arguments-c02": -900,
    "quotientInteger-cpu-arguments-model-arguments-c10": 1716,
    "quotientInteger-cpu-arguments-model-arguments-c11": 549,
    "quotientInteger-cpu-arguments-model-arguments-c20": 57,
    "quotientInteger-cpu-arguments-model-arguments-minimum": 85848,
    "quotientInteger-memory-arguments-intercept": 0,
    "quotientInteger-memory-arguments-slope": 1,
    "remainderInteger-cpu-arguments-constant": 1,
    "remainderInteger-cpu-arguments-model-arguments-c00": 85848,
    "remainderInteger-cpu-arguments-model-arguments-c01": 123203,
    "remainderInteger-cpu-arguments-model-arguments-c02": 7305,
    "remainderInteger-cpu-arguments-model-arguments-c10": -900,
    "remainderInteger-cpu-arguments-model-arguments-c11": 1716,
    "remainderInteger-cpu-arguments-model-arguments-c20": 549,
    "remainderInteger-cpu-arguments-model-arguments-minimum": 57,
    "remainderInteger-memory-arguments-intercept": 85848,
    "remainderInteger-memory-arguments-minimum": 0,
    "remainderInteger-memory-arguments-slope": 1,
    "serialiseData-cpu-arguments-intercept": 955506,
    "serialiseData-cpu-arguments-slope": 213312,
    "serialiseData-memory-arguments-intercept": 0,
    "serialiseData-memory-arguments-slope": 2,
    "sha2_256-cpu-arguments-intercept": 270652,
    "sha2_256-cpu-arguments-slope": 22588,
    "sha2_256-memory-arguments": 4,
    "sha3_256-cpu-arguments-intercept": 1_457_325,
    "sha3_256-cpu-arguments-slope": 64566,
    "sha3_256-memory-arguments": 4,
    "sliceByteString-cpu-arguments-intercept": 20467,
    "sliceByteString-cpu-arguments-slope": 1,
    "sliceByteString-memory-arguments-intercept": 4,
    "sliceByteString-memory-arguments-slope": 0,
    "sndPair-cpu-arguments": 141992,
    "sndPair-memory-arguments": 32,
    "subtractInteger-cpu-arguments-intercept": 100788,
    "subtractInteger-cpu-arguments-slope": 420,
    "subtractInteger-memory-arguments-intercept": 1,
    "subtractInteger-memory-arguments-slope": 1,
    "tailList-cpu-arguments": 81663,
    "tailList-memory-arguments": 32,
    "trace-cpu-arguments": 59498,
    "trace-memory-arguments": 32,
    "unBData-cpu-arguments": 20142,
    "unBData-memory-arguments": 32,
    "unConstrData-cpu-arguments": 24588,
    "unConstrData-memory-arguments": 32,
    "unIData-cpu-arguments": 20744,
    "unIData-memory-arguments": 32,
    "unListData-cpu-arguments": 25933,
    "unListData-memory-arguments": 32,
    "unMapData-cpu-arguments": 24623,
    "unMapData-memory-arguments": 32,
    "verifyEcdsaSecp256k1Signature-cpu-arguments": 43_053_543,
    "verifyEcdsaSecp256k1Signature-memory-arguments": 10,
    "verifyEd25519Signature-cpu-arguments-intercept": 53_384_111,
    "verifyEd25519Signature-cpu-arguments-slope": 14333,
    "verifyEd25519Signature-memory-arguments": 10,
    "verifySchnorrSecp256k1Signature-cpu-arguments-intercept": 43_574_283,
    "verifySchnorrSecp256k1Signature-cpu-arguments-slope": 26308,
    "verifySchnorrSecp256k1Signature-memory-arguments": 10,
    "cekConstrCost-exBudgetCPU": 16000,
    "cekConstrCost-exBudgetMemory": 100,
    "cekCaseCost-exBudgetCPU": 16000,
    "cekCaseCost-exBudgetMemory": 100,
    "bls12_381_G1_add-cpu-arguments": 962335,
    "bls12_381_G1_add-memory-arguments": 18,
    "bls12_381_G1_compress-cpu-arguments": 2_780_678,
    "bls12_381_G1_compress-memory-arguments": 6,
    "bls12_381_G1_equal-cpu-arguments": 442008,
    "bls12_381_G1_equal-memory-arguments": 1,
    "bls12_381_G1_hashToGroup-cpu-arguments-intercept": 52_538_055,
    "bls12_381_G1_hashToGroup-cpu-arguments-slope": 3756,
    "bls12_381_G1_hashToGroup-memory-arguments": 18,
    "bls12_381_G1_neg-cpu-arguments": 267929,
    "bls12_381_G1_neg-memory-arguments": 18,
    "bls12_381_G1_scalarMul-cpu-arguments-intercept": 76_433_006,
    "bls12_381_G1_scalarMul-cpu-arguments-slope": 8868,
    "bls12_381_G1_scalarMul-memory-arguments": 18,
    "bls12_381_G1_uncompress-cpu-arguments": 52_948_122,
    "bls12_381_G1_uncompress-memory-arguments": 18,
    "bls12_381_G2_add-cpu-arguments": 1_995_836,
    "bls12_381_G2_add-memory-arguments": 36,
    "bls12_381_G2_compress-cpu-arguments": 3_227_919,
    "bls12_381_G2_compress-memory-arguments": 12,
    "bls12_381_G2_equal-cpu-arguments": 901022,
    "bls12_381_G2_equal-memory-arguments": 1,
    "bls12_381_G2_hashToGroup-cpu-arguments-intercept": 166_917_843,
    "bls12_381_G2_hashToGroup-cpu-arguments-slope": 4307,
    "bls12_381_G2_hashToGroup-memory-arguments": 36,
    "bls12_381_G2_neg-cpu-arguments": 284546,
    "bls12_381_G2_neg-memory-arguments": 36,
    "bls12_381_G2_scalarMul-cpu-arguments-intercept": 158_221_314,
    "bls12_381_G2_scalarMul-cpu-arguments-slope": 26549,
    "bls12_381_G2_scalarMul-memory-arguments": 36,
    "bls12_381_G2_uncompress-cpu-arguments": 74_698_472,
    "bls12_381_G2_uncompress-memory-arguments": 36,
    "bls12_381_finalVerify-cpu-arguments": 333_849_714,
    "bls12_381_finalVerify-memory-arguments": 1,
    "bls12_381_millerLoop-cpu-arguments": 254_006_273,
    "bls12_381_millerLoop-memory-arguments": 72,
    "bls12_381_mulMlResult-cpu-arguments": 2_174_038,
    "bls12_381_mulMlResult-memory-arguments": 72,
    "keccak_256-cpu-arguments-intercept": 2_261_318,
    "keccak_256-cpu-arguments-slope": 64571,
    "keccak_256-memory-arguments": 4,
    "blake2b_224-cpu-arguments-intercept": 207616,
    "blake2b_224-cpu-arguments-slope": 8310,
    "blake2b_224-memory-arguments": 4,
    "integerToByteString-cpu-arguments-c0": 1_293_828,
    "integerToByteString-cpu-arguments-c1": 28716,
    "integerToByteString-cpu-arguments-c2": 63,
    "integerToByteString-memory-arguments-intercept": 0,
    "integerToByteString-memory-arguments-slope": 1,
    "byteStringToInteger-cpu-arguments-c0": 1_006_041,
    "byteStringToInteger-cpu-arguments-c1": 43623,
    "byteStringToInteger-cpu-arguments-c2": 251,
    "byteStringToInteger-memory-arguments-intercept": 0,
    "byteStringToInteger-memory-arguments-slope": 1,
    "andByteString-cpu-arguments-intercept": 100181,
    "andByteString-cpu-arguments-slope1": 726,
    "andByteString-cpu-arguments-slope2": 719,
    "andByteString-memory-arguments-intercept": 0,
    "andByteString-memory-arguments-slope": 1,
    "orByteString-cpu-arguments-intercept": 100181,
    "orByteString-cpu-arguments-slope1": 726,
    "orByteString-cpu-arguments-slope2": 719,
    "orByteString-memory-arguments-intercept": 0,
    "orByteString-memory-arguments-slope": 1,
    "xorByteString-cpu-arguments-intercept": 100181,
    "xorByteString-cpu-arguments-slope1": 726,
    "xorByteString-cpu-arguments-slope2": 719,
    "xorByteString-memory-arguments-intercept": 0,
    "xorByteString-memory-arguments-slope": 1,
    "complementByteString-cpu-arguments-intercept": 107878,
    "complementByteString-cpu-arguments-slope": 680,
    "complementByteString-memory-arguments-intercept": 0,
    "complementByteString-memory-arguments-slope": 1,
    "readBit-cpu-arguments": 95336,
    "readBit-memory-arguments": 1,
    "writeBits-cpu-arguments-intercept": 281145,
    "writeBits-cpu-arguments-slope": 18848,
    "writeBits-memory-arguments-intercept": 0,
    "writeBits-memory-arguments-slope": 1,
    "replicateByte-cpu-arguments-intercept": 180194,
    "replicateByte-cpu-arguments-slope": 159,
    "replicateByte-memory-arguments-intercept": 1,
    "replicateByte-memory-arguments-slope": 1,
    "shiftByteString-cpu-arguments-intercept": 158519,
    "shiftByteString-cpu-arguments-slope": 8942,
    "shiftByteString-memory-arguments-intercept": 0,
    "shiftByteString-memory-arguments-slope": 1,
    "rotateByteString-cpu-arguments-intercept": 159378,
    "rotateByteString-cpu-arguments-slope": 8813,
    "rotateByteString-memory-arguments-intercept": 0,
    "rotateByteString-memory-arguments-slope": 1,
    "countSetBits-cpu-arguments-intercept": 107490,
    "countSetBits-cpu-arguments-slope": 3298,
    "countSetBits-memory-arguments": 1,
    "findFirstSetBit-cpu-arguments-intercept": 106057,
    "findFirstSetBit-cpu-arguments-slope": 655,
    "findFirstSetBit-memory-arguments": 1,
    "ripemd_160-cpu-arguments-intercept": 1_964_219,
    "ripemd_160-cpu-arguments-slope": 24520,
    "ripemd_160-memory-arguments": 3,
]
