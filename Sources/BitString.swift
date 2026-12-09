// -*- mode: swift; coding: utf-8; -*- vi:ai:et:sw=4:syntax=swift

/* ASN.1 in Swift

 Copyright (C) 2026  Kai Lothar John <l.john@glvi.de>

 This program is free software: you can redistribute it and/or
 modify it under the terms of the GNU General Public License as
 published by the Free Software Foundation, either version 3 of the
 License, or (at your option) any later version.

 This program is distributed in the hope that it will be useful, but
 WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 General Public License for more details.

 You should have received a copy of the GNU General Public License
 along with this program.  If not, see
 <https://www.gnu.org/licenses/>.
 */

import Foundation

/**
 A binary digit which can be `.zero` or `.one`
 */
public enum Bit: UInt8 {
    case zero = 0
    case one  = 1
}

/// Specifies the position of an individual bit in a larger collection
/// of bits.
///
/// Introduced to avoid misunderstandings between native numbering of
/// bits (0...7), and ASN.1 numbering of bits (1...8).
public enum BitPosition {

    /**
     Bit position counting from 0
     */
    case zeroBased(Int)

    /**
     Bit position counting from 1
     */
    case oneBased(Int)

    public func bitIndex() -> Int {
        switch self {
        case .zeroBased(let pos): pos
        case .oneBased(let pos): pos - 1
        }
    }

    public func bitMask() -> Octet {
        Octet(1) << bitIndex()
    }

}  // enum BitPosition

/**
 A sequence of bits.
 */
public struct BitString {

    public private(set) var unused: Int = 0

    public private(set) var octets: Octets = []

    static public let EMPTY = BitString()

    public var count: Int { octets.count * 8 - unused }

    public init() {
    }

    init(_ octets: any Collection<Octet>, unused: Int) {
        self.unused = unused
        self.octets = Octets(octets)
    }

    public init(count: Int) {
        let (q,r) = count.quotientAndRemainder(dividingBy: 8)
        if r == 0 {
            self.octets = Octets(repeating: 0x00, count: q)
        } else {
            self.octets = Octets(repeating: 0x00, count: 1 + q)
            self.unused = 8 - r
        }
    }

    private func getIndex(at position: BitPosition) throws -> (Octets.Index, BitPosition) {
        let bitIndex: Int = position.bitIndex()
        guard bitIndex < self.count else {
            throw InvalidArgument.bitstring_position_out_of_bounds
        }
        //    1          v
        // +-10987654-+-3210-----+ // zero-based right->left
        // +-01234567-+-89ab-----+ // zero-based left->right
        // | xxxxxxxx | xxxx.... | // bits: x=used, .=unused
        // +-01234567-+-01234567-+ // bit index left->right
        // +-76543210-+-76543210-+ // bit index right->left
        //      [0]        [1]     // octet index
        let reversedPosition = count - bitIndex - 1
        let (octetIndex, bitIndexReversed) = reversedPosition.quotientAndRemainder(dividingBy: 8)
        return (octetIndex, .zeroBased(7 - bitIndexReversed))
    }

    public func isBitSet(at position: BitPosition) throws -> Bool {
        let (octetIndex, bitPosition) = try getIndex(at: position)
        return octets[octetIndex].isBitSet(at: bitPosition)
    }

    public mutating func setBit(at position: BitPosition) throws {
        let (octetIndex, bitPosition) = try getIndex(at: position)
        octets[octetIndex].setBit(at: bitPosition)
    }

    public mutating func clearBit(at position: BitPosition) throws {
        let (octetIndex, bitPosition) = try getIndex(at: position)
        octets[octetIndex].clearBit(at: bitPosition)
    }
}

extension BitString: Sendable {
}

extension Octet {

    /**
     Tests whether the  bit at the specified position is set.

     - Parameter position: The position of the bit to test.
     - Returns: `true` if the specified bit is set; otherwise `false`.
     */
    @inlinable
    public func isBitSet(at position: BitPosition) -> Bool {
        (self & position.bitMask()) != 0
    }

    @inlinable
    public mutating func setBit(at position: BitPosition) {
        self |= position.bitMask()

    }

    @inlinable
    public mutating func clearBit(at position: BitPosition) {
        self &= ~position.bitMask()
    }

    /**
     Tests whether the most significant bit (MSB) is set.

     - Returns: `true` if the MSB is set; otherwise `false`.
     */
    @inlinable
    public var isMSBSet: Bool {
        isBitSet(at: .oneBased(8))
    }
}
