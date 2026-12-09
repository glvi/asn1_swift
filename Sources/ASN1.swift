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

/// A single octet.
///
/// This typealias is an alias for ``UInt8`` and represents a single
/// byte  value in ASN.1 encodings.
public typealias Octet = UInt8

/// An array of octets.
///
/// This typealias represents a contiguous sequence of byte values in
/// ASN.1 encodings
public typealias Octets = ContiguousArray<Octet>

/// A slice of octets.
///
/// This typealias is a view into ``Octets`` and represents a
/// contiguous range of octets.
public typealias OctetsSlice = Octets.SubSequence

/// Tag numbers of ASN.1 universal types as per ITU-T Rec. X.680
/// (02/2021) 8.4
public let universalTags: [Int: String] = [
    1: "BOOLEAN",
    2: "INTEGER",
    3: "BIT-STRING",
    4: "OCTET-STRING",
    5: "NULL",
    6: "OBJECT-IDENTIFIER",
    7: "OBJECT-DESCRIPTOR",
    8: "EXTERNAL|INSTANCE-OF",
    9: "REAL",
    10: "ENUMERATED",
    11: "EMBEDDED-PDV",
    12: "UTF8-STRING",
    13: "RELATIVE-OBJECT-IDENTIFIER",
    14: "TIME",
    16: "SEQUENCE(OF)",
    17: "SET(OF)",
    18: "NUMERIC-STRING",
    19: "PRINTABLE-STRING",
    20: "TELETEX-STRING",
    21: "VIDEOTEX-STRING",
    22: "IA5-STRING",
    23: "UTC-TIME",
    24: "GENERALIZED-TIME",
    25: "GRAPHIC-STRING",
    26: "VISIBLE-STRING",
    27: "GENERAL-STRING",
    28: "UNIVERSAL-STRING",
    29: "UNRESTRICTED-CHARACTER-STRING",
    30: "BMP-STRING",
    31: "DATE",
    32: "TIME-OF-DAY",
    33: "DATE-TIME",
    34: "DURATION",
    35: "OID-INTERNATIONAL-RESOURCE",
    36: "RELATIVE-OID-INTERNATIONAL-RESOURCE",
]

/// ASN.1 tag class
public enum TagClass: Sendable {
    /// Tag class `UNIVERSAL`
    case UNIVERSAL
    /// Tag class `APPLICATION`
    case APPLICATION
    /// Tag class `CONTEXT-SPECIFIC`
    case CONTEXT_SPECIFIC
    /// Tag class `PRIVATE`
    case PRIVATE
}

/// ASN.1 tag kind
public enum TagKind: Sendable {
    /// Primitive tag
    case PRIMITIVE
    /// Constructed tag
    case CONSTRUCTED
}

/// ASN.1 tag number.
///
/// ASN.1 tag numbers can be represented in *short* or *long* form.
///
/// Short form represents numbers in the range `0...30`.
///
/// Long form represents arbitrary numbers, even those exceeding typical
/// machine ranges, but is restricted to numbers in the range `31...∞`.
///
/// In short form, ASN.1 tag numbers are held in a single 5-bit value,
/// with the value `0b00011111` being invalid.
///
/// In long form, ASN.1 tag numbers are held in an array of 7-bit values
/// (septets) in big-endian order, starting with the most significant
/// septet, ending with the least significant septet, and with no leading zeros.
///
/// - Note: For numbers in the range `0...30`, there is an obvious choice
///   for the sender whether to use short form or long form. According to
///   X.690 8.1.2.2, tag numbers in the range `0...30` **SHALL** be encoded
///   in short form, and tag numbers in the range `31...∞` **SHALL** be
///   encoded in long form.
public enum TagNumber: Sendable, Equatable, Hashable {

