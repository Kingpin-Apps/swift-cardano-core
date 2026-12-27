import Foundation
import CBORCodable
import CryptoSwift
import OrderedCollections
import SwiftBase58

// MARK: - ByronAddressType

/// The sub-type of a Byron era address.
public enum ByronAddressType: Int, Sendable, CaseIterable {
    /// Standard public key address.
    case pubKey = 0
    /// Script address.
    case script = 1
    /// Redemption address (used during the ADA voucher redemption period).
    case redeem = 2
}

extension ByronAddressType: CustomStringConvertible {
    public var description: String {
        switch self {
        case .pubKey: return "pubKey"
        case .script: return "script"
        case .redeem: return "redeem"
        }
    }
}

// MARK: - ByronAddressAttributes

/// Optional metadata embedded in a Byron address.
///
/// Corresponds to the `HD_address_attributes` map in CIP-0019.
public struct ByronAddressAttributes: Equatable, Sendable {
    /// Encrypted HD derivation path (attribute key 1).
    /// Stored as opaque bytes; decryption requires the root key.
    public let derivationPath: Data?

    /// Protocol magic number (attribute key 2).
    /// Present for testnet addresses; absent for mainnet.
    public let protocolMagic: UInt32?

    /// Creates Byron address attributes.
    /// - Parameters:
    ///   - derivationPath: The encrypted HD derivation path, or `nil` for none.
    ///   - protocolMagic: The protocol magic of a test network, or `nil` for mainnet.
    public init(derivationPath: Data? = nil, protocolMagic: UInt32? = nil) {
        self.derivationPath = derivationPath
        self.protocolMagic = protocolMagic
    }
}

// MARK: - ByronAddress

/// A Cardano Byron era address.
///
/// Byron addresses have the following structure, per [CIP-0019](https://github.com/cardano-foundation/CIPs/tree/master/CIP-0019):
///
/// - **On-chain / `toBytes()`**: raw CBOR encoding of `[payload_bytes, crc32_uint]`
/// - **Human-readable / `toBase58()`**: Base58 encoding of the on-chain bytes
/// - **payload_bytes**: CBOR encoding of `[root_28bytes, attributes_map, address_type_int]`
///
/// Network is inferred from attributes: mainnet if `protocolMagic` is absent, testnet if present.
public struct ByronAddress: CBORSerializable, CustomStringConvertible, Equatable, Hashable, Sendable {

    // MARK: Public Properties

    /// 28-byte Blake2b-224 root key hash.
    public let root: Data

    /// Byron address attributes (HD derivation path, protocol magic).
    public let attributes: ByronAddressAttributes

    /// Byron address sub-type (pubKey, script, or redeem).
    public let byronType: ByronAddressType

    /// Network inferred from `attributes.protocolMagic`.
    /// Mainnet if nil, testnet if present.
    public var network: NetworkId {
        attributes.protocolMagic != nil ? .testnet : .mainnet
    }

    /// How many bytes its attributes take, as the ledger measures them: the
    /// derivation path without its CBOR header, and the value of each attribute
    /// that is neither the path nor the protocol magic.
    ///
    /// The ledger refuses an output to an address where this is over 64.
    public let attributesSize: Int

    // MARK: Private Storage

    /// Pre-computed raw CBOR bytes — returned by `toBytes()` without re-encoding.
    private let _rawBytes: Data

    // MARK: - Designated Initialiser (Private)

    private init(
        root: Data,
        attributes: ByronAddressAttributes,
        byronType: ByronAddressType,
        attributesSize: Int,
        rawBytes: Data
    ) {
        self.attributesSize = attributesSize
        self.root = root
        self.attributes = attributes
        self.byronType = byronType
        self._rawBytes = rawBytes
    }

    // MARK: - CBORSerializable

