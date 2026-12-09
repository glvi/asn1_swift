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

class Scanner {

    enum Token: Sendable {
        case endOfContent
        case null
        case boolean(Bool)
        case integer(VarInt)
    }

    enum ConsumeResult: Sendable {
        case more
        case fail(any Swift.Error)
        case token(Token)
    }

    enum State: Sendable {
        case pendingTagHead
        case pendingTagTail(Octet, Octets)
        case pendingLengthHead(Tag)
        case pendingLengthTail(Tag, Int, Octets)
        case pendingContent(Tag, UInt, Octets)
    }

    private var state: State = .pendingTagHead

    func consume(octet nextOctet: Octet) -> ConsumeResult {
        switch state {
        case .pendingTagHead:
            let headOfTagNumber = nextOctet & 0b0001_1111
            if headOfTagNumber < 0b0001_1111 {
                let cls = nextOctet.tagClass
                let pc  = nextOctet.tagKind
                let num = TagNumber.short(headOfTagNumber)
                let tag = Tag(cls: cls, pc: pc, number: num)
                state = .pendingLengthHead(tag)
            } else {
                state = .pendingTagTail(nextOctet, [])
            }
            return .more
        case .pendingTagTail(let head, let octets):
            if nextOctet.isMSBSet {
                state = .pendingTagTail(head, octets + [nextOctet])
            } else {
                let cls = head.tagClass
                let pc  = head.tagKind
                let num = TagNumber.long(octets + [nextOctet])
                let tag = Tag(cls: cls, pc: pc, number: num)
                state = .pendingLengthHead(tag)
            }
            return .more
        case .pendingLengthHead(let tag):
            switch nextOctet {
            case 0:
                state = .pendingTagHead
                return createToken(tag, [])
            case 1...0b0111_1111:
                state = .pendingContent(tag, UInt(nextOctet), [])
                return .more
            case 0b1000_0000:
                state = .pendingTagHead
                return createToken(tag, [])
            case 0b1111_1111:
                // in acc. with X.690 8.1.3.5 c)
                return .fail(DecodingError.length_value_illegal)
            default:
                let numLenOcts = nextOctet & 0b0111_1111
                state = .pendingLengthTail(tag, Int(numLenOcts), [])
                return .more
            }
        case .pendingLengthTail(let tag, let count, let octets):
            if 1 < count {
                state = .pendingLengthTail(tag, count - 1, octets + [nextOctet])
                return .more
            } else {
                do {
                    let count = try DefiniteLengthForm
                        .long(octets + [nextOctet])
                        .convert(to: UInt.self)
                    if count == 0 {
                        state = .pendingTagHead
                        return createToken(tag, [])
                    } else {
                        state = .pendingContent(tag, count, [])
                        return .more
                    }
                } catch {
                    return .fail(error)
                }
            }
        case .pendingContent(let tag, let count, let octets):
            if 1 < count {
                state = .pendingContent(tag, count - 1, octets + [nextOctet])
                return .more
            } else {
                state = .pendingTagHead
                return createToken(tag, octets + [nextOctet])
            }
        }
    }

    static func process(head: Octet, in state: State) -> (State, ConsumeResult) {
        switch head {
        case 0x00: break // Tag for END_OF_CONTENT
        case 0x01: break // Tag for BOOLEAN
        case 0x02: break // Tag for INTEGER
        case 0x03: break // Tag for BITSTRING (primitive)
        case 0x04: break // Tag for OCTETSTRING (primitive)
        case 0x05: break // Tag for NULL
        case 0x09: break // Tag for REAL
        case 0x0a: break // Tag for ENUMERATED
        case 0x23: break // Tag for BITSTRING (constructed)
        case 0x24: break // Tag for OCTETSTRING (constructed)
        default: break // Unhandled or unknown tag
        }
        return (state, .more)
    }

    func createToken(indefinite tag: Tag) -> ConsumeResult {
        .fail(ImplementationState.feature_not_implemented("indefinite token"))
    }

    func createToken(_ tag: Tag, _ octets: Octets) -> ConsumeResult {
        if tag.number == .END_OF_CONTENT {
            guard tag.isPrimitive else {
                return .fail(DecodingError.primitive_encoding_required)
            }
            guard octets.isEmpty else {
                return .fail(DecodingError.length_value_illegal)
            }
            return .token(.endOfContent)
        } else if tag.number == .UNIVERSAL_NULL {
            guard tag.isPrimitive else {
                return .fail(DecodingError.primitive_encoding_required)
            }
            guard octets.isEmpty else {
                return .fail(DecodingError.length_value_illegal)
            }
            return .token(.null)
        } else if tag.number == .UNIVERSAL_BOOLEAN {
            guard tag.isPrimitive else {
                return .fail(DecodingError.primitive_encoding_required)
            }
            guard octets.count == 1 else {
                return .fail(DecodingError.length_value_illegal)
            }
            return .token(.boolean(octets.first! != 0))
        } else if tag.number == .UNIVERSAL_INTEGER {
            guard tag.isPrimitive else {
                return .fail(DecodingError.primitive_encoding_required)
            }
            guard let head = octets.first else {
                return .fail(DecodingError.length_value_illegal)
            }
            let tail = octets.dropFirst()
            return .token(.integer(VarInt(head: head, tail: tail)))
        } else {
            return .fail(ImplementationState.feature_not_implemented("Unhandled tag \(tag)"))
        }
    }

}
