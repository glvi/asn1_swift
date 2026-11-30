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

/// ASN.1 Basic Encoding Rules (BER)
///
/// - SeeAlso: [ITU-T X.690](https://www.itu.int/rec/T-REC-X.690)
public enum BER {

    /**
     Decodes ASN.1 values in acc. w. Basic Encoding Rules (BER).

     - Note: On nomenclature:

       - Functions that are named `peekXYZ` do not change the read
         position.
       - Functions that are named `readXYZ` do update
         the read position.
       - Functions that are named `expectXYZ` verify that a tag
         encoding `XYZ` is present at the current read position, and if
         so, read the encoded value that follows.
     */
    public class Decoder: DecoderBase {

        // Tag number 0 is reserved by ITU-T X.680
        public static let TAG_BOOLEAN = Tag(predefined: 1)
        public static let TAG_INTEGER = Tag(predefined: 2)

        /**
         Returns the ASN.1 [tag class](``ASN1/TagClass``) at the
         current read position.

         Looks at the current read position of the byte buffer,
         assuming it holds the initial octet of an encoded ASN.1
         tag and returns the class of the encoded tag.

         - Returns: the tag class of the encoded ASN.1 value
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         */
        fileprivate func peekTagClass() throws -> TagClass {
            let octet = try peekOctet()
            // Bit numbering in acc. w. X.690 6.2
            if octet.isBitSet(at: .oneBased(8)) {
                if octet.isBitSet(at: .oneBased(7)) {
                    return .PRIVATE
                } else {
                    return .CONTEXT_SPECIFIC
                }
            } else {
                if octet.isBitSet(at: .oneBased(7)) {
                    return .APPLICATION
                } else {
                    return .UNIVERSAL
                }
            }
        }

        /**
         Returns the ASN.1 [tag kind](``ASN1/TagKind``) at the
         current read position.

         Looks at the current read position of the byte buffer,
         assuming it holds the initial octet of an encoded ASN.1
         tag and returns the kind of the encoded tag; that is,
         whether the encoded ASN.1 value is primitive or
         constructed.

         - Returns: whether the encoded ASN.1 value is primitive
           or constructed
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         */
        fileprivate func peekTagKind() throws -> TagKind {
            let initialOctet = try peekOctet()
            if initialOctet.isBitSet(at: .oneBased(6)) {
                return .CONSTRUCTED
            } else {
                return .PRIMITIVE
            }
        }

        /**
         Returns the ASN.1 [tag number](``ASN1/TagNumber``) at the
         current read position.

         Looks at the current read position of the byte buffer,
         assuming it holds the consecutive octets of an ASN.1 tag
         number, and returns that number.

         - Returns: a tag number
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         */
        public func readTagNumber() throws -> TagNumber {
            return try self.withTransaction {
                let firstOctet = try readOctet()
                let shortTagNumber: UInt8 = firstOctet & 0b0001_1111
                if shortTagNumber < 0b0001_1111 {
                    return .short(shortTagNumber)
                } else {
                    var longTagNumber: Octets = []
                    var nextOctet: Octet
                    repeat {
                        nextOctet = try readOctet()
                        longTagNumber.append(nextOctet & 0b0111_1111)
                    } while nextOctet.isMSBSet
                    return .long(longTagNumber)
                }
            }
        }

        /**
         Returns the ASN.1 [tag](``ASN1/Tag``) at the current read
         position.

         Looks at the current read position of the byte buffer,
         assuming it holds the consecutive octets of an ASN.1 tag,
         and returns that tag.

         - Returns: a tag
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         */
        public func readTag() throws -> Tag {
            let cls = try self.peekTagClass()
            let pc = try self.peekTagKind()
            let num = try self.readTagNumber()
            return Tag(cls: cls, pc: pc, number: num)
        }

        /**
         Returns the ASN.1 [length](``ASN1/Length``) form at the
         current read position.

         Assumes that the current read position of the byte
         buffer holds the encoding of an ASN.1 length, and returns
         the decoded length form.

         - Returns: a length form
         - Throws: ``ASN1/DecodingError/length_value_illegal``
           when the length value is illegal, see X.690 8.1.3.5 c)
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         */
        public func readLengthForm() throws -> LengthForm {
            return try self.withTransaction { () throws in
                let firstOctet = try readOctet()
                if firstOctet < 0b1000_0000 {
                    return .definite(.short(firstOctet))
                } else if firstOctet == 0b1000_0000 {
                    return .indefinite
                } else if firstOctet == 0b1111_1111 {
                    // in acc. with X.690 8.1.3.5 c)
                    throw DecodingError.length_value_illegal
                } else {
                    var longForm: Octets = []
                    let numLenOcts = firstOctet & 0b0111_1111
                    for _ in 1...numLenOcts {
                        longForm.append(try readOctet())
                    }
                    return .definite(.long(longForm))
                }
            }
        }

