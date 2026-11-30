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
 Base class for ASN.1 decoders responsible for maintaining the current
 read position within a byte buffer, and for retrieving octets and
 sequences of octets from the byte buffer.
 */
public class DecoderBase {

    /**
     The byte buffer to decode from
     */
    private let _data: Data

    /**
     The current read position within its byte buffer `data`
     */
    private var _cursor: Data.Index

    /**
     Transactions store read position in this array to be able
     to roll back after encountering an error.
     */
    private var _savedCursors: [Data.Index] = []

    /**
     The current read position within the byte buffer
     */
    public var cursor: Data.Index { _cursor }

    /**
     Holds `true` as long as the byte buffer is not exhausted;
     holds `false` if it is.
     */
    public var isDataAvailable: Bool { _cursor < _data.endIndex }

    /**
     Number of octets remaining in the byte buffer.
     */
    public var countRemaining: UInt {
        UInt(_data.distance(from: _cursor, to: _data.endIndex))
    }

    /**
     Initialises the decoder with the specified byte buffer
     and the specified read position.

     The read position is clamped to the range of data
     indices.

     - Parameters:
       - data: a byte buffer in memory holding an encoded ASN.1 value
       - cursor: The read position in the byte buffer
     - Throws: ``ASN1/InvalidArgument/cursor_out_of_bounds`` when the
       cursor argument is out of bounds of the data argument.
     */
    public init(
        data: Data,
        cursor: Data.Index
    ) throws {
        guard data.indices.contains(cursor) else {
            throw InvalidArgument.cursor_out_of_bounds
        }
        self._data = data
        self._cursor = cursor
    }

    /**
     Initialises the decoder with the specified byte buffer, and the
     read position at the start of the byte buffer.

     - Parameter data: a byte buffer in memory holding an encoded ASN.1 value
     */
    public init(data: Data) {
        self._data = data
        self._cursor = data.startIndex
    }

    /**
     Begins a new transaction.

     Saves the current read position.
     */
    public func beginTransaction() {
        _savedCursors.append(_cursor)
    }

    /**
     Rolls back the current transaction.

     Restores the current read position.
     */
    public func rollbackTransaction() {
        if let _savedCursor = _savedCursors.last {
            _cursor = _savedCursor
            _savedCursors.removeLast()
        }
    }

    /**
     Commits to the current transaction.

     Drops the saved read position for the current transaction,
     making the current read position final.
     */
    public func commitTransaction() {
        if !_savedCursors.isEmpty {
            _savedCursors.removeLast()
        }
    }

    /**
     Executes a closure in a transaction bracket.

     Begins a new transaction and invokes the closure. If the
     closure throws, rolls back the transaction; otherwise,
     commits to the transaction, and returns the result of the
     closure.

     - Parameter closure: a closure
     - Returns: what the closure returns
     - Throws: what the closure throws
     */
    public func withTransaction<R>(
        _ closure: () throws -> R
    ) rethrows -> R {
        do {
            beginTransaction()
            let result = try closure()
            commitTransaction()
            return result
        } catch {
            rollbackTransaction()
            throw error
        }
    }

    /**
     Executes a closure in a transaction bracket.

     Begins a new transaction and invokes the closure. If the
     closure throws, rolls back the transaction; otherwise,
     commits to the transaction, and returns the result of the
     closure.

     Asynchronous variant of `withTransaction` for asynchronous
     closures.

     - Parameter closure: a closure
     - Returns: what the closure returns
     - Throws: what the closure throws
     */
    @available(macOS, introduced: 15.0)
    public func withTransaction<R>(
        _ closure: () async throws -> R
    ) async rethrows -> R {
        do {
            beginTransaction()
            let result = try await closure()
            commitTransaction()
            return result
        } catch {
            rollbackTransaction()
            throw error
        }
    }

    /**
     Advances the current read position.

     The new read position will be clamped to the available range,
     that is the current read position will never exceed the upper
     bound of the index range.

     - Parameter count: Number of octets to advance the current
       read position by; default: 1.
     */
    public func advance(
        by count: any UnsignedInteger = UInt(1)
    ) {
        _cursor = _data.index(
            _cursor,
            offsetBy: Int(count),
            limitedBy: _data.endIndex) ?? _data.endIndex
    }

    /**
     Returns the variable-length signed integer encoded in `count`
     octets with MSB first (big endian) at the current read
     position.

     - Parameter count: Number of octets that make up the integer
     */
    public func readVarInt(count: UInt) throws -> VarInt {
        guard 0 < count else {
            throw InvalidArgument.positive_count_required
        }
        return try self.withTransaction {
            try VarInt(
                head: self.readOctet(),
                tail: self.readOctets(count: count - 1))
        }
    }

