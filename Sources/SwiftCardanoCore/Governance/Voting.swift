import Foundation
import OrderedCollections

/// A vote on a governance action: `vote = 0 .. 2`.
public enum Vote: Int, Serializable {
    /// Vote against the action (0).
    case no = 0
    /// Vote for the action (1).
    case yes = 1
    /// Abstain (2).
    case abstain = 2

    public init(from primitive: Primitive) throws {
        let raw = try primitive.integer("Vote", as: Int.self)
        guard let v = Vote(rawValue: raw) else {
            throw CardanoCoreError.deserializeError("Vote: invalid rawValue \(raw)")
        }
        self = v
    }

    public func toPrimitive() throws -> Primitive {
        .uint(UInt64(rawValue))
    }
}

/// Who casts a vote: `voter = [0, addr_keyhash] / [1, script_hash] / [2, addr_keyhash] / [3, script_hash] / [4, addr_keyhash]`.
public enum VoterType: Serializable {
    /// A constitutional committee member's hot key hash (tag 0).
    case constitutionalCommitteeHotKeyhash(VerificationKeyHash)
    /// A constitutional committee member's hot script hash (tag 1).
    case constitutionalCommitteeHotScriptHash(ScriptHash)
    /// A DRep's key hash (tag 2).
    case drepKeyhash(VerificationKeyHash)
    /// A DRep's script hash (tag 3).
    case drepScriptHash(ScriptHash)
    /// A stake pool's key hash (tag 4).
    case stakePoolKeyhash(VerificationKeyHash)
    
    // MARK: - CBORSerializable
    
    public init(from primitive: Primitive) throws {
        guard let elements = primitive.arrayElements,
              elements.count == 2,
              case let .uint(tag) = elements[0] else {
            throw CardanoCoreError.deserializeError("Invalid VoterType primitive")
        }
        
        switch tag {
            case 0:
                self = .constitutionalCommitteeHotKeyhash(try VerificationKeyHash(from: elements[1]))
            case 1:
                self = .constitutionalCommitteeHotScriptHash(try ScriptHash(from: elements[1]))
            case 2:
                self = .drepKeyhash(try VerificationKeyHash(from: elements[1]))
            case 3:
                self = .drepScriptHash(try ScriptHash(from: elements[1]))
            case 4:
                self = .stakePoolKeyhash(try VerificationKeyHash(from: elements[1]))
            default:
                throw CardanoCoreError.deserializeError("Invalid VoterType tag: \(tag)")
        }
    }
    
    public func toPrimitive() throws -> Primitive {
        switch self {
            case .constitutionalCommitteeHotKeyhash(let hash):
                return .list([.uint(0), hash.toPrimitive()])
            case .constitutionalCommitteeHotScriptHash(let hash):
                return .list([.uint(1), hash.toPrimitive()])
            case .drepKeyhash(let hash):
                return .list([.uint(2), hash.toPrimitive()])
            case .drepScriptHash(let hash):
                return .list([.uint(3), hash.toPrimitive()])
            case .stakePoolKeyhash(let hash):
                return .list([.uint(4), hash.toPrimitive()])
        }
    }
    
    // MARK: - JSONSerializable
    
    public static func fromDict(_ dict: Primitive) throws -> VoterType {
        guard case let .orderedDict(orderedDict) = dict else {
            throw CardanoCoreError.deserializeError("Invalid VoterType dict format")
        }
        guard let typePrimitive = orderedDict[.string("type")] ,
              case let .string(typeString) = typePrimitive,
              let hashPrimitive = orderedDict[.string("hash")] else {
            throw CardanoCoreError.deserializeError("Invalid VoterType dict")
        }
        
        switch typeString {
            case "constitutionalCommitteeHotKeyhash":
                let hash = try VerificationKeyHash.fromDict(hashPrimitive)
                return .constitutionalCommitteeHotKeyhash(hash)
            case "constitutionalCommitteeHotScriptHash":
                let hash = try ScriptHash.fromDict(hashPrimitive)
                return .constitutionalCommitteeHotScriptHash(hash)
            case "drepKeyhash":
                let hash = try VerificationKeyHash.fromDict(hashPrimitive)
                return .drepKeyhash(hash)
            case "drepScriptHash":
                let hash = try ScriptHash.fromDict(hashPrimitive)
                return .drepScriptHash(hash)
            case "stakePoolKeyhash":
                let hash = try VerificationKeyHash.fromDict(hashPrimitive)
                return .stakePoolKeyhash(hash)
            default:
                throw CardanoCoreError.deserializeError("Invalid VoterType type: \(typeString)")
        }
    }
    
