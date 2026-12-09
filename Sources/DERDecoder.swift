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
            try self.withTransaction {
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
                return switch val {
                case 0b00000000: false
                case 0b11111111: true
                default: throw DecodingError
                        .boolean_value_illegal(val)
                }
            }
        }

    }  // end of DER.Decoder

}  // end of ASN.1DER
