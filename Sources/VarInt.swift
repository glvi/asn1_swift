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

/// ASN.1 variable-length signed integer.
///
/// - Warning: Not intended for use in computations.
/// Treat as an intermediate in the conversion from encoding
/// to machine integer
public struct VarInt: Sendable, ExpressibleByIntegerLiteral, Equatable, Hashable {

    // - MARK: Storage

    private var _head: Octet

    private var _tail: Octets  // msb+1 -> lsb: startIndex -> endIndex

    /**
     The most significant octet of the encoded integer.

     When representing negative integers in ASN.1, this octet will
     have its most significant bit set.
     */
    var head: Octet { _head }

    /**
     The tail octets following the head octet, from most to least
     significant.
     */
    var tail: OctetsSlice { _tail[...] }

    /**
     The number of octets required for the encoding of this signed
     integer.
     */
    var count: Int { 1 + tail.count }

    /**
     The number of bits required for the encoding of this signed
     integer.

     Always a multiple of 8
     */
    var bitWidth: Int { 8 * count }

    /**
     A Boolean value indicating whether the signed integer
     represented by this ASN.1 variable-length encoding is
     negative.
     */
    var isNegative: Bool { _head.isMSBSet }

    /**
     Initialises an ASN.1 variable-length signed integer with the
     specified `head` octet and the `tail` initially empty.

     - Parameter head: an octet. Defaults to `0x00`.
     */
    internal init(head: Octet = 0x00) {
        self._head = head
        self._tail = []
    }

    /**
     Splits the tail and returns a tuple of the head octet,
     the first element of the tail, and the remainder of the tail.

     - Parameters:
       - head: The head octet of an ASN.1 integer.
       - tail: The tail of an ASN.1 integer.
     - Returns: An optional tuple containing:
       1. The original `head` octet,
       2. The first element of `tail`, and
       3. The remaining elements of `tail`.

       Returns `nil` if `tail` is empty.
     */
    private static func splitTail<C: Collection>(
        _ head: Octet,
        _ tail: C
    ) -> (Octet, Octet, C.SubSequence)? where C.Element == Octet {
        guard let second = tail.first else { return nil }
        let thirdAndMore = tail.dropFirst()
        return (head, second, thirdAndMore)
    }

    /**
     Normalises the head and tail octets of an ASN.1 integer by
     recursively removing leading padding bytes that do not affect
     the integer's value.

     - Parameters:
       - head: The most significant octet of an ASN.1 integer.
       - tail: The remaining part of the integer's encoding.
     - Returns: A normalised tuple containing the `head` octet and
       a slice of the `tail` that follows it.
     */
    private static func normalised<C: Collection>(
        _ head: Octet,
        _ tail: C
    ) -> (Octet, C.SubSequence) where C.Element == Octet {
        splitTail(head, tail).map {
            switch $0 {
            case (0x00, let second, let more) where second.leadingZeroBitCount > 0:
                normalised(second, more)
            case (0xff, let second, let more) where second.leadingZeroBitCount == 0:
                normalised(second, more)
            default:
                (head, tail[...])
            }
        } ?? (head, tail[...])
    }

    /**
     Initialises an ASN.1 variable-length signed integer from a
     head octet and a tail collection of octets.

     The provided `head` and `tail` are normalised to remove any
     leading padding bytes that do not affect the integer's value
     before storing them in the struct.

     - Parameters:
       - head: The most significant octet of the ASN.1 integer.
       - tail: The remaining part of the integer's encoding.
     */
    internal init(head: Octet, tail: any Collection<Octet>) {
        let (head, tail) = Self.normalised(head, tail)
        self._head = head
        self._tail = Octets(tail)
    }

    internal init(pair: (Octet, any Collection<Octet>)) {
        self.init(head: pair.0, tail: pair.1)
    }

    /**
     Initialises an ASN.1 variable-length signed integer from an
     integer literal.

     This initialiser allows the `VarInt` struct to be initialised
     using integer literals, such as `VarInt(42)` or `VarInt(-128)`.
     The integer literal is converted into a big-endian byte
     sequence, with the most significant byte becoming the head of
     the ASN.1 integer, and the remaining bytes forming the tail.

     - Parameter value: An integer literal to convert into an
       ASN.1 variable-length signed integer.

     */
    public init(integerLiteral value: IntegerLiteralType) {
        self.init(value)
    }