    /**
     Returns the octet at the current read position.

     - Returns: an octet
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    public func peekOctet() throws -> Octet {
        guard isDataAvailable else {
            throw DecodingError.unexpected_end_of_data
        }
        return _data[_cursor]
    }

    /**
     Returns the unsigned 8-bit integer at the current read
     position, and advances the current read position by 1.

     - Returns: an unsigned 8-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    public func readOctet() throws -> UInt8 {
        let octet = try peekOctet()
        advance()
        return octet
    }

    /**
     Returns the signed 8-bit integer at the current read
     position.

     - Returns: a signed 8-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    @inlinable
    public func peekInt8() throws -> Int8 {
        Int8(bitPattern: try self.peekOctet())
    }

    /**
     Returns the signed 8-bit integer at the current read
     position, and advances the current read position by one 1.

     - Returns: an octet
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    @inlinable
    public func readInt8() throws -> Int8 {
        Int8(bitPattern: try self.readOctet())
    }

    /**
     Returns the unsigned 16-bit integer at the current read
     position.

     - Returns: an unsigned 16-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not hold at least two bytes
     */
    public func peekUInt16() throws -> UInt16 {
        guard 2 <= self.countRemaining else {
            throw DecodingError.unexpected_end_of_data
        }
        return self._data[self._cursor...].withUnsafeBytes { ptr in
            ptr.loadUnaligned(as: UInt16.self).bigEndian
        }
    }

    /**
     Returns the unsigned 16-bit integer at the current read position,
     and if successful, advances the current read position by 2.

     - Returns: an unsigned 16-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    public func readUInt16() throws -> UInt16 {
        let octet = try peekUInt16()
        advance(by: UInt(2))
        return octet
    }

    /**
     Returns the signed 16-bit integer at the current read
     position.

     - Returns: a signed 16-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not hold at least two bytes
     */
    public func peekInt16() throws -> Int16 {
        Int16(bitPattern: try self.peekUInt16())
    }

    /**
     Returns the signed 16-bit integer at the current read position,
     and if successful, advances the current read position by 2.

     - Returns: a signed 16-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    public func readInt16() throws -> Int16 {
        Int16(bitPattern: try self.readUInt16())
    }

    /**
     Returns the unsigned 32-bit integer at the current read
     position.

     - Returns: an unsigned 32-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not hold at least four bytes
     */
    public func peekUInt32() throws -> UInt32 {
        guard 4 <= self.countRemaining else {
            throw DecodingError.unexpected_end_of_data
        }
        return self._data[self._cursor...].withUnsafeBytes { ptr in
            ptr.loadUnaligned(as: UInt32.self).bigEndian
        }
    }

    /**
     Returns the unsigned 32-bit integer at the current read position,
     and if successful, advances the current read position by 4.

     - Returns: an unsigned 32-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    public func readUInt32() throws -> UInt32 {
        let octet = try peekUInt32()
        advance(by: UInt(4))
        return octet
    }

    /**
     Returns the signed 32-bit integer at the current read
     position.

     - Returns: a signed 32-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not hold at least four bytes
     */
    public func peekInt32() throws -> Int32 {
        Int32(bitPattern: try self.peekUInt32())
    }

    /**
     Returns the signed 32-bit integer at the current read position,
     and if successful, advances the current read position by 4.

     - Returns: a signed 32-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    public func readInt32() throws -> Int32 {
        Int32(bitPattern: try self.readUInt32())
    }

    /**
     Returns the unsigned 64-bit integer at the current read
     position.

     - Returns: an unsigned 64-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not hold at least eight bytes
     */
    public func peekUInt64() throws -> UInt64 {
        guard 8 <= self.countRemaining else {
            throw DecodingError.unexpected_end_of_data
        }
        return self._data[self._cursor...].withUnsafeBytes { ptr in
            ptr.loadUnaligned(as: UInt64.self).bigEndian
        }
    }

    /**
     Returns the unsigned 64-bit integer at the current read position,
     and if successful, advances the current read position by 8.

     - Returns: an unsigned 64-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    public func readUInt64() throws -> UInt64 {
        let octet = try peekUInt64()
        advance(by: UInt(8))
        return octet
    }

    /**
     Returns the signed 64-bit integer at the current read
     position.

     - Returns: a signed 64-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not hold at least eight bytes
     */
    public func peekInt64() throws -> Int64 {
        Int64(bitPattern: try self.peekUInt64())
    }

