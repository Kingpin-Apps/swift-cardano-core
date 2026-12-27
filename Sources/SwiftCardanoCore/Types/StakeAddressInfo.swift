import Foundation

/// Stake address info model class
public struct StakeAddressInfo: Codable, Equatable, Sendable {
    
    /// Field indicating if the stake address is active
    public let active: Bool?
    
    /// The epoch in which the stake address became active
    public let activeEpoch: EpochNumber?

    /// Stake address
    public let address: String

    /// Governance Action Deposits
    public let govActionDeposits: [String:UInt64]?

    /// Reward account balance
    public let rewardAccountBalance: Int64

    /// Stake delegation pool ID
    public let stakeDelegation: PoolOperator?

    /// StakeRegistration deposit
    public let stakeRegistrationDeposit: Int64?
    
    /// Vote delegation ID
    public let voteDelegation: DRep?

    /// Whether the source says to whom the vote is delegated. When `false`, a
    /// `nil` ``voteDelegation`` means that it is not known, and not that the
    /// address delegates its vote to nobody.
    public let isVoteDelegationKnown: Bool
    
    /// Custom coding keys to map multiple alias names from JSON
    private enum CodingKeys: String, CodingKey {
        case active
        case activeEpoch
        case address
        case govActionDeposits
        case rewardAccountBalance
        case stakeDelegation
        case stakeRegistrationDeposit
        case voteDelegation
        case isVoteDelegationKnown
    }
    
    /// Creates stake address info from its fields.
    ///
    /// - Parameters:
    ///   - active: Whether the stake address is active.
    ///   - activeEpoch: The epoch in which the stake address became active.
    ///   - address: The stake address.
    ///   - govActionDeposits: Governance action deposits.
    ///   - rewardAccountBalance: The reward account balance.
    ///   - stakeDelegation: The pool the stake address delegates to.
    ///   - stakeRegistrationDeposit: The stake registration deposit.
    ///   - voteDelegation: The DRep the stake address delegates its vote to.
    ///   - isVoteDelegationKnown: Whether the source reports the vote
    ///     delegation. Pass `false` when it does not.
    public init(
        active: Bool = true,
        activeEpoch: EpochNumber? = nil,
        address: String,
        govActionDeposits: [String:UInt64]? = nil,
        rewardAccountBalance: Int64,
        stakeDelegation: PoolOperator? = nil,
        stakeRegistrationDeposit: Int64? = nil,
        voteDelegation: DRep? = nil,
        isVoteDelegationKnown: Bool = true
    ) {
        self.active = active
        self.activeEpoch = activeEpoch
        self.address = address
        self.govActionDeposits = govActionDeposits
        self.rewardAccountBalance = rewardAccountBalance
        self.stakeDelegation = stakeDelegation
        self.stakeRegistrationDeposit = stakeRegistrationDeposit
        self.voteDelegation = voteDelegation
        self.isVoteDelegationKnown = isVoteDelegationKnown
    }
    
    /// Decoding with multiple alias support
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        self.active = try container
            .decodeIfPresent(Bool.self, forKey: .active)
        
        self.activeEpoch = try container
            .decodeIfPresent(EpochNumber.self, forKey: .activeEpoch)

        self.address = try container
            .decode(String.self, forKey: .address)
        self.govActionDeposits = try container
            .decodeIfPresent(
                [String:UInt64].self,
                forKey: .govActionDeposits
            )
        self.stakeRegistrationDeposit = try container.decodeIfPresent(Int64.self, forKey: .stakeRegistrationDeposit)
        self.rewardAccountBalance = try container.decodeIfPresent(Int64.self, forKey: .rewardAccountBalance) ?? 0
        self.stakeDelegation = try? container.decodeIfPresent(PoolOperator.self, forKey: .stakeDelegation)
        self.voteDelegation = try? container.decodeIfPresent(DRep.self, forKey: .voteDelegation)
        self.isVoteDelegationKnown = try container
            .decodeIfPresent(Bool.self, forKey: .isVoteDelegationKnown) ?? true
    }
    
    /// Encoding with multiple alias support
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encodeIfPresent(active, forKey: .active)
        try container.encodeIfPresent(activeEpoch, forKey: .activeEpoch)
        try container.encodeIfPresent(address, forKey: .address)
        try container.encode(govActionDeposits, forKey: .govActionDeposits)
        try container.encode(stakeRegistrationDeposit, forKey: .stakeRegistrationDeposit)
        try container.encode(rewardAccountBalance, forKey: .rewardAccountBalance)
        try container.encodeIfPresent(stakeDelegation, forKey: .stakeDelegation)
        try container.encodeIfPresent(voteDelegation, forKey: .voteDelegation)
        // Written only when it says something, so other readers see no change.
        if !isVoteDelegationKnown {
            try container.encode(false, forKey: .isVoteDelegationKnown)
        }
    }
}