    /// Initialise a `ByronAddress` from a `Primitive`.
    ///
    /// Accepted forms:
    /// - `.string(base58String)` — Base58-encoded Byron address (human-readable form).
    /// - `.bytes(cborData)` — Raw CBOR bytes as stored on-chain.
    ///
    /// - Throws: `CardanoCoreError.decodingError` if Base58 decoding fails.
    /// - Throws: `CardanoCoreError.deserializeError` if the CBOR structure is invalid.
    /// - Throws: `CardanoCoreError.deserializeError` if the CRC32 checksum does not match.
    public init(from primitive: Primitive) throws {
        let rawBytes: Data

        switch primitive {
        case .string(let base58String):
            guard let decoded = Base58.base58Decode(base58String), !decoded.isEmpty else {
                throw CardanoCoreError.decodingError(
                    "Failed to Base58-decode Byron address: \(base58String)"
                )
            }
            rawBytes = Data(decoded)
        case .bytes(let data):
            rawBytes = data
        default:
            throw CardanoCoreError.valueError(
                "Byron address must be initialised from .bytes (CBOR) or .string (Base58)"
            )
        }

        // ── Outer CBOR: [payload_bytes, crc32_uint] ──────────────────────────────
        let outerCBOR: CBOR
        do {
            outerCBOR = try CBORDecoder.ledger().decode(CBOR.self, from: rawBytes)
        } catch {
            throw CardanoCoreError.deserializeError(
                "Could not CBOR-decode Byron address: \(error)"
            )
        }

        guard case .array(let outer) = outerCBOR, outer.count == 2 else {
            throw CardanoCoreError.deserializeError(
                "Byron address outer CBOR must be a 2-element array [payload, crc32]"
            )
        }

        // outer[0] is either a plain byteString (synthetic) or tag(24, byteString)
        // CIP-0019 on-chain addresses use CBOR tag 24 ("encoded CBOR data item").
        let payloadBytes: Data
        switch outer[0] {
        case .byteString(let bytes):
            payloadBytes = bytes
        case .tagged(_, let inner):
            guard case .byteString(let bytes) = inner else {
                throw CardanoCoreError.deserializeError(
                    "Byron address outer[0] tagged value must contain a byte string (payload)"
                )
            }
            payloadBytes = bytes
        default:
            throw CardanoCoreError.deserializeError(
                "Byron address outer[0] must be a byte string or tagged byte string (payload)"
            )
        }

        guard case .unsignedInt(let storedCRC) = outer[1] else {
            throw CardanoCoreError.deserializeError(
                "Byron address outer[1] must be an unsigned integer (CRC32)"
            )
        }

        // ── CRC32 verification ────────────────────────────────────────────────────
        let computedCRC = Checksum.crc32(Array(payloadBytes))
        // The CRC is a u32; a larger value cannot match.
        guard UInt64(computedCRC) == storedCRC else {
            throw CardanoCoreError.deserializeError(
                "Byron address CRC32 mismatch: stored \(storedCRC), computed \(computedCRC)"
            )
        }

        // ── Inner CBOR: [root_bytes, attributes_map, address_type_uint] ──────────
        let innerCBOR: CBOR
        do {
            innerCBOR = try CBORDecoder.ledger().decode(CBOR.self, from: payloadBytes)
        } catch {
            throw CardanoCoreError.deserializeError(
                "Could not CBOR-decode Byron address payload: \(error)"
            )
        }

        guard case .array(let inner) = innerCBOR, inner.count == 3 else {
            throw CardanoCoreError.deserializeError(
                "Byron address payload must be a 3-element array [root, attributes, type]"
            )
        }

        // Root key hash — exactly 28 bytes
        guard case .byteString(let rootData) = inner[0], rootData.count == 28 else {
            throw CardanoCoreError.deserializeError(
                "Byron address root must be exactly 28 bytes"
            )
        }

        // Attributes map — both keys are optional per the CDDL
        var derivationPath: Data? = nil
        var protocolMagic: UInt32? = nil
        var unknownSize = 0

        let attrElements: [(key: CBOR, value: CBOR)]
        switch inner[1] {
        case .map(let m):          attrElements = m.elements.map { ($0.key, $0.value) }
        case .indefiniteMap(let m): attrElements = m.elements.map { ($0.key, $0.value) }
        default:                   attrElements = []
        }

        for (key, value) in attrElements {
            guard case .unsignedInt(let k) = key,
                  case .byteString(let v) = value else { continue }
            switch k {
            case 1:
                // Derivation path — stored as opaque bytes (CBOR-encoded HD root)
                derivationPath = v
            case 2:
                // Protocol magic — stored as bytes containing a CBOR-encoded uint
                // — a Word32, as the Byron ledger reads it.
                guard case .unsignedInt(let magic) = try CBORDecoder.ledger().decode(CBOR.self, from: v),
                      let narrowed = UInt32(exactly: magic) else {
                    throw CardanoCoreError.deserializeError("Invalid Byron address protocol magic")
                }
                protocolMagic = narrowed
            default:
                // Unknown attributes are ignored per CIP-0019, except that
                // the ledger limits their size.
                unknownSize += v.count
            }
        }

        // Address sub-type
        guard case .unsignedInt(let typeInt) = inner[2],
              let typeValue = Int(exactly: typeInt),
              let byronType = ByronAddressType(rawValue: typeValue) else {
            throw CardanoCoreError.deserializeError(
                "Byron address type must be 0 (pubKey), 1 (script), or 2 (redeem)"
            )
        }

        self.init(
            root: rootData,
            attributes: ByronAddressAttributes(
                derivationPath: derivationPath,
                protocolMagic: protocolMagic
            ),
            byronType: byronType,
            attributesSize: Self.payloadSize(of: derivationPath) + unknownSize,
            rawBytes: rawBytes
        )
    }