    public static let END_OF_CONTENT        = TagNumber(uint: UInt(0))
    public static let UNIVERSAL_BOOLEAN     = TagNumber(uint: UInt(1))
    public static let UNIVERSAL_INTEGER     = TagNumber(uint: UInt(2))
    public static let UNIVERSAL_BITSTRING   = TagNumber(uint: UInt(3))
    public static let UNIVERSAL_OCTETSTRING = TagNumber(uint: UInt(4))
    public static let UNIVERSAL_NULL        = TagNumber(uint: UInt(5))

    /**
     Represents a short form tag number in the range `0...30`.
     */
    case short(Octet)

    /**
     Represents a long form tag number in the range `31...∞`.
     */
    case long(Octets)

    /**
     Initialises an ASN.1 tag number from a numerical value

     - Parameter from: an unsigned integer
     */
    public init<T: UnsignedInteger>(uint from: T) {
        if from <= T(30) {
            self = .short(Octet(from))
        } else {
            precondition(30 < from)
            var from = from
            var longFormLE = Octets()
            while from > 0 {
                longFormLE.append(Octet(truncatingIfNeeded: from & 0b01111111))
                from >>= 7
            }
            let longFormBE = Array(longFormLE.reversed())
            assert(longFormBE.count > 0)
            assert(longFormBE[0] != 0)
            self = .long(Octets(longFormBE))
        }
    }

    /// Converts the ASN.1 tag number to a fixed-width unsigned
    /// integer type.
    ///
    /// This function handles both short and long form tag numbers:
    /// - For short form, it directly converts the numeric value
    ///   if the target type has sufficient bit width (at least 5
    ///   bits).
    /// - For long form, it decodes the septets and constructs the
    ///   integer value, ensuring the result fits within the
    ///   target type's bit width.
    ///
    /// - Parameter type: The target integer type to convert to.
    /// - Returns: The converted value as the target integer type.
    /// - Throws: ``ASN1/ConversionError/tag_number_out_of_bounds``
    ///   if the tag number cannot be represented in the target
    ///   integer type
    public func to<T>(_ type: T.Type) throws -> T
    where T: FixedWidthInteger & UnsignedInteger {
        switch self {
        case .short(let num):
            guard 5 <= T.bitWidth else {
                throw ConversionError.tag_number_out_of_bounds
            }
            return T(num)
        case .long(let septets):
            guard septets.count * 7 <= T.bitWidth else {
                throw ConversionError.tag_number_out_of_bounds
            }
            return septets.reduce(T.zero) { acc, septet in
                (acc << 7) | (T(septet) & 0b0111_1111)
            }
        }
    }
}

/// An ASN.1 tag identifies an ASN.1 data type.
///
/// An ASN.1 tag consists of:
/// - The tag class,
/// - The p/c flag, and
/// - The numerical identifier.
///
/// The tag class and tag number, possibly together with an ASN.1
/// protocol definition, uniquely determine the ASN.1 data type.
public struct Tag: Equatable, Hashable, Sendable, CustomStringConvertible {

    public let cls: TagClass
    public let pc: TagKind
    public let number: TagNumber

    init(cls: TagClass, pc: TagKind, number: TagNumber) {
        self.cls = cls
        self.pc = pc
        self.number = number
    }

    init(universal tagNumber: TagNumber, _ pc: TagKind = .PRIMITIVE) {
        self.init(cls: .UNIVERSAL, pc: pc, number: tagNumber)
    }

    /**
     `true` if the ASN.1 tag class is `UNIVERSAL`
     */
    public var isUniversal: Bool { cls == .UNIVERSAL }

    /**
     `true` if the ASN.1 tag class is `APPLICATION`
     */
    public var isApplication: Bool { cls == .APPLICATION }

    /**
     `true` if the ASN.1 tag class is `CONTEXT_SPECIFIC`
     */
    public var isContextSpecific: Bool { cls == .CONTEXT_SPECIFIC }

    /**
     `true` if the ASN.1 tag class is `PRIVATE`
     */
    public var isPrivate: Bool { cls == .PRIVATE }

