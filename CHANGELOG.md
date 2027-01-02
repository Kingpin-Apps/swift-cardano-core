## 0.13.1 (2027-01-01)

### Fix

- **deps**: build on Swift 6.2.0 to 6.2.2 again

## 0.13.0 (2026-12-31)

### Feat

- read the enveloped node config of cardano-node 11.2

## 0.12.1 (2026-12-30)

### Fix

- stop a refused pool metadata redirect from crashing on linux
- refuse odd-length and signed text when parsing hex

## 0.12.0 (2026-12-28)

### Feat

- check that a Byron block's body is the one its header commits to

### Fix

- keep an output's bytes when a UTxO is decoded
- keep unknown cost models and read indefinite governance records
- tell a validator what the ledger looks at

## 0.11.3 (2026-12-27)

### Fix

- match the ledger on Plutus Data byte strings and cost models

## 0.11.2 (2026-11-08)

### Fix

- check raw JSON depth before JSONSerialization parses it

## 0.11.1 (2026-11-08)

### Fix

- reject derivation indices of 2^31 and above

## 0.11.0 (2026-11-07)

### Fix

- convert JSON and Any values to Primitive without recursion
- hash RawPlutusData over the bytes it keeps
- reject negative PoolParams JSON margins instead of clamping
- bound JSON decode nesting to 128 levels
- reject map keys that collide in Primitive instead of trapping
- keep distinct witness scripts and datums and hash datums as written
- save envelopes and JSON files owner-only from creation
- derive text envelopes from current fields and dispatch save to them
- escape text envelope type and description as JSON strings
- report the length of invalid envelope hex instead of echoing it
- limit pool metadata fetch to http(s), 2xx and a bounded body size
- bind governance credential Bech32 prefixes to their role
- require an address Bech32 prefix to match its header
- reject unknown network names and map known magics to named networks
- make SlotTimeline conversions overflow-safe and reject non-positive slot lengths
- compare strict map keys and set elements by value hash, not re-decoding
- allow only one byte-string wrapper around an n2c cost model
- throw on out-of-range cost-model keys and values instead of trapping
- check envelope kind and decoded length in the key-type loaders
- reject invalid hex and non-96-byte seeds in HDWallet.fromSeed
- require 128-byte extended signing keys and dispatch SigningKeyType by length

## 0.10.3 (2026-11-06)

### Fix

- value ordering, DRep script prefix, envelope type and ScriptRef sync
- Ed25519 signature size and genesis parameters era

## 0.10.2 (2026-11-06)

## 0.10.1 (2026-11-04)

### Fix

- read witness files in the older cardano-cli [0, witness] form

## 0.10.0 (2026-10-30)

### Feat

- **keys**: verify Ed25519 signatures, generate extended keys, return concrete key types
- make CardanoCoreError, PlutusDataProtocol and AnyValue public
- decode metadata, native scripts and transactions of any depth
- **plutus**: read and free Plutus data of any depth without recursion
- **types**: range-checked integer reads and writes for Primitive
- **byron**: decode Byron blocks in full

### Fix

- **opcert**: check the counter's cold key on issue and compare cold keys in ==
- **keys**: refuse to load a key file of another key type
- **io**: throw ioError for any file that cannot be read
- **json**: round-trip every type through JSON and write bytes as hex
- **json**: stop toJSON crashing on bare values and round-trip opcerts, credentials, anchors and witnesses
- **scripts**: read native scripts as the ledger does and hash their bytes
- **params**: write protocol parameters as the ledger 31-element list
- **crypto**: load mnemonics that fit more than one wordlist
- **byron**: hash without trapping and guard #6.102 constructor reads
- **core**: keep set mutations, era header layouts and kept bytes on encode
- **ledger**: read record fields and text envelopes by each era's rules
- **decode**: read relays and governance action ids as the ledger does
- **governance**: model nonces, check sizes and keep Codable on the CDDL form
- **stake-pool,byron**: sign opcerts as the ledger does and range-check Byron address fields
- **stake-pool**: hash pool metadata as published and range-check counters
- **governance**: name pool voting thresholds in the CDDL's order
- **parameters**: hold protocol and genesis rationals exactly
- **types**: keep URL text and map order as written
- **certificates**: decode and re-encode every on-chain certificate
- **value**: keep tokens in output JSON and read values as the ledger writes them
- **ledger**: decode addresses, assets and values by each era's ledger rules
- **parameters**: widen protocol-parameter and genesis fields to ledger types
- **decode**: throw instead of trapping in certificate, pool, governance and script decoding
- **decode**: throw instead of trapping in headers, Plutus, parameters and genesis
- **decode**: throw instead of crashing in shared types, and check hash sizes
- decode transactions, outputs and addresses without crashing
- **metadata,byron**: lossless metadata JSON and ledger-range Byron bigints
- **serialization**: keep every map pair and datum's bytes, and read repeated keys as the ledger does