    /**
     Initialises an ASN.1 variable-length signed integer from an
     8-bit signed integer.

     - Parameter source: An 8-bit signed integer to convert into
       an ASN.1 variable-length signed integer.
     */
    public init(_ source: Int8) {
        self.init(head: Octet(bitPattern: source))
    }

    /**
     Initialises an ASN.1 variable-length signed integer from a
     fixed-width signed integer type.

     This initialiser converts a value of any signed
     `FixedWidthInteger` type into an ASN.1 variable-length signed
     integer. The fixed-width integer value is converted into a
     big-endian byte sequence, with the most significant byte
     becoming the head of the ASN.1 integer, and the remaining
     bytes forming the tail.

     - Parameter source: A fixed-width signed integer to convert
       into an ASN.1 variable-length signed integer.
     */
    public init<S>(_ source: S) where S: FixedWidthInteger & SignedInteger {
        let octets: Data = withUnsafeBytes(of: source.bigEndian) { Data($0) }
        self.init(head: octets.first!, tail: octets.dropFirst())
    }

    /**
     Initialises an ASN.1 variable-length signed integer from a
     fixed-width unsigned integer type.

     This initialiser converts a value of any unsigned
     `FixedWidthInteger` type into an ASN.1 variable-length signed
     integer. The fixed-width integer value is converted into a
     big-endian byte sequence, with the most significant byte
     becoming the head of the ASN.1 integer, and the remaining
     bytes forming the tail.

     - Parameter source: A fixed-width unsigned integer to convert
       into an ASN.1 variable-length signed integer.
     */
    public init<S>(_ source: S) where S: FixedWidthInteger & UnsignedInteger {
        let octets: Data = withUnsafeBytes(of: source.bigEndian) { Data($0) }
        self.init(head: 0, tail: octets)
    }

    /**
     Converts this ASN.1 variable-length signed integer to a
     fixed-width signed integer.

     - Parameter type: a fixed-width signed integer type
     - Returns: the value of this ASN.1 variable-length signed
       integer converted into the specified fixed-width signed
       integer type
     - Throws: ``ASN1/ConversionError/integer_out_of_bounds``
       when this integer values does not fit into the specified
       fixed-width signed integer type
     */
    func convert<R>(to type: R.Type) throws -> R where R: FixedWidthInteger & SignedInteger {
        guard self.bitWidth <= R.bitWidth else {
            throw ConversionError.integer_out_of_bounds
        }
        let padding = (R.bitWidth - self.bitWidth) >> 3
        let pfx =
            if _head.isMSBSet {
                ContiguousArray(repeating: Octet(0xff), count: padding)
            } else {
                ContiguousArray(repeating: Octet(0x00), count: padding)
            }
        let padded = pfx + [_head] + _tail
        return padded.withUnsafeBytes { bytes in
            bytes.load(as: R.self).bigEndian
        }
    }

}  // struct VarInt

extension FixedWidthInteger {

    /**
     Initializes a fixed-width signed integer value from a `VarInt`
     source.

     - Parameter source: a value of ASN.1 variable-length signed integer type
     */
    public init?(_ source: VarInt) where Self: SignedInteger {
        let byteWidth = Self.bitWidth >> 3
        if source.tail.count < byteWidth {
            let head = Int8(bitPattern: source.head)
            self.init(source.tail.reduce(Self(head)) { ($0 << 8) | Self($1) })
        } else {
            return nil
        }
    }

    /**
     Initializes a fixed-width unsigned integer value from a `VarInt`
     source.

     - Parameter source: a value of ASN.1 variable-length signed integer type
     */
    public init?(_ source: VarInt) where Self: UnsignedInteger {
        let byteWidth = Self.bitWidth >> 3
        if source.tail.count < byteWidth && source.head <= 0x7f
            || source.tail.count == byteWidth && source.head == 0x00
        {
            self.init(source.tail.reduce(Self(source.head)) { ($0 << 8) | Self($1) })
        } else {
            return nil
        }
    }

}

extension Int8 {
    public init?(_ source: VarInt) {
        switch source.tail.count {
        case 0:
            self.init(bitPattern: source.head)
        default:
            return nil
        }
    }
}