    public func toDict() throws -> Primitive {
        var dict = OrderedDictionary<Primitive, Primitive>()
        switch self {
            case .constitutionalCommitteeHotKeyhash(let hash):
                dict[.string("type")] = .string("constitutionalCommitteeHotKeyhash")
                dict[.string("hash")] = .string(hash.payload.toHex)
            case .constitutionalCommitteeHotScriptHash(let hash):
                dict[.string("type")] = .string("constitutionalCommitteeHotScriptHash")
                dict[.string("hash")] = .string(hash.payload.toHex)
            case .drepKeyhash(let hash):
                dict[.string("type")] = .string("drepKeyhash")
                dict[.string("hash")] = .string(hash.payload.toHex)
            case .drepScriptHash(let hash):
                dict[.string("type")] = .string("drepScriptHash")
                dict[.string("hash")] = .string(hash.payload.toHex)
            case .stakePoolKeyhash(let hash):
                dict[.string("type")] = .string("stakePoolKeyhash")
                dict[.string("hash")] = .string(hash.payload.toHex)
        }
        return .orderedDict(dict)
    }

}

/// One vote: `voting_procedure = [vote, anchor / nil]`.
public struct VotingProcedure: Serializable {
    /// The vote cast.
    public let vote: Vote
    /// An optional anchor to the vote's off-chain rationale.
    public let anchor: Anchor?
    
    /// Creates a voting procedure.
    /// - Parameters:
    ///   - vote: The vote cast.
    ///   - anchor: An optional anchor to the vote's rationale.
    public init(vote: Vote, anchor: Anchor? = nil) {
        self.vote = vote
        self.anchor = anchor
    }
    
    // MARK: - CBORSerializable
    
    public init(from primitive: Primitive) throws {
        guard let elements = primitive.arrayElements,
              elements.count == 2 else {
            throw CardanoCoreError.deserializeError("Invalid VotingProcedure primitive")
        }
        
        guard case let .uint(voteValue) = elements[0] else {
            throw CardanoCoreError.deserializeError("Invalid vote value in VotingProcedure")
        }
        
        guard let rawVote = Int(exactly: voteValue),
              let vote = Vote(rawValue: rawVote) else {
            throw CardanoCoreError.deserializeError("Invalid vote enum value: \(voteValue)")
        }
        
        self.vote = vote
        
        if elements[1] == .null {
            self.anchor = nil
        } else {
            self.anchor = try Anchor(from: elements[1])
        }
    }
    
    public func toPrimitive() throws -> Primitive {
        return .list([
            .int(Int64(vote.rawValue)),
            try anchor?.toPrimitive() ?? .null
        ])
    }
    
    // MARK: - JSONSerializable
    
    public static func fromDict(_ dict: Primitive) throws -> VotingProcedure {
        guard case let .orderedDict(orderedDict) = dict else {
            throw CardanoCoreError.deserializeError("Invalid VotingProcedure dict format")
        }
        guard let votePrimitive = orderedDict[.string("vote")],
              let vote = Vote(rawValue: try votePrimitive.integer("VotingProcedure vote", as: Int.self)) else {
            throw CardanoCoreError.deserializeError("Invalid or missing vote in VotingProcedure dict")
        }
        
        let anchor: Anchor?
        if let anchorPrimitive = orderedDict[.string("anchor")] {
            if anchorPrimitive == .null {
                anchor = nil
            } else {
                anchor = try Anchor.fromDict(anchorPrimitive)
            }
        } else {
            anchor = nil
        }
        
        return VotingProcedure(vote: vote, anchor: anchor)
    }
    
