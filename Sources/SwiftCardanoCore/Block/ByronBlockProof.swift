import Foundation

extension ByronBlock {
    /// Whether the block's body is the one its header commits to, checked over
    /// the bytes the block was decoded from.
    ///
    /// A block's hash covers its header only, so this is what ties the
    /// transactions to that hash. It checks what the ledger checks: the whole
    /// body of an epoch boundary block, and the transactions, their witnesses,
    /// the delegation payload and the update payload of a regular block. Like
    /// the ledger, it does not check the shared seed computation payload,
    /// which has had no effect since the Byron era was replayed without it.
    ///
    /// - Returns: `false` when a part of the body differs from its proof.
    /// - Throws: `CardanoCoreError.valueError` when only the header was
    ///   decoded, or an error when the block cannot be encoded.
    public func bodyMatchesHeader() throws -> Bool {
        let hasBody = switch self {
        case .ebb(let block): block.body != nil
        case .bft(let block): block.body != nil
        }
        guard hasBody else {
            throw CardanoCoreError.valueError("ByronBlock: a header-only block has no body to check")
        }
        let body = try ByronCBORItem(root: toCBORData(), "ByronBlock")
            .array("ByronBlock", count: 2)[1].array("ByronBlock content", count: 3)[1]

        switch self {
        case .ebb(let block):
            return try ByronHash.blake2b256(body.bytes) == block.header.bodyProof
        case .bft(let block):
            let parts = try body.array("blockbody", count: 4)
            let pairs = try parts[0].array("txPayload").map { try $0.array("txaux", count: 2) }
            let proof = block.header.bodyProof
            // The witnesses are hashed as a list of their own, which the
            // payload does not hold in one piece.
            var witnesses = Data([0x9F])
            for pair in pairs { witnesses.append(pair[1].bytes) }
            witnesses.append(0xFF)
            return try Int(exactly: proof.txProof.transactionCount) == pairs.count
                && ByronHash.merkleRoot(pairs.map { $0[0].bytes }) == proof.txProof.merkleRoot
                && ByronHash.blake2b256(witnesses) == proof.txProof.witnessesHash
                && ByronHash.blake2b256(parts[2].bytes) == proof.dlgProof
                && ByronHash.blake2b256(parts[3].bytes) == proof.updProof
        }
    }
}

extension ByronHash {
    /// The root of the ledger's Merkle tree over `leaves`: a leaf hashes as
    /// `0 ‖ bytes` and a branch as `1 ‖ left ‖ right`, where the left side
    /// holds the largest power of two below the number of leaves.
    static func merkleRoot(_ leaves: [Data]) throws -> Data {
        guard !leaves.isEmpty else { return try blake2b256(Data()) }
        var level = try leaves.map { try blake2b256(Data([0]) + $0) }
        // Joining neighbours, with an odd last one moving up as it is, gives
        // the same tree without recursion.
        while level.count > 1 {
            var next = [Data]()
            next.reserveCapacity((level.count + 1) / 2)
            for index in stride(from: 0, to: level.count, by: 2) {
                next.append(
                    index + 1 < level.count
                        ? try blake2b256(Data([1]) + level[index] + level[index + 1]) : level[index])
            }
            level = next
        }
        return level[0]
    }
}