    /// The length of the byte string that a derivation path attribute holds, or
    /// of the attribute when it holds something else.
    private static func payloadSize(of derivationPath: Data?) -> Int {
        guard let derivationPath else { return 0 }
        if case .byteString(let payload)? = try? CBORDecoder.ledger().decode(
            CBOR.self, from: derivationPath) {
            return payload.count
        }
        return derivationPath.count
    }

    public func toPrimitive() -> Primitive {
        .bytes(toBytes())
    }

    // Override Codable to decode/encode as raw bytes, matching the Address pattern.
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let data = try container.decode(Data.self)
        try self.init(from: .bytes(data))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(toBytes())
    }

    // MARK: - Serialisation

    /// Raw CBOR bytes as stored on-chain: `CBOR([payload_bytes, crc32_uint])`.
    public func toBytes() -> Data {
        _rawBytes
    }

    /// Base58 representation of the on-chain bytes (human-readable form).
    public func toBase58() -> String {
        Base58.base58Encode(Array(_rawBytes))
    }

    /// Convenience factory: parse a Base58-encoded Byron address string.
    public static func fromBase58(_ string: String) throws -> ByronAddress {
        try ByronAddress(from: .string(string))
    }

    // MARK: - Construction (provisions for future full support)

    /// Create a `ByronAddress` from its decoded components.
    ///
    /// This encodes the components into valid CBOR and computes the CRC32 checksum,
    /// producing a fully round-trippable address. It is intended for testing and
    /// lightweight address construction.
    ///
    /// > Note: Full Byron address construction from a signing key (deriving the root
    /// > hash from a key pair and encrypting the HD derivation path) is not yet
    /// > implemented. That requires key-derivation logic beyond the scope of this method.
    ///
    /// - Parameters:
    ///   - root: A 28-byte Blake2b-224 root key hash.
    ///   - attributes: Optional HD derivation path and/or protocol magic.
    ///   - byronType: Address sub-type (default: `.pubKey`).
    /// - Throws: `CardanoCoreError.invalidAddressInputError` if `root` is not 28 bytes.
    /// - Throws: Encoding errors if CBOR serialisation fails.
    public static func create(
        root: Data,
        attributes: ByronAddressAttributes = ByronAddressAttributes(),
        byronType: ByronAddressType = .pubKey
    ) throws -> ByronAddress {
        guard root.count == 28 else {
            throw CardanoCoreError.invalidAddressInputError(
                "Byron address root must be exactly 28 bytes, got \(root.count)"
            )
        }

        // Build the attributes CBOR map
        var attrEntries: [(key: CBOR, value: CBOR)] = []
        if let dp = attributes.derivationPath {
            attrEntries.append((.unsignedInt(1), .byteString(dp)))
        }
        if let pm = attributes.protocolMagic {
            // Protocol magic is stored as bytes containing a CBOR-encoded uint
            let pmBytes = try CBOREncoder().encode(CBOR.unsignedInt(UInt64(pm)))
            attrEntries.append((.unsignedInt(2), .byteString(pmBytes)))
        }
        let attrMap = CBOR.map(
            OrderedDictionary(uniqueKeysWithValues: attrEntries)
        )

        // Encode inner payload: [root, attributes, type]
        let innerCBOR = CBOR.array([
            .byteString(root),
            attrMap,
            .unsignedInt(UInt64(byronType.rawValue))
        ])
        let payloadBytes = try CBOREncoder().encode(innerCBOR)

        // Compute CRC32 of the payload
        let crc32 = Checksum.crc32(Array(payloadBytes))

        // Encode outer structure: [tag(24, payload_bytes), crc32]
        // Per CIP-0019 and the Cardano on-chain format, the payload is wrapped in
        // CBOR tag 24 ("encoded CBOR data item") before being placed in the array.
        let outerCBOR = CBOR.array([
            // Tag 24 = "encoded CBOR data item" (RFC 8949).
            .tagged(24, .byteString(payloadBytes)),
            .unsignedInt(UInt64(crc32))
        ])
        let rawBytes = try CBOREncoder().encode(outerCBOR)

        return ByronAddress(
            root: root,
            attributes: attributes,
            byronType: byronType,
            attributesSize: payloadSize(of: attributes.derivationPath),
            rawBytes: rawBytes
        )
    }

    // MARK: - CustomStringConvertible

    public var description: String {
        toBase58()
    }

    // MARK: - Equatable

    public static func == (lhs: ByronAddress, rhs: ByronAddress) -> Bool {
        lhs._rawBytes == rhs._rawBytes
    }

    // MARK: - Hashable

    public func hash(into hasher: inout Hasher) {
        hasher.combine(_rawBytes)
    }
}