        /**
         Expects and reads an ASN.1 boolean.

         Expects an ASN.1 tag of `UNIVERSAL 1` with primitive
         encoding.

         Expects the length in definite short form with a value
         of `1`.

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the boolean is restored.

         - Returns: `true` or `false`
         - Throws: ``ASN1/DecodingError/unexpected_tag(expected:actual:)``
           when an unexpected tag is encountered.
         - Throws: ``ASN1/DecodingError/length_value_illegal``
           when an unexpected length is encountered.
         */
        public func expectBoolean() throws -> Bool {
            return try self.withTransaction {
                let tag = try self.readTag()
                guard tag == Self.TAG_BOOLEAN else {
                    throw DecodingError.unexpected_tag(
                        expected: Self.TAG_BOOLEAN,
                        actual: tag)
                }
                let len = try self.readLengthForm()
                guard case .definite(.short(let len)) = len, len == 1 else {
                    throw DecodingError.length_value_illegal
                }
                let val = try self.readOctet()
                return val != 0
            }
        }

        /**
         Expects and reads an ASN.1 integer.

         Expects an ASN.1 tag of `UNIVERSAL 2` with primitive
         encoding.

         The Basic Encoding Rules (BER) of X.690 specifies that
         the encoding of integers shall be primitive (8.3.1), and
         that primitive encodings shall use the definite length
         form (8.1.3.2 lit. a).

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the integer is restored.

         - Returns:  an ASN.1 variable-length signed integer
         - Throws: ``ASN1/DecodingError/unexpected_tag(expected:actual:)``
           when an unexpected tag is encountered.
         - Throws: ``ASN1/DecodingError/length_value_illegal``
           when an unexpected length is encountered.
         - Throws: ``ASN1/ConversionError/indefinite_length``
           if the length is indefinite.
         */
        public func expectInteger() throws -> VarInt {
            return try self.withTransaction {
                let tag = try self.readTag()
                guard tag == Self.TAG_INTEGER else {
                    throw DecodingError.unexpected_tag(
                        expected: Self.TAG_INTEGER,
                        actual: tag)
                }
                let lengthForm = try self.readLengthForm()
                guard case .definite(let definiteLengthForm) = lengthForm else {
                    throw ConversionError.indefinite_length
                }
                let len = try definiteLengthForm.convert(to: UInt.self)
                guard 0 < len else {
                    throw DecodingError.length_value_illegal
                }
                let octets = try self.readOctets(count: len)
                return VarInt(head: octets.first!, tail: octets.dropFirst())
            }
        }

        /**
         Returns a bit string from the byte buffer.

         - Parameter count: number of octets (> 0) to decode
         - Returns: a pair of an octet string, and the number of
           unused bits in the last octet
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         - Throws: ``ASN1/DecodingError/positive_count_required``
           when the count is not positive
         */
        public func readBitString(
            count n: any UnsignedInteger
        ) throws -> (UInt8, Data) {
            try self.readNonEmptyOctets(count: n)
        }

        /**
         Returns a floating-point value from the current read
         position.

         - Parameter count: number of octets (> 0) to decode
         - Returns: a floating-point value
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         - Throws: ``ASN1/DecodingError/positive_count_required``
           when the count is not positive
         - Throws: ``ASN1/ImplementationConstraint/iso_6093_nr3_required``
           when the encoded value is not marked as being in
           ISO 6093 NR3 form
         - Throws: ``ASN1/ImplementationConstraint/utf8_required``
           when the encoded value is not a UTF-8 string
         - Throws: ``ASN1/DecodingError/real_string_required``
           when the encoded value is not a textual representation
           of a floating-point value
         */
        public func readReal(
            count n: any UnsignedInteger
        ) throws -> Double {
            return try self.withTransaction { () throws in
                let (head, tail) = try self.readNonEmptyOctets(count: n)
                // can only do decimal encoding in ISO 6093 NR3 form
                guard head == 3 else {
                    throw ImplementationConstraint.iso_6093_nr3_required
                }
                guard let strRepr = String(bytes: tail, encoding: .utf8) else {
                    throw ImplementationConstraint.utf8_required
                }
                guard let value = Double(strRepr) else {
                    throw DecodingError.real_string_required
                }
                return value
            }
        }

    }  // end of BER.Decoder

}  // end of BER
