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

/// ASN.1 conversion errors
public enum ConversionError: Swift.Error {
    /**
     Indicates that an ASN.1 length in indefinite form was
     tried to be converted to a numerical value
     */
    case indefinite_length
    /**
     Indicates that an ASN.1 integer is not representable in a
     given fixed-width integer.
     */
    case integer_out_of_bounds
    /**
     Indicates that an ASN.1 length is not representable in a
     given fixed-width unsigned integer.
     */
    case length_out_of_bounds
    /**
     Indicates that an ASN.1 tag number is not representable in a
     given fixed-width unsigned integer.
     */
    case tag_number_out_of_bounds
}

/// Errors that are raised when an operation would violate an
/// implementation constraint, or would exceed an implementation
/// limit.
public enum ImplementationConstraint: Swift.Error {
    /**
     Error raised during decoding of an ASN.1 REAL value;
     indicates that another representation for real numbers was
     used.
     */
    case iso_6093_nr3_required
    /**
     Error raised during decoding of a string value that was
     not encoded with UTF-8.
     */
    case utf8_required
}

/// Errors that are raised when an argument is found to be invalid
public enum InvalidArgument: Swift.Error {
    /**
     Error raised when a cursor is specified outside of the bounds of
     its byte buffer
     */
    case cursor_out_of_bounds
    /**
     Error raised when accessing a non-existent bit position
     */
    case bitstring_position_out_of_bounds
}

/// Errors that can occur during decoding of ASN.1 values from a
/// byte buffer
public enum DecodingError: Swift.Error {
    /**
     Error raised during decoding of an ASN.1 BOOLEAN under
     Distinguished Encoding Rules (DER).
     */
    case boolean_value_illegal(UInt8)
    /**
     Error raised during decoding of an ASN.1 value that is required to be constructed,
     but isn't.
     */
    case constructed_encoding_required
    /**
     Error raised during decoding of an ASN.1 LENGTH in
     definite long form.

     ASN.1 LENGTH in definite long form shall not use
     `0b11111111` for the initial octet as specified in
     X.690 8.1.3.5 c).
     */
    case length_value_illegal
    /**
     Error raised during decoding when reading information outside the context of a
     transaction.
     */
    case no_transaction
    /**
     Error raised during decoding of an ASN.1 value that is required to be primitive,
     but isn't.
     */
    case primitive_encoding_required
    /**
     Error raised during decoding of an ASN.1 REAL value from
     a textual representation;
     indicates that the string did not represent a real value.
     */
    case real_string_required
    /**
     Error raised during decoding when there is not enough
     data in the byte buffer to decode the entire expected
     information.
     */
    case unexpected_end_of_data
    /**
     Error raised during decoding from some lower level
     module.
     */
    case unexpected_error(Swift.Error)
    /**
     Error raised during decoding when encountering an unexpected
     tag.
     */
    case unexpected_tag(expected: Tag, actual: Tag)
    /**
     Error raised during decoding when encountering an unexpected
     tag class.
     */
    case unexpected_tag_class(expected: TagClass, actual: TagClass)
}

/**
 Errors that pertain to the implementation state of the library
 */
public enum ImplementationState: Swift.Error {
    /**
     Error raised when a feature is invoked that is not implemented
     */
    case feature_not_implemented(String)
}
