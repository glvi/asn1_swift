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

extension Octet {

    /**
     Returns the ASN.1 [tag class](``ASN1/TagClass``) encoded in this octet.

     - Returns: a tag class value
     */
    var tagClass: TagClass {
        // Bit numbering in acc. w. X.690 6.2
        if isBitSet(at: .oneBased(8)) {
            if isBitSet(at: .oneBased(7)) {
                .PRIVATE
            } else {
                .CONTEXT_SPECIFIC
            }
        } else {
            if isBitSet(at: .oneBased(7)) {
                .APPLICATION
            } else {
                .UNIVERSAL
            }
        }
    }

    /**
     Returns the ASN.1 [tag kind](``ASN1/TagKind``) encoded in this octet.

     - Returns: whether the encoded ASN.1 value is primitive or constructed
     */
    var tagKind: TagKind {
        if isBitSet(at: .oneBased(6)) {
            return .CONSTRUCTED
        } else {
            return .PRIMITIVE
        }
    }

}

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

        /**
         Returns the ASN.1 [tag class](``ASN1/TagClass``) at the
         current read position.

         Looks at the current read position of the byte buffer,
         assuming it holds the initial octet of an encoded ASN.1
         tag and returns the class of the encoded tag.

         - Returns: the tag class of the encoded ASN.1 value
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer has been exhausted
         */
        func peekTagClass() throws -> TagClass {
            try peekOctet().tagClass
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
           when the byte buffer has been exhausted
         */
        func peekTagKind() throws -> TagKind {
            try peekOctet().tagKind
        }

        /**
         Returns the ASN.1 [tag number](``ASN1/TagNumber``) at the
         current read position.

         Looks at the current read position of the byte buffer,
         assuming it holds the consecutive octets of an ASN.1 tag
         number, and returns that number.

         - Returns: a tag number
         - Throws: ``ASN1/DecodingError/no_transaction``
           when this function is invoked outside a transaction
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer has been exhausted
         */
        func readTagNumber() throws -> TagNumber {
            let head = try readOctet()
            let shortTagNumber: UInt8 = head & 0b0001_1111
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

        /**
         Returns the ASN.1 [tag](``ASN1/Tag``) at the current read
         position.

         Looks at the current read position of the byte buffer,
         assuming it holds the consecutive octets of an ASN.1 tag,
         and returns that tag.

         - Returns: a tag
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer has been exhausted
         */
        func readTag() throws -> Tag {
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
         - Throws: ``ASN1/DecodingError/no_transaction``
           when this function is invoked outside a transaction
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer has been exhausted
         */
        func readLengthForm() throws -> LengthForm {
            let firstOctet = try readOctet()
            switch firstOctet {
            case 0...0b0111_1111:
                return .definite(.short(firstOctet))
            case 0b1000_0000:
                return .indefinite
            case 0b1111_1111:
                // in acc. with X.690 8.1.3.5 c)
                throw DecodingError.length_value_illegal
            default:
                var longForm: Octets = []
                let numLenOcts = firstOctet & 0b0111_1111
                for _ in 1...numLenOcts {
                    longForm.append(try readOctet())
                }
                return .definite(.long(longForm))
            }
        }

        /**
         Expects and reads an ASN.1 boolean.

         Expects an ASN.1 tag of `UNIVERSAL 1` with primitive
         encoding.

         Expects the length in definite form with a value of `1`.

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the boolean is restored.

         - Returns: `true` or `false`
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer has been exhausted
         - Throws: ``ASN1/DecodingError/unexpected_tag(expected:actual:)``
           when an unexpected tag is encountered.
         - Throws: ``ASN1/DecodingError/length_value_illegal``
           when an unexpected length value is encountered.
         - Throws: ``ASN1/ConversionError/indefinite_length``
           when an indefinite length form is encountered.
         */
        public func expectBoolean() throws -> Bool {
            try self.withTransaction {
                let exp = Tag(universal: .UNIVERSAL_BOOLEAN)
                let tag = try self.readTag()
                guard tag == exp else {
                    throw DecodingError.unexpected_tag(
                        expected: exp,
                        actual: tag)
                }
                let lengthForm = try self.readLengthForm()
                guard case .definite(let definiteLengthForm) = lengthForm else {
                    throw ConversionError.indefinite_length
                }
                let len = try definiteLengthForm.convert(to: UInt.self)
                guard len == 1 else {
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
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer has been exhausted
         - Throws: ``ASN1/DecodingError/unexpected_tag(expected:actual:)``
           when an unexpected tag is encountered.
         - Throws: ``ASN1/DecodingError/length_value_illegal``
           when an unexpected length is encountered.
         - Throws: ``ASN1/ConversionError/indefinite_length``
           if the length is indefinite.
         */
        public func expectInteger() throws -> VarInt {
            try self.withTransaction {
                let exp = Tag(universal: .UNIVERSAL_INTEGER)
                let tag = try self.readTag()
                guard tag == exp else {
                    throw DecodingError.unexpected_tag(
                        expected: exp,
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
                return try self.readVarInt(count: PInt(len))
            }
        }

        /**
         Expects and reads an ASN.1 bit string.

         Expects an ASN.1 tag of `UNIVERSAL 3` with primitive
         encoding.

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the bit string is restored.

         - Returns:  an ASN.1 bit string
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer has been exhausted
         - Throws: ``ASN1/DecodingError/unexpected_tag(expected:actual:)``
           when an unexpected tag is encountered.
         - Throws: ``ASN1/DecodingError/length_value_illegal``
           when an unexpected length is encountered.
         - Throws: ``ASN1/ImplementationState/feature_not_implemented``
           if the bit string is not primitive.
         - Throws: ``ASN1/ConversionError/indefinite_length``
           if the bit string is primitive, and the length is indefinite.
         */
        public func expectBitString() throws -> BitString {
            try self.withTransaction {
                let exp = Tag(universal: .UNIVERSAL_BITSTRING)
                let tag = try self.readTag()
                guard
                    case .UNIVERSAL = tag.cls,
                    tag.number == TagNumber.UNIVERSAL_BITSTRING
                else {
                    throw DecodingError.unexpected_tag(expected: exp, actual: tag)
                }
                guard case .PRIMITIVE = tag.pc else {
                    throw ImplementationState
                        .feature_not_implemented("Constructed bit string")
                }
                let lengthForm = try self.readLengthForm()
                guard case .definite(let definiteLengthForm) = lengthForm else {
                    throw ConversionError.indefinite_length
                }
                let len = try definiteLengthForm.convert(to: UInt.self)
                return try self.readBitString(count: PInt(len))
            }
        }

        public func expectOctetString() throws -> Octets {
            throw ImplementationState
                .feature_not_implemented(#function)
        }

        /**
         Expects and reads an ASN.1 Null.

         Expects an ASN.1 tag of `UNIVERSAL 5` with primitive
         encoding.

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the null is restored.

         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer has been exhausted
         - Throws: ``ASN1/DecodingError/unexpected_tag(expected:actual:)``
           when an unexpected tag is encountered.
         - Throws: ``ASN1/DecodingError/length_value_illegal``
           when an unexpected length is encountered.
         - Throws: ``ASN1/ConversionError/indefinite_length``
           if the length form is indefinite.
         */
        public func expectNull() throws {
            try self.withTransaction {
                let exp = Tag(universal: .UNIVERSAL_NULL)
                let tag = try self.readTag()
                guard tag == exp else {
                    throw DecodingError
                        .unexpected_tag(expected: exp, actual: tag)
                }
                let lengthForm = try self.readLengthForm()
                guard case .definite(let definiteLengthForm) = lengthForm else {
                    throw ConversionError.indefinite_length
                }
                let len = try definiteLengthForm.convert(to: UInt.self)
                guard len == 0 else {
                    throw DecodingError.length_value_illegal
                }
            }
        }

        /**
         Returns a bit string from the byte buffer.

         - Parameter count: number of octets (> 0) to decode
         - Returns: a bit string.
         - Throws: ``ASN1/DecodingError/no_transaction``
           when this function is invoked outside a transaction
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         */
        public func readBitString(
            count n: PInt
        ) throws -> BitString {
            let (unused, octets) = try self.readNonEmptyOctets(count: n)
            return BitString(octets, unused: Int(unused))
        }

        /**
         Returns a floating-point value from the current read
         position.

         - Parameter count: number of octets (> 0) to decode
         - Returns: a floating-point value
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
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
            count n: PInt
        ) throws -> Double {
            try self.withTransaction {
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