## 0.9.1 (2026-10-29)

### Fix

- **plutus**: write decoded constructors and datums back as read

## 0.9.0 (2026-10-29)

### Fix

- **serialization**: keep the bytes every hash covers, and the full integer range
- **plutus**: keep the CBOR encoding of decoded Plutus data

## 0.8.5 (2026-10-05)

### Fix

- **assets**: write multi-assets in canonical order

## 0.8.4 (2026-10-04)

### Fix

- **plutus**: write byte strings over 64 bytes in 64-byte chunks

## 0.8.3 (2026-09-26)

### Fix

- decode PositiveCoin from CBOR unsigned integers

## 0.8.2 (2026-09-26)

### Fix

- **plutus**: unwrap only one level of CBOR embedded in bytes
- **plutus**: stop retrying failed constructors as plain tags
- **primitive**: convert each CBOR map entry once and allow colliding keys
- **plutus**: keep deep datum decoding within a task stack

## 0.8.1 (2026-09-26)

### Fix

- **transaction**: hash auxiliary data as written

## 0.8.0 (2026-09-26)

### Fix

- **transaction**: keep original CBOR bytes for tx id and re-encoding

## 0.7.1 (2026-09-24)

### Fix

- decode CBOR tag 258 wrapping an indefinite-length array without trapping

## 0.7.0 (2026-09-24)

### Feat

- add SlotTimeline to map slots to wall-clock time

### Fix

- hash transactions and bodies consistently with equality
- encode nested values in their CBOR form rather than their JSON one

## 0.6.0 (2026-09-23)

### Fix

- let a governance action name no ancestor, and order a committee update
- keep the tag-30 wrapper when encoding a non-negative interval
- re-encode a transaction body in the field order it was read in
- keep a tagged set's element order and its 258 tag through a round trip
- keep a Plutus map in its given order, since the order is part of its value
- write a Plutus integer in the smallest form that holds it, and read CBOR bignums
- compare Plutus data by value rather than by how it is represented

## 0.5.4 (2026-09-23)

### Fix

- correct PlutusV2/V3 language view encoding and accept longer cost models
- preserve redeemer map order so script_data_hash round-trips
- return tagged set elements in canonical order instead of Set iteration order

## 0.5.3 (2026-09-22)

### Fix

- allow BigInt 6.x and refresh dependency pins

## 0.5.2 (2026-09-16)

### Fix

- swap native script JSON before/after time-lock mapping to match cardano-cli

## 0.5.1 (2026-09-14)

### Fix

- correct RedeemerValue primitive index for map-format redeemers

## 0.5.0 (2026-07-08)

### Feat

- **network**: add Codable and CustomStringConvertible conformances

## 0.4.12 (2026-06-25)

### Fix

- Constitution decodes a nil guardrails script hash (was: 'Invalid ScriptHash type: null' on round-trip)

## 0.4.11 (2026-06-25)

### Fix

- make NodeConfig logging Options (mapBackends/mapSubtrace) optional for empty options blocks

## 0.4.10 (2026-06-25)

### Fix

- governance vote encoding — null Primitive equality, GovActionID txid bytes, flat Voter shape

## 0.4.9 (2026-06-25)

### Fix

- encode tagged sets in deterministic canonical order to keep tx-body hash stable

## 0.4.8 (2026-06-25)

### Fix

- return non-extended verification key from toVerificationKeyType for extended keys

## 0.4.7 (2026-06-24)

### Fix

- tolerate missing optional fields when decoding NodeConfig

## 0.4.6 (2026-06-07)

### Fix

- add seedData overload

## 0.4.5 (2026-06-02)

### Fix

- remove wrapper around AssetName

## 0.4.4 (2026-05-29)

### Fix