    /**
     Returns the signed 64-bit integer at the current read position,
     and if successful, advances the current read position by 8.

     - Returns: a signed 64-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    public func readInt64() throws -> Int64 {
        Int64(bitPattern: try self.readUInt64())
    }

    /**
     Returns the unsigned 128-bit integer at the current read
     position.

     - Returns: an unsigned 128-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not hold at least sixteen bytes
     */
    @available(macOS, introduced: 15.0)
    public func peekUInt128() throws -> UInt128 {
        guard 16 <= self.countRemaining else {
            throw DecodingError.unexpected_end_of_data
        }
        return self._data[self._cursor...].withUnsafeBytes { ptr in
            ptr.loadUnaligned(as: UInt128.self).bigEndian
        }
    }

    /**
     Returns the unsigned 128-bit integer at the current read
     position, and if successful, advances the current read position
     by 16.

     - Returns: an unsigned 128-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    @available(macOS, introduced: 15.0)
    public func readUInt128() throws -> UInt128 {
        let octet = try peekUInt128()
        advance(by: UInt(16))
        return octet
    }

    /**
     Returns the signed 128-bit integer at the current read
     position.

     - Returns: a signed 128-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not hold at least sixteen bytes
     */
    @available(macOS, introduced: 15.0)
    public func peekInt128() throws -> Int128 {
        Int128(bitPattern: try self.peekUInt128())
    }

    /**
     Returns the signed 128-bit integer at the current read position,
     and if successful, advances the current read position by 16.

     - Returns: a signed 128-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer is empty
     */
    @available(macOS, introduced: 15.0)
    public func readInt128() throws -> Int128 {
        Int128(bitPattern: try self.readUInt128())
    }

    /**
     Returns an empty sequence of octets at the current read
     position.

     - Returns: an empty sequence of octets
     */
    public func emptyOctets() -> Data {
        return _data[_cursor..<_cursor]
    }

    /**
     Returns a sequence of a given number of octets from the
     current read position.

     - Parameter n: Number of octets to read in total
     - Returns: a sequence of octets
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not contain enough octets
     */
    public func peekOctets(
        count n: any UnsignedInteger
    ) throws -> Data {
        guard 0 < n else { return self.emptyOctets() }
        guard let last = _data.index(_cursor, offsetBy: Int(n), limitedBy: _data.endIndex) else {
            throw DecodingError.unexpected_end_of_data
        }
        return self._data[_cursor..<last]
    }

    /**
     Returns a sequence of a given number of octets from the current
     read position, and if successful, advances the read position by
     the same number.

     - Parameter n: Number of octets to read in total
     - Returns: a sequence of octets
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not contain enough octets
     */
    public func readOctets(
        count n: any UnsignedInteger
    ) throws -> Data {
        let octets = try self.peekOctets(count: n)
        self.advance(by: n)
        return octets
    }

    /**
     Returns a sequence of a given, non-zero number of octets from
     the current read position, and advances the read position by
     the same number.

     - Parameter n: Number of octets to read in total
     - Returns: an octet, and a sequence of octets
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not contain enough octets
     - Throws: ``ASN1/InvalidArgument/positive_count_required``
       when the `count` argument is not positive
     */
    public func readNonEmptyOctets(
        count n: any UnsignedInteger
    ) throws -> (UInt8, Data) {
        guard 0 < n else {
            throw InvalidArgument.positive_count_required
        }
        return try self.withTransaction {
            return try (readOctet(), readOctets(count: UInt(n) - 1))
        }
    }

    /**
     Reads a sequence of `n` octets from the current read
     position, and converts it into a fixed-width unsigned
     integer of type `R`.

     - Parameter n: Number of bytes to read. Must not exceed the
       byte width of `R`.
     - Returns: an unsigned integer of type `R`
     - Throws: ``ASN1/ConversionError/integer_out_of_bounds``
       if `n` exceeds the number of bytes in `R`.
     */
    public func readUnsigned<R, T>(
        count n: T
    ) throws -> R
    where
        R: FixedWidthInteger & UnsignedInteger,
        T: UnsignedInteger, T.Stride: SignedInteger
    {
        guard 8 * n <= R.bitWidth else {
            throw ConversionError.integer_out_of_bounds
        }
        return try self.withTransaction {
            var result = R.zero
            for _ in 1...n {
                result <<= 8
                result |= R(try self.readOctet())
            }
            return result
        }
    }

}
