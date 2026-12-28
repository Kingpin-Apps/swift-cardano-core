import Foundation

/// Enum representing the different credential formats.
public enum CredentialFormat {
    /// Bech32 text.
    case bech32
    /// Hexadecimal text.
    case hex
}

/// Enum representing the different ID formats.
public enum IdFormat {
    /// The CIP-105 form: the bare 28-byte hash, with `_script` in the Bech32 prefix of a script credential.
    case cip105
    /// The CIP-129 form: a header byte that names the key type and credential type, then the 28-byte hash.
    case cip129
}

/// A credential: a verification key hash or a script hash.
public protocol Credential: Serializable, CustomStringConvertible, CustomDebugStringConvertible {
    /// The key hash or script hash.
    var credential: CredentialType { get }
    
    /// Creates a credential from a key hash or script hash.
    /// - Parameter credential: The key hash or script hash.
    init(credential: CredentialType)
}

extension Credential {
    
    public var description: String {
        "\(String(describing: Self.self))(\(credential.payload.toHex))"
    }
    
    public var debugDescription: String { self.description }
    
    public var code: Int {
        get {
            switch credential {
                case .verificationKeyHash(_):
                    return 0
                case .scriptHash(_):
                    return 1
            }
        }
    }
    
    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let code = try container.decode(Int.self)
        let credential: CredentialType
        
        if code == 0 {
            let verificationKeyHash = try container.decode(VerificationKeyHash.self)
            credential = .verificationKeyHash(verificationKeyHash)
        } else if code == 1 {
            let scriptHash = try container.decode(ScriptHash.self)
            credential = .scriptHash(scriptHash)
        } else {
            throw CardanoCoreError
                .deserializeError(
                    "Invalid \(type(of: Self.self)) type: \(code)"
                )
        }
        
        self.init(credential: credential)
    }
    
    public init(from primitive: Primitive) throws {
        guard let primitive = primitive.arrayElements,
              primitive.count == 2,
              case let .uint(code) = primitive[0] else {
            throw CardanoCoreError.deserializeError("Invalid Credential type")
        }
        
        let credential: CredentialType
        if code == 0 {
            guard case .bytes(_) = primitive[1] else {
                throw CardanoCoreError.deserializeError("Invalid Credential type")
            }
            credential = .verificationKeyHash(try VerificationKeyHash(from: primitive[1]))
        } else if code == 1 {
            guard case .bytes(_) = primitive[1] else {
                throw CardanoCoreError.deserializeError("Invalid Credential type")
            }
            credential = .scriptHash(try ScriptHash(from: primitive[1]))
        } else {
            throw CardanoCoreError.deserializeError("Invalid Credential type")
        }
        
        self.init(credential: credential)
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(code)
        
        switch credential {
            case .verificationKeyHash(let verificationKeyHash):
                try container.encode(verificationKeyHash)
            case .scriptHash(let scriptHash):
                try container.encode(scriptHash)
        }
    }
    
    public func toPrimitive() throws -> Primitive {
        return .list([
            .uint(UInt64(code)),
            try self.credential.toPrimitive()
        ])
    }
    
    public static func == (lhs: Self, rhs: any Credential) -> Bool {
        return lhs.credential == rhs.credential
    }

    /// The JSON form of a credential, which keeps whether it is a key hash or
    /// a script hash: `{"keyHash": hex}` or `{"scriptHash": hex}`, as the
    /// ledger writes a credential in JSON.
    public func toDict() throws -> Primitive { jsonDict() }

    func jsonDict() -> Primitive {
        switch credential {
        case .verificationKeyHash(let hash):
            return .orderedDict([.string("keyHash"): .string(hash.payload.toHex)])
        case .scriptHash(let hash):
            return .orderedDict([.string("scriptHash"): .string(hash.payload.toHex)])
        }
    }

    /// Reads ``toDict()``'s form.
    ///
    /// - Throws: When the dict does not hold exactly one of `keyHash` and
    ///   `scriptHash`, or the hash is not 28 bytes.
    public static func fromDict(_ primitive: Primitive) throws -> Self {
        guard case let .orderedDict(entries) = primitive, entries.count == 1,
              let (key, value) = entries.elements.first,
              case let .string(name) = key else {
            throw CardanoCoreError.deserializeError(
                "\(Self.self): expected {\"keyHash\": hex} or {\"scriptHash\": hex}, got \(primitive)")
        }
        let payload = try value.jsonBytes("\(Self.self) \(name)", count: SCRIPT_HASH_SIZE)
        switch name {
        case "keyHash":
            return Self(credential: .verificationKeyHash(try VerificationKeyHash.checked(payload)))
        case "scriptHash":
            return Self(credential: .scriptHash(try ScriptHash.checked(payload)))
        default:
            throw CardanoCoreError.deserializeError("\(Self.self): unknown credential kind \(name)")
        }
    }
}

/// A stake credential: the key hash or script hash that controls a stake address.
public struct StakeCredential: Credential {
    public let credential: CredentialType
    
    public init(credential: CredentialType) {
        self.credential = credential
    }
}

/// The credential of a delegated representative (DRep).
public struct DRepCredential: GovernanceCredential {
    public let credential: CredentialType
    
    public static var governanceKeyType: GovernanceKeyType {
        .drep
    }
    
    public init(credential: CredentialType) {
        self.credential = credential
    }
}

/// The credential of a constitutional committee member's cold key.
public struct CommitteeColdCredential: GovernanceCredential {
    public let credential: CredentialType
    
    public static var governanceKeyType: GovernanceKeyType {
        .ccCold
    }
    
    public init(credential: CredentialType) {
        self.credential = credential
    }
}

/// The credential of a constitutional committee member's hot key.
public struct CommitteeHotCredential: GovernanceCredential {
    public let credential: CredentialType
    
    public static var governanceKeyType: GovernanceKeyType {
        .ccHot
    }
    
    public init(credential: CredentialType) {
        self.credential = credential
    }
}

extension CredentialType {
    /// The ledger's order for a credential: a script hash before a key hash,
    /// then by the hash itself.
    ///
    /// It comes from the order the ledger declares its own `Credential` type in,
    /// and it is the order a `set` of credentials and a map keyed by one are
    /// written in — so anything rebuilding either has to follow it, or the bytes
    /// change and with them the hash of whatever they sit in.
    public static func ledgerOrder(_ lhs: CredentialType, _ rhs: CredentialType) -> Bool {
        func parts(_ credential: CredentialType) -> (isKeyHash: Bool, payload: Data) {
            switch credential {
                case .scriptHash(let hash): return (false, hash.payload)
                case .verificationKeyHash(let hash): return (true, hash.payload)
            }
        }
        let (lhs, rhs) = (parts(lhs), parts(rhs))
        if lhs.isKeyHash != rhs.isKeyHash { return !lhs.isKeyHash }
        return lhs.payload.lexicographicallyPrecedes(rhs.payload)
    }
}