    public func toDict() throws -> Primitive {
        var dict = OrderedDictionary<Primitive, Primitive>()
        dict[.string("vote")] = .int(Int64(vote.rawValue))
        if let anchor = anchor {
            dict[.string("anchor")] = try anchor.toDict()
        } else {
            dict[.string("anchor")] = .null
        }
        return .orderedDict(dict)
    }

}

/// A voter in a transaction's voting procedures.
public struct Voter: Serializable {
    public var code: Int {
        get {
            switch credential {
                case .constitutionalCommitteeHotKeyhash(_):
                    return 0
                case .constitutionalCommitteeHotScriptHash(_):
                    return 1
                case .drepKeyhash(_):
                    return 2
                case .drepScriptHash(_):
                    return 3
                case .stakePoolKeyhash(_):
                    return 4
            }
        }
    }
    /// Who the voter is and the hash that identifies them.
    public let credential: VoterType
    
    /// Creates a voter.
    /// - Parameter credential: Who the voter is and the hash that identifies them.
    public init(credential: VoterType) {
        self.credential = credential
    }
    
    // MARK: - CBORSerializable
    
    public init(from primitive: Primitive) throws {
        // The CDDL voter is a flat `[voter_type, hash]` — the same shape as
        // `VoterType`. Decode the whole primitive as a VoterType rather than
        // expecting an extra wrapping list (which produced `[code, [tag, hash]]`
        // and made the ledger reject the tx with "expected bytes").
        self.credential = try VoterType(from: primitive)
    }

    public func toPrimitive() throws -> Primitive {
        return try credential.toPrimitive()
    }
    
    // MARK: - JSONSerializable
    
    /// Reads ``toDict()``'s form.
    public static func fromDict(_ dict: Primitive) throws -> Voter {
        Voter(credential: try VoterType.fromDict(dict))
    }

    /// The voter as `{"type": …, "hash": hex}`.
    public func toDict() throws -> Primitive {
        try credential.toDict()
    }
}

/// The votes in a transaction body: `voting_procedures = { + voter => { + gov_action_id => voting_procedure } }`.
public struct VotingProcedures: Serializable {
    private var procedures: [Voter: [GovActionID: VotingProcedure]]
    
    /// Creates an empty set of voting procedures.
    public init() {
        self.procedures = [:]
    }
    
    /// Creates voting procedures from each voter's votes.
    /// - Parameter procedures: Each voter's votes, keyed by governance action id.
    public init(_ procedures: [Voter: [GovActionID: VotingProcedure]]) {
        self.procedures = procedures
    }
    
    // MARK: - Dictionary-like access
    
    /// Each vote a voter casts, keyed by governance action id, or `nil` when the voter has none.
    public subscript(voter: Voter) -> [GovActionID: VotingProcedure]? {
        get {
            return procedures[voter]
        }
        set {
            procedures[voter] = newValue
        }
    }
    
    /// The vote a voter casts on a governance action, or `nil` when there is none.
    public subscript(voter: Voter, govActionID: GovActionID) -> VotingProcedure? {
        get {
            return procedures[voter]?[govActionID]
        }
        set {
            if procedures[voter] == nil {
                procedures[voter] = [:]
            }
            procedures[voter]![govActionID] = newValue
        }
    }
    
    // MARK: - Collection properties
    
    /// Whether there are no voters.
    public var isEmpty: Bool {
        return procedures.isEmpty
    }
    
    /// The number of voters.
    public var count: Int {
        return procedures.count
    }
    
    /// The voters, in no particular order.
    public var voters: [Voter] {
        return Array(procedures.keys)
    }
    
    /// Every vote as a voter, action id and procedure, in no particular order.
    public var allVotes: [(Voter, GovActionID, VotingProcedure)] {
        var votes: [(Voter, GovActionID, VotingProcedure)] = []
        for (voter, actions) in procedures {
            for (govActionID, procedure) in actions {
                votes.append((voter, govActionID, procedure))
            }
        }
        return votes
    }
    
