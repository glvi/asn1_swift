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

/// ASN.1 Distinguished Encoding Rules (DER)
///
/// - SeeAlso: [ITU-T X.690](https://www.itu.int/rec/T-REC-X.690)
/// - SeeAlso: [ITU-T X.680](https://www.itu.int/rec/T-REC-X.680)
public enum DER {

    public static let TAG_BITSTRING = Tag(predefined: 3)
    public static let TAG_OCTETSTRING = Tag(predefined: 4)
    public static let TAG_NULL = Tag(predefined: 5)
    public static let TAG_OID = Tag(predefined: 6)
    public static let TAG_OBJ_DESC = Tag(predefined: 7)
    public static let TAG_EXTERNAL = Tag(predefined: 8)
    public static let TAG_INSTANCE_OF = Tag(predefined: 8)
    public static let TAG_REAL = Tag(predefined: 9)
    public static let TAG_ENUMERATED = Tag(predefined: 10)
    public static let TAG_EMBEDDED_PDV = Tag(predefined: 11)
    public static let TAG_UTF8_STRING = Tag(predefined: 12)
    public static let TAG_RELATIVE_OID = Tag(predefined: 13)
    public static let TAG_TIME = Tag(predefined: 14)
    // Tag number 15 is reserved by ITU-T X.680
    public static let TAG_SEQUENCE = Tag(predefined: 16)
    public static let TAG_SET = Tag(predefined: 17)

    /**
     Decodes ASN.1 values in acc. w.
     Distinguished Encoding Rules (DER).
     */
    public class Decoder: BER.Decoder {

        /**
         Returns the numerical value of the ASN.1
         [length](``ASN1/Length``) at the current read position.

         Looks at the current read position of the byte buffer,
         assuming it holds the consecutive octets of an ASN.1
         length, and returns the numerical value of that length.

         In contrast to the BER, under the DER, encoding the
         length of an ASN.1 value must be definite, and therefore
         a length value can always be transformed into a
         fixed-width unsigned integer, provided the target type
         has sufficient bit width.

         - Returns: a fixed-width unsigned integer
         - Throws: ``ASN1/ConversionError/indefinite_length``
           if the length is indefinite.
         - Throws: ``ASN1/ConversionError/length_out_of_bounds``
           if the length exceeds the bit width of the target
           integer type.
         - Throws: ``ASN1/DecodingError/length_value_illegal``
           when the length value is illegal as specified by
           X.690 8.1.3.5 c)
         - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
           when the byte buffer is empty
         */
        public func readLength<T>() throws -> T
        where T: FixedWidthInteger & UnsignedInteger {
            return try self.withTransaction {
                let lengthForm: LengthForm = try self.readLengthForm()
                guard case .definite(let definiteLengthForm) = lengthForm else {
                    throw ConversionError.indefinite_length
                }
                return try definiteLengthForm.convert(to: T.self)
            }
        }

        /**
         Expects and reads an ASN.1 boolean.

         Expects an ASN.1 tag of `UNIVERSAL 1` with primitive
         encoding.

         Expects the length in definite short form with a value
         of `1`.

         Expects a truth value of either `0b00000000` or
         `0b11111111`.

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the boolean is restored.

         - Returns: `true` or `false`
         - Throws: ``ASN1/DecodingError/unexpected_tag(expected:actual:)``
         when an unexpected tag is encountered.
         - Throws: ``ASN1/DecodingError/length_value_illegal``
         when an unexpected length is encountered.
         - Throws: ``ASN1/DecodingError/boolean_value_illegal(_:)``
         when an unexpected value is encountered.
         */
        public override func expectBoolean() throws -> Bool {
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
                return switch val {
                case 0b00000000:
                    false
                case 0b11111111:
                    true
                default:
                    throw
                        DecodingError
                        .boolean_value_illegal(val)
                }
            }
        }

        /**
         Expects and reads an ASN.1 integer, first the tag, then
         the length, then the contents.

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the integer is restored.

         - Returns: an unsigned integer of type `R`
         */
        public func expectUnsigned<R>() throws -> R
        where R: FixedWidthInteger & UnsignedInteger {
            return try self.withTransaction {
                let tag = try self.readTag()
                guard tag == Self.TAG_INTEGER else {
                    throw DecodingError.unexpected_tag(
                        expected: Self.TAG_INTEGER, actual: tag)
                }
                let len: UInt = try self.readLength()
                return try self.readUnsigned(count: len)
            }
        }

        /**
         Expects and reads an ASN.1 bit string, first the tag,
         then the length, then the contents.

         Use with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the bitstring is restored.

         - Returns:
           a pair of the number of unused bits in the last octet,
           and a sequence of octets.
         */
        public func expectBitString() throws -> (UInt8, Data) {
            return try self.withTransaction {
                let tag = try self.readTag()
                guard tag == TAG_BITSTRING else {
                    throw DecodingError.unexpected_tag(
                        expected: TAG_BITSTRING,
                        actual: tag)
                }
                let len: UInt = try self.readLength()
                return try self.readBitString(count: PInt(len))
            }
        }

        /**
         Expects and reads an ASN.1 octet string, first the tag,
         then the length, then the contents.

         Use with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the octetstring is restored.

         - Returns: an octet string
         */
        public func expectOctetString() throws -> Data {
            return try self.withTransaction {
                let tag = try self.readTag()
                guard tag == TAG_OCTETSTRING else {
                    throw DecodingError.unexpected_tag(
                        expected: TAG_OCTETSTRING, actual: tag)
                }
                let len: UInt = try self.readLength()
                return try self.readOctets(count: len)
            }
        }

        /**
         Expects and reads an ASN.1 real, first the tag,
         then the length, then the contents.

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the real value is restored.

         - Returns: a floating-point value of type `R`
         */
        public func expectReal<R>() throws -> R where R: BinaryFloatingPoint {
            return try self.withTransaction {
                let tag = try self.readTag()
                guard tag == TAG_REAL else {
                    throw DecodingError.unexpected_tag(
                        expected: TAG_REAL, actual: tag)
                }
                let len: UInt = try self.readLength()
                return R(try self.readReal(count: PInt(len)))
            }
        }

        /**
         Expects and reads an ASN.1 enumerated, first the tag,
         then the length, then the contents.

         USE with ASN.1 EXPLICIT TAGS.

         In case of an exception, the read position before trying
         to read the enumeration value is restored.

         - Returns: an enum of type `R`
         */
        public func expectEnumerated<R>(default: R) throws -> R
        where
            R: RawRepresentable,
            R.RawValue: FixedWidthInteger & UnsignedInteger
        {
            return try self.withTransaction {
                let tag = try self.readTag()
                guard tag == TAG_ENUMERATED else {
                    throw DecodingError.unexpected_tag(
                        expected: TAG_ENUMERATED, actual: tag)
                }
                let len: UInt = try self.readLength()
                let rawValue: R.RawValue = try self.readUnsigned(count: len)
                return R(rawValue: rawValue) ?? `default`
            }
        }

    }  // end of DER.Decoder

}  // end of ASN.1DER