    /**
     `true` if the ASN.1 encoding is primitive; `false` otherwise
     */
    public var isPrimitive: Bool { pc == .PRIMITIVE }

    /**
     `true` if the ASN.1 encoding is constructed; `false` otherwise
     */
    public var isConstructed: Bool { pc == .CONSTRUCTED }

    /**
     A text representation of the ASN.1 tag.
     */
    public var description: String {
        let typeString = {
            guard
                case .UNIVERSAL = self.cls,
                let tagNum = try? self.number.to(UInt.self),
                let str = universalTags[Int(tagNum)]
            else {
                return "\(self.cls) \(self.number)"
            }
            return str
        }
        return "\(typeString()) \(self.pc)"
    }

    /// Imparts an equality relation on ASN.1 tags.
    /// - Parameters:
    ///   - lhs: The left-hand side ASN.1 tag to compare.
    ///   - rhs: The right-hand side ASN.1 tag to compare.
    /// - Returns: `true` if the ASN.1 tags are equal; otherwise, `false`.
    public static func == (lhs: Tag, rhs: Tag) -> Bool {
        lhs.cls == rhs.cls && lhs.number == rhs.number
    }

    /// Hashes the class and number properties into the provided hasher.
    ///
    /// This method combines the `cls` and `number` properties of the instance
    /// into the given `Hasher`, allowing instances to be used in hash-based
    /// collections like `Set` or as dictionary keys.
    ///
    /// - Parameter hasher: The hasher to which the class and number properties will be combined.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(cls)
        hasher.combine(number)
    }
}

/// An enumeration representing ASN.1 definite length forms.
///
/// Definite length forms come in two variants:
/// - short form that can cover values in the range `0...127`, and
/// - long form that can cover arbitrary values.
public enum DefiniteLengthForm: Equatable, Hashable, Sendable, CustomStringConvertible {

    /**
     ASN.1 definite length in short form
     */
    case short(Octet)

    /**
     ASN.1 definite length in long form

     The octets encode a binary integer with the most significant octet at index 0,
     the next significant octet at index 1, and so on.

     There shall be no leading zeroes in the octets. In consequence, the first octet in the
     sequence is not zero, and the number 0 is represented by an empty sequence.
     */
    case long(Octets)

    /**
     A textual representation of an ASN.1 length value
     */
    public var description: String {
        switch self {
        case .short(let n): return "\(n)"
        case .long(let ns): return "\(ns)"
        }
    }

    /**
     Initialises an ASN.1 definite length from an unsigned integer

     - Parameter value: an unsigned integer
     */
    public init(uint value: some FixedWidthInteger & UnsignedInteger) {
        switch value {
        case 0...127:
            self = .short(Octet(truncatingIfNeeded: value))
        default:
            let octets = withUnsafeBytes(of: value.bigEndian) { bytes in
                Octets(bytes.drop { $0 == 0 })
            }
            self = .long(octets)
        }
    }

    public var isZero: Bool {
        switch self {
        case .short(let octet):
            octet == .zero
        case .long(let octets):
            octets.drop { $0 == .zero }.isEmpty
        }
    }

    /**
     Converts an ASN.1 definite length form to a fixed-width unsigned
     integer type.

     - For short form, it directly converts the numeric value if the
       target type has sufficient bit width (at least 8 bits).
     - For long form. it constructs the integer value, ensuring the
       result fits within the target type's bit width.

     - Parameter type: The target integer type to convert to.
     - Returns: The converted value as the target integer type
     - Throws: ``ASN1/ConversionError/length_out_of_bounds``
       if the length exceeds the bit width of the target integer
       type.
     */
    public func convert<T>(to type: T.Type) throws -> T
    where T: FixedWidthInteger & UnsignedInteger {
        switch self {
        case .short(let len):
            guard 8 <= T.bitWidth else {
                throw ConversionError.length_out_of_bounds
            }
            return T(len)
        case .long(let octets):
            guard octets.count * 8 <= T.bitWidth else {
                throw ConversionError.length_out_of_bounds
            }
            return octets.reduce(T.zero) { ($0 << 8) | T($1) }
        }
    }
}