    // MARK: - Convenience methods
    
    /// Add a voting procedure for a specific voter and governance action
    /// - Parameters:
    ///   - procedure: The voting procedure to add
    ///   - voter: The voter casting the vote
    ///   - govActionID: The governance action being voted on
    public mutating func addVote(_ procedure: VotingProcedure, for voter: Voter, on govActionID: GovActionID) {
        if procedures[voter] == nil {
            procedures[voter] = [:]
        }
        procedures[voter]![govActionID] = procedure
    }
    
    /// Remove a vote for a specific voter and governance action
    /// - Parameters:
    ///   - voter: The voter whose vote to remove
    ///   - govActionID: The governance action to remove the vote for
    /// - Returns: The removed voting procedure, if it existed
    @discardableResult
    public mutating func removeVote(for voter: Voter, on govActionID: GovActionID) -> VotingProcedure? {
        let removed = procedures[voter]?.removeValue(forKey: govActionID)
        
        // Clean up empty voter entries
        if procedures[voter]?.isEmpty == true {
            procedures.removeValue(forKey: voter)
        }
        
        return removed
    }
    
    /// Remove all votes for a specific voter
    /// - Parameter voter: The voter whose votes to remove
    /// - Returns: The removed voting procedures dictionary, if it existed
    @discardableResult
    public mutating func removeAllVotes(for voter: Voter) -> [GovActionID: VotingProcedure]? {
        return procedures.removeValue(forKey: voter)
    }
    
    /// Check if a voter has cast a vote on a specific governance action
    /// - Parameters:
    ///   - voter: The voter to check
    ///   - govActionID: The governance action to check
    /// - Returns: True if the voter has voted on the action
    public func hasVote(from voter: Voter, on govActionID: GovActionID) -> Bool {
        return procedures[voter]?[govActionID] != nil
    }
    
    /// Get all governance actions a voter has voted on
    /// - Parameter voter: The voter to check
    /// - Returns: Array of governance action IDs the voter has voted on
    public func govActionsVotedOn(by voter: Voter) -> [GovActionID] {
        guard let voterProcedures = procedures[voter] else {
            return []
        }
        return Array(voterProcedures.keys)
    }
    
    /// Get all votes of a specific type (yes/no/abstain)
    /// - Parameter type: The vote type to filter by
    /// - Returns: Array of tuples containing voter, governance action ID, and voting procedure
    public func votes(of type: Vote) -> [(Voter, GovActionID, VotingProcedure)] {
        return allVotes.filter { $0.2.vote == type }
    }
    
    /// Get vote counts for a specific governance action
    /// - Parameter govActionID: The governance action to analyze
    /// - Returns: Dictionary with vote counts by vote type
    public func voteCounts(for govActionID: GovActionID) -> [Vote: Int] {
        var counts: [Vote: Int] = [.yes: 0, .no: 0, .abstain: 0]
        
        for (_, actions) in procedures {
            if let procedure = actions[govActionID] {
                counts[procedure.vote, default: 0] += 1
            }
        }
        
        return counts
    }
    
    /// Remove all voting procedures
    public mutating func removeAll() {
        procedures.removeAll()
    }
    
    // MARK: - CBORSerializable
    