- **bip32**: accept BIP-39 phrases in any supported language (#1)

## 0.4.3 (2026-05-28)

### Fix

- update swift-log

## 0.4.2 (2026-05-28)

### Fix

- bump crypto deps and rename SwiftNcal → SwiftNaCl

## 0.4.1 (2026-05-27)

### Fix

- improve wasm and android compatibility

## 0.4.0 (2026-05-26)

### Refactor

- migrate from PotentCBOR to CBORCodable

## 0.3.22 (2026-05-25)

### Fix

- explicitly type max-mint constant Int64 to compile on armv7k watchOS
- remove Swift 6.1+ trailing comma in PoolParams init

### Refactor

- cascade cleanup wave 4 — GREEN BUILD (43 remaining files)
- cascade cleanup wave 3 — NativeScripts, Governance, Metadata, Plutus, Block, Interval
- cascade cleanup wave 2 — TransactionBody, Witness, Plutus, StakePool, ShelleyGenesis, Extensions
- cascade cleanup wave 1 — ParameterChangeAction, Byron blocks, Genesis configs
- Phase F revisions — Fraction Int64, Byron timestamp Int64, BIP32 UInt32
- substitute SlotNumber/EpochNumber/BlockNumber for slot+epoch fields (Phase D)
- complete Phase C — ProtocolParameters CBOR paths Int64
- widen ProtocolParameters money/cost fields to Int64 (Phase C partial)
- widen Plutus exec/cost values to Int64 (Phase B)
- widen UTxO/asset money fields to Int64 (Phase A)
- widen Primitive.int/uint to Int64/UInt64

## 0.3.21 (2026-05-14)

### Fix

- improve swift version compatibility

## 0.3.20 (2026-05-13)

### Fix

- improve cross platform

## 0.3.19 (2026-05-11)

### Fix

- improve cross platform compatibility

## 0.3.18 (2026-05-08)

### Fix

- add Sendable to JSONLoadables

## 0.3.17 (2026-05-08)

### Fix

- make SigningKeyType implement Sendable

## 0.3.16 (2026-04-30)

### Fix

- use Serializable a bit more

## 0.3.15 (2026-04-25)

### Fix

- Enhance governance structures and protocol parameters

## 0.3.14 (2026-04-23)

### Fix

- Add EraBlock and EraBlockHeader for Cardano block handling

## 0.3.13 (2026-04-19)

### Fix

- add to and from wire tag

## 0.3.12 (2026-04-18)

### Fix

- add CBOR encoding/decoding to Protocol Parameters

## 0.3.11 (2026-04-11)

### Fix

- update swift-mnemonic

## 0.3.10 (2026-04-11)

### Fix

- use embedInCode for version json resource

## 0.3.9 (2026-04-10)

### Fix

- handle json encoding/decoding

## 0.3.8 (2026-04-08)

### Fix

- improve display of pool params

## 0.3.7 (2026-04-08)

### Fix

- handle Interval in pool cert

## 0.3.6 (2026-04-07)

### Fix

- allow empty array

## 0.3.5 (2026-04-07)

### Fix

- improve serialization handling

## 0.3.4 (2026-04-07)

### Fix

- remove flawed hasher

## 0.3.3 (2026-04-06)

### Fix

- make GovernanceKeyType public

## 0.3.2 (2026-04-06)

### Fix

- make protocol public

## 0.3.1 (2026-04-03)

### Fix

- handle session error

## 0.3.0 (2026-04-02)

### Feat

- add Byron address support

## 0.2.31 (2026-03-07)

### Fix

- add fetch and matches to PoolMetadata

## 0.2.30 (2026-02-16)

### Fix

- add version support

## 0.2.29 (2026-02-15)

### Fix

- add issue opcert, relocate OperationalCertificate and its tests to the StakePool module, expand test coverage, and add StakePool documentation.

## 0.2.28 (2026-02-15)

### Fix

- add KES functionality

## 0.2.27 (2026-02-14)

### Fix

- improve VRF key
- add OperationalCertificateIssueCounter and tests

## 0.2.26 (2026-02-13)

### Fix

- make hash functions public

## 0.2.25 (2026-02-13)

### Fix

- add Block models and tests

## 0.2.24 (2026-02-12)

### Fix

- add hash function

## 0.2.23 (2025-11-10)

### Fix

- add era from epoch

## 0.2.22 (2025-11-10)

### Fix

- handle loading and hashing better

## 0.2.21 (2025-11-03)

### Fix

- fix save in JSONLoadable

## 0.2.20 (2025-11-03)

### Fix

- add overwrite to save

## 0.2.19 (2025-11-02)

### Fix

- add active and active epoch

## 0.2.18 (2025-11-02)

### Fix

- add TextEnvelopable to TXBody

## 0.2.17 (2025-11-01)

### Fix

- handle to JSON and to TextEnvelope better

## 0.2.16 (2025-10-29)

### Fix

- handle plutus types and redeemers serializable

## 0.2.15 (2025-10-28)

### Fix

- add pretty printing to various types
- add Serializable and JSONDescribable for json printing

## 0.2.14 (2025-10-26)

### Fix

- handle governance credentials and CIP129 ids

## 0.2.13 (2025-10-23)

### Fix

- use bigEndian for IP encoding

## 0.2.12 (2025-10-23)

### Fix

- handle primitive string

## 0.2.11 (2025-10-23)

### Fix

- use int for value

## 0.2.10 (2025-10-23)

### Fix

- improve handling of PutusData bytes

## 0.2.9 (2025-10-22)

### Fix

- make funcs public

## 0.2.8 (2025-10-21)

### Fix

- refactor PoolId to PoolOperator and handle ids

## 0.2.7 (2025-10-20)

### Fix

- remove snake case keys

## 0.2.6 (2025-10-20)

### Fix

- add ChainTip

## 0.2.5 (2025-10-19)

### Fix

- refactor to use Primitives instead of AnyValue and use PlutusData

## 0.2.4 (2025-10-16)

### Fix

- handle DRep Id parsing and add stake address info tests

## 0.2.3 (2025-10-16)

### Fix

- add init from DRepID hex data

## 0.2.2 (2025-10-15)

### Fix

- add DRep init from bech32 id with CIP129 support

## 0.2.1 (2025-10-15)

### Fix

- add Network and refactorNetworkId

## 0.2.0 (2025-10-13)

### Feat

- add VRF functionality

### Fix

- improve payload decoding/encoding

## 0.1.34 (2025-10-06)

### Fix

- add encoding type for depreciation warning
- handle AnyValue conversion better for Linux compatibility
- add equality between IndefiniteList and List
- add swift-crypto for cross platform
- add isSubCLassOf
- use new IP Address
- add IPAddress
- make ByteString Hashable
- add description and from era

## 0.1.33 (2025-09-29)

### Fix

- use swift-mnemonic and other improvementsp

## 0.1.32 (2025-09-06)

### Fix

- fixes to work with builder

## 0.1.31 (2025-08-31)

### Fix

- add convenience methods

## 0.1.30 (2025-08-31)

### Fix

- minor fixes since refactor

### Refactor

- use toPrimitive and init from primitive for encoding

## 0.1.29 (2025-08-24)

### Fix

- update cryptoswift

## 0.1.28 (2025-08-21)

### Fix

- enhance Value initialization to support multiple primitive types

### Refactor

- handle optional datumHash initialization in TransactionOutput
- improve Value initialization and MultiAsset comparisons
- initialize logging setup once

## 0.1.27 (2025-05-04)

### Refactor

- add to and from primitives

## 0.1.26 (2025-04-25)

### Fix

- lock PotentCodables version

## 0.1.25 (2025-04-25)

### Fix

- improve Value and MultiAssets comparing

## 0.1.24 (2025-04-24)

### Fix

- handle Reedemers and Datums

## 0.1.23 (2025-04-24)

### Fix

- init cost models from array of ints

## 0.1.22 (2025-04-24)

### Fix

- fix costmodels and add more reedemer tests

## 0.1.21 (2025-04-23)

### Fix

- use T in ReedemerValue

## 0.1.20 (2025-04-23)

### Fix

- use generic type for Reedemer data

## 0.1.19 (2025-04-10)

### Fix

- handle plutus data serialization

## 0.1.18 (2025-03-18)

### Fix

- bug fixes for txbuilder

## 0.1.17 (2025-03-17)

### Fix

- use CBORSerializable and other improvements

## 0.1.16 (2025-03-15)

### Fix

- lock PotentCodables to revision

## 0.1.15 (2025-03-15)

### Fix

- handle preview

## 0.1.14 (2025-03-15)

### Fix

- improve Nativescripts and fix test
- minor fixes

## 0.1.13 (2025-03-13)

### Fix

- add CBORSerializable protocol and improve Transaction

## 0.1.12 (2025-03-12)

### Fix

- use proper hashing

## 0.1.11 (2025-03-12)

### Fix

- add payload check and tests
- handle extended keys and add tests

## 0.1.10 (2025-03-07)

### Fix

- make more public

## 0.1.9 (2025-03-07)

### Fix

- make Extensions public

## 0.1.8 (2025-03-07)

### Fix

- make Types public

## 0.1.7 (2025-03-07)

### Fix

- make funtions public

## 0.1.6 (2025-03-07)

### Fix

- make public

## 0.1.5 (2025-03-07)

### Fix

- add public modifier

## 0.1.4 (2025-03-06)

### Fix

- add enum type for SigningKey and VerificationKey

## 0.1.3 (2025-03-06)

### Fix

- make func public

## 0.1.2 (2025-03-06)

### Fix

- add to Readme

## 0.1.1 (2025-03-03)

### Fix

- make public
