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
 read position within a byte buffer, and for retrieving octets,
 sequences of octets, and variable-length integers  from the byte buffer.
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
        if isTransactionAvailable {
            _savedCursors.removeLast()
        }
    }

    /**

     */
    public var isTransactionAvailable: Bool {
        !_savedCursors.isEmpty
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

     If the `count` is `0`, the function simply returns without touching the read position.

     - Parameter count: Number of octets to advance the current
       read position by; default: 1.
     */
    public func advance(
        by count: any UnsignedInteger = UInt(1)
    ) throws {
        guard 0 < count else { return }
        guard self.isTransactionAvailable else {
            throw DecodingError.no_transaction
        }
        _cursor = _data.index(
            _cursor,
            offsetBy: Int(count),
            limitedBy: _data.endIndex) ?? _data.endIndex
    }

    /**
     Returns the octet at the current read position.

     - Returns: an octet
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer has been exhausted
     */
    public func peekOctet() throws -> Octet {
        guard isDataAvailable else {
            throw DecodingError.unexpected_end_of_data
        }
        return _data[_cursor]
    }

    /**
     Returns the octet at the current read position, and advances the current read position
     by 1.

     - Returns: an unsigned 8-bit integer
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer has been exhausted
     */
    public func readOctet() throws -> UInt8 {
        let octet = try peekOctet()
        try advance()
        return octet
    }

    /**
     Returns an empty sequence of octets at the current read
     position.

     - Returns: an empty sequence of octets

     - Important: This is different from simply returning `Data()`. The return value
       represents a view into the decoder's byte buffer. And this view just happens to be
       empty.
     */
    public func emptyOctets() -> Data {
        return _data[_cursor..<_cursor]
    }

    /**
     Returns a sequence of a given number of octets from the
     current read position.

     When the count `n` is `0`, returns the empty sequence of octets at the current read
     position, and does not change the read position. Requesting to peek at `0` octets
     will never throw an exception.

     - Parameter n: Number of octets to read in total
     - Returns: a sequence of octets
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not contain enough octets
     */
    public func peekOctets(
        count n: any UnsignedInteger
    ) throws -> Data {
        guard 0 < n else { return self.emptyOctets() }
        guard
            let last = _data.index(
                _cursor,
                offsetBy: Int(n),
                limitedBy: _data.endIndex)
        else {
            throw DecodingError.unexpected_end_of_data
        }
        return self._data[_cursor..<last]
    }

    /**
     Returns a sequence of a given number of octets from the current
     read position, and if successful, advances the read position by
     the same number.

     When the count `n` is `0`, returns the empty sequence of octets at the current read
     position, and does not change the read position. Requesting to peek at `0` octets
     will not advance the read position, and never throw an exception.

     When the function throws an exception, the read position will remain unchanged.

     - Parameter n: Number of octets to read in total
     - Returns: a sequence of octets
     - Throws: ``ASN1/DecodingError/unexpected_end_of_data``
       when the byte buffer does not contain enough octets
     */
    public func readOctets(
        count n: any UnsignedInteger
    ) throws -> Data {
        let octets = try self.peekOctets(count: n)
        try self.advance(by: n)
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
     */
    public func readNonEmptyOctets(
        count n: PInt
    ) throws -> (UInt8, Data) {
        let octets = try readOctets(count: UInt(n)!)
        return (octets.first!, octets.dropFirst())
    }

    /**
     Returns the variable-length signed integer encoded in `count`
     octets with MSB first (big endian) at the current read
     position.

     - Parameter count: Number of octets that make up the integer
     */
    public func readVarInt(
        count: PInt
    ) throws -> VarInt {
        VarInt(pair: try self.readNonEmptyOctets(count: count))
    }

} // class DecoderBase