    public init(from primitive: Primitive) throws {
        // handle dict or ordered dict
        var dict: OrderedDictionary<Primitive, Primitive>
        switch primitive {
            case .orderedDict(let orderedDict):
                dict = orderedDict
            case .dict(let dictionary):
                dict = OrderedDictionary(uniqueKeysWithValues: dictionary.map { ($0.key, $0.value) })
            default:
                throw CardanoCoreError.deserializeError("Invalid VotingProcedures primitive: \(primitive)")
        }
        
        var procedures: [Voter: [GovActionID: VotingProcedure]] = [:]
        
        for (voterPrimitive, actionsPrimitive) in dict {
            let voter = try Voter(from: voterPrimitive)
            
            var actionsDict: OrderedDictionary<Primitive, Primitive>
            switch actionsPrimitive {
                case .orderedDict(let orderedDict):
                    actionsDict = orderedDict
                case .dict(let dictionary):
                    actionsDict = OrderedDictionary(uniqueKeysWithValues: dictionary.map { ($0.key, $0.value) })
                default:
                    throw CardanoCoreError.deserializeError("Invalid actions dictionary in VotingProcedures: \(actionsPrimitive)")
            }
            
            var actions: [GovActionID: VotingProcedure] = [:]
            for (govActionPrimitive, procedurePrimitive) in actionsDict {
                let govActionID = try GovActionID(from: govActionPrimitive)
                let procedure = try VotingProcedure(from: procedurePrimitive)
                actions[govActionID] = procedure
            }
            
            procedures[voter] = actions
        }
        
        self.procedures = procedures
    }
    
    public func toPrimitive() throws -> Primitive {
        var dict: [Primitive: Primitive] = [:]
        
        for (voter, actions) in procedures {
            var actionsDict: [Primitive: Primitive] = [:]
            
            for (govActionID, procedure) in actions {
                actionsDict[try govActionID.toPrimitive()] = try procedure.toPrimitive()
            }
            
            dict[try voter.toPrimitive()] = .dict(actionsDict)
        }
        
        return .dict(dict)
    }
    
    // MARK: - JSONSerializable

    /// Reads ``toDict()``'s form.
    public static func fromDict(_ dict: Primitive) throws -> VotingProcedures {
        guard case let .list(entries) = dict else {
            throw CardanoCoreError.deserializeError("Invalid VotingProcedures dict format")
        }
        var procedures: [Voter: [GovActionID: VotingProcedure]] = [:]
        for entry in entries {
            guard case let .orderedDict(entryDict) = entry,
                  let voterPrimitive = entryDict[.string("voter")],
                  case let .list(votes)? = entryDict[.string("votes")] else {
                throw CardanoCoreError.deserializeError("Invalid VotingProcedures entry: \(entry)")
            }
            var actions: [GovActionID: VotingProcedure] = [:]
            for vote in votes {
                guard case let .orderedDict(voteDict) = vote,
                      let actionPrimitive = voteDict[.string("govActionId")],
                      let procedurePrimitive = voteDict[.string("procedure")] else {
                    throw CardanoCoreError.deserializeError("Invalid vote in VotingProcedures: \(vote)")
                }
                actions[try GovActionID.fromDict(actionPrimitive)] = try VotingProcedure.fromDict(procedurePrimitive)
            }
            procedures[try Voter.fromDict(voterPrimitive)] = actions
        }
        return VotingProcedures(procedures)
    }

    /// Each voter with its votes, as a list — a voter or an action id cannot
    /// be a JSON key — in the order of their CBOR, so the JSON is stable:
    /// `[{"voter": …, "votes": [{"govActionId": …, "procedure": …}]}]`.
    public func toDict() throws -> Primitive {
        func cbor(_ value: some CBORSerializable) throws -> Data { try value.toCBORData() }
        let voters = try procedures.keys.map { ($0, try cbor($0)) }
            .sorted { $0.1.lexicographicallyPrecedes($1.1) }.map(\.0)
        return .list(try voters.map { voter in
            let actions = try procedures[voter, default: [:]].keys.map { ($0, try cbor($0)) }
                .sorted { $0.1.lexicographicallyPrecedes($1.1) }.map(\.0)
            return .orderedDict([
                .string("voter"): try voter.toDict(),
                .string("votes"): .list(try actions.map { action in
                    .orderedDict([
                        .string("govActionId"): try action.toDict(),
                        .string("procedure"): try procedures[voter]![action]!.toDict(),
                    ])
                }),
            ])
        })
    }
    
    // MARK: - Equatable and Hashable
    
    public static func == (lhs: VotingProcedures, rhs: VotingProcedures) -> Bool {
        return lhs.procedures == rhs.procedures
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(procedures)
    }
}