/// An enumeration representing ASN.1 length encoding formats.
///
/// The length field in ASN.1 can be encoded in three ways:
/// - **Definite short form**: For values in the range of
///   `0...127`,
/// - **Definite long form**: For arbitrary values, or
/// - **Indefinite form**: Used in constructed types to indicate
///   that the content is terminated by an end-of-content marker
///   rather than a specific length.
///
/// - SeeAlso: [ITU-T X.690. ASN.1 encoding rules](https://www.itu.int/rec/T-REC-X.690)
///
/// - Note:
///
///   A sender **SHALL** use the definite form if the
///   encoding is [primitive](``ASN1/Tag/isPrimitive``).
///
///   [X.690 8.1.3.2 a)](https://www.itu.int/rec/T-REC-X.690)
///
/// - Note:
///
///   A sender **SHALL** use either the definite form or the
///   indefinite form if the encoding is constructed and all
///   immediately available.
///
///   [X.690 8.1.3.2 b)](https://www.itu.int/rec/T-REC-X.690)
///
/// - Note:
///
///   A sender **SHALL** use the indefinite form if the encoding
///   is constructed and is not all immediately available.
///
///   [X.690 8.1.3.2 c)](https://www.itu.int/rec/T-REC-X.690)
public enum LengthForm:
    Equatable, Hashable, Sendable, CustomStringConvertible
{
    /**
     ASN.1 definite length
     */
    case definite(DefiniteLengthForm)

    /**
     ASN.1 indefinite length
     */
    case indefinite

    /**
     A textual representation of an ASN.1 length value
     */
    public var description: String {
        switch self {
        case .definite(let d): return "\(d)"
        case .indefinite: return "indefinite"
        }
    }
}  // enum LengthForm

extension FixedWidthInteger {
    /**
     Initialises a machine integer to the value of the specified positive integer.

     If the positive integer value does not fit into this fixed-width integer type, then this
     will cause a run-time error.

     - Parameter pint: a positive integer
     */
    public init?(_ pint: PInt)  {
        self.init(pint.base)
        self += 1
    }

}

/// Represents positive integers in the range `1...max` where *max* is 4294967296
/// on 32-bit platforms, and 18446744073709551616 on 64-bit platforms.
public struct PInt {

    fileprivate typealias Base = UInt

    fileprivate var base: Base

    public static let min = Self(base: .zero)

    public static let max = Self(base: .max)

    fileprivate init(base value: Base) {
        self.base = value
    }

    public init(_ uint: UInt) {
        self.init(base: uint - 1)
    }

    prefix public static func + (lhs: Self) -> PInt {
        Self(base: +lhs.base)
    }

    public static func + (lhs: Self, rhs: any BinaryInteger) -> Self {
        Self(base: lhs.base + Base(rhs))
    }

    public static func - (lhs: Self, rhs: any BinaryInteger) -> Self {
        Self(base: lhs.base - Base(rhs))
    }

    public static func += (lhs: inout Self, rhs: any BinaryInteger) {
        lhs.base += Base(rhs)
    }

    public static func -= (lhs: inout Self, rhs: any BinaryInteger) {
        lhs.base -= Base(rhs)
    }

}

extension PInt: Comparable {
    public static func < (lhs: PInt, rhs: PInt) -> Bool {
        lhs.base < rhs.base
    }
}

extension PInt: Equatable {
}

extension PInt: ExpressibleByIntegerLiteral {

    public init(integerLiteral value: UInt) {
        self.init(value)
    }
}

extension PInt: Hashable {
}

extension PInt: Sendable {
}
