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

import Testing
import Foundation
@testable import ASN1

extension Testing.Tag {

    /**
     Marks tests that verify the correct handling of error conditions
     */
    @Tag static var errorCondition: Self

    /**
     Marks tests that verify regular behaviour
     */
    @Tag static var happyPath: Self

} // end of Tag (from module: Testing)



@Suite("ASN.1")
struct ASN1Tests {

    @Suite("ASN.1 tags")
    struct Tags {

        @Test(.tags(.happyPath), arguments: 0...7)
        func shortTags(_ bits876: ASN1.Octet) throws {
            let num = ASN1.Octet.random(in: 0...31)
            let octet = (bits876 << 5) | num
            let data = Data([octet])
            let decoder = ASN1.BER.Decoder(data: data)
            let tag = try decoder.withTransaction {
                try decoder.readTag()
            }
            #expect(decoder.cursor == data.endIndex)
            let TAG_CLASS_MASK: ASN1.Octet = 0b11000000
            if octet & TAG_CLASS_MASK == 0b00000000 { #expect(tag.cls == .UNIVERSAL) }
            if octet & TAG_CLASS_MASK == 0b01000000 { #expect(tag.cls == .APPLICATION) }
            if octet & TAG_CLASS_MASK == 0b10000000 { #expect(tag.cls == .CONTEXT_SPECIFIC) }
            if octet & TAG_CLASS_MASK == 0b11000000 { #expect(tag.cls == .PRIVATE) }
            let TAG_PC_MASK: ASN1.Octet = 0b00100000
            if octet & TAG_PC_MASK == 0b00000000 { #expect(tag.isPrimitive) }
            if octet & TAG_PC_MASK == 0b00100000 { #expect(tag.isConstructed) }
            #expect(try tag.number.to(ASN1.Octet.self) == num)
        }

        @Test(.tags(.happyPath), arguments: 0...7)
        func longTags(_ bits876: ASN1.Octet) throws {
            let d2 = ASN1.Octet.random(in: 0...0x7F)
            let d1 = ASN1.Octet.random(in: 0...0x7F)
            let d0 = ASN1.Octet.random(in: 0...0x7F)
            let num: UInt32 = (UInt32(d2) << 14) | (UInt32(d1) << 7) | (UInt32(d0) << 0)
            let octet = (bits876 << 5) | 31
            let data = Data([octet, 0x80|d2, 0x80|d1, d0])
            let decoder = ASN1.BER.Decoder(data: data)
            let tag = try decoder.withTransaction {
                try decoder.readTag()
            }
            #expect(decoder.cursor == data.endIndex)
            let TAG_CLASS_MASK: ASN1.Octet = 0b11000000
            if octet & TAG_CLASS_MASK == 0b00000000 { #expect(tag.cls == .UNIVERSAL) }
            if octet & TAG_CLASS_MASK == 0b01000000 { #expect(tag.cls == .APPLICATION) }
            if octet & TAG_CLASS_MASK == 0b10000000 { #expect(tag.cls == .CONTEXT_SPECIFIC) }
            if octet & TAG_CLASS_MASK == 0b11000000 { #expect(tag.cls == .PRIVATE) }
            let TAG_PC_MASK: ASN1.Octet = 0b00100000
            if octet & TAG_PC_MASK == 0b00000000 { #expect(tag.isPrimitive) }
            if octet & TAG_PC_MASK == 0b00100000 { #expect(tag.isConstructed) }
            #expect(try tag.number.to(UInt32.self) == num)
        }
    }

    @Suite("ASN.1 lengths")
    struct Lengths {

        @Test(.tags(.happyPath), arguments: 0...127)
        func definiteFormShort(_ num: ASN1.Octet) throws {
            let data = Data([num])
            let decoder = ASN1.BER.Decoder(data: data)
            let len = try decoder.withTransaction {
                try decoder.readLengthForm()
            }
            #expect(decoder.cursor == data.endIndex)
            #expect(len == .definite(.short(num)))
        }

        @Test(.tags(.happyPath))
        func definiteFormLong() throws {
            let d2 = ASN1.Octet.random(in: 0...0x7F)
            let d1 = ASN1.Octet.random(in: 0...0x7F)
            let d0 = ASN1.Octet.random(in: 0...0x7F)
            let data = Data([0x83, d2, d1, d0])
            let decoder = ASN1.BER.Decoder(data: data)
            let len = try decoder.withTransaction {
                try decoder.readLengthForm()
            }
            #expect(decoder.cursor == data.endIndex)
            #expect(len == .definite(.long([d2,d1,d0])))
        }

        @Test(.tags(.happyPath))
        func definiteFormVeryLong() throws {
            let d9 = ASN1.Octet.random(in: 0...0x7F)
            let d8 = ASN1.Octet.random(in: 0...0x7F)
            let d7 = ASN1.Octet.random(in: 0...0x7F)
            let d6 = ASN1.Octet.random(in: 0...0x7F)
            let d5 = ASN1.Octet.random(in: 0...0x7F)
            let d4 = ASN1.Octet.random(in: 0...0x7F)
            let d3 = ASN1.Octet.random(in: 0...0x7F)
            let d2 = ASN1.Octet.random(in: 0...0x7F)
            let d1 = ASN1.Octet.random(in: 0...0x7F)
            let d0 = ASN1.Octet.random(in: 0...0x7F)
            let data = Data([0x8A, d9, d8, d7, d6, d5, d4, d3, d2, d1, d0])
            let decoder = ASN1.BER.Decoder(data: data)
            let len = try decoder.withTransaction {
                try decoder.readLengthForm()
            }
            #expect(decoder.cursor == data.endIndex)
            #expect(len == .definite(.long([d9, d8, d7, d6, d5, d4, d3, d2, d1, d0])))
        }

        @Test(.tags(.happyPath))
        func indefiniteForm() throws {
            let data = Data([0x80])
            let decoder = ASN1.BER.Decoder(data: data)
            let len = try decoder.withTransaction {
                try decoder.readLengthForm()
            }
            #expect(decoder.cursor == data.endIndex)
            #expect(len == .indefinite)
        }
    }

    static let ENC_BOOL_SHORT_FALSE = Data([0x01, 0x01, 0x00])
    static let ENC_BOOL_LONG_FALSE = Data([0x01, 0x81, 0x01, 0x00])
    static let ENC_BOOL_SHORT = { @Sendable (content:Octet) in Data([0x01, 0x01, content]) }
    static let ENC_BOOL_LONG = { @Sendable (content:Octet) in Data([0x01, 0x81, 0x01, content]) }
    static let ENC_BOOL_SHORT_TRUE_DER = ENC_BOOL_SHORT(0xff)
    static let ENC_NULL_SHORT = Data([0x05, 0x00])
    static let ENC_NULL_LONG  = Data([0x05, 0x81, 0x00])

    @Suite("ASN.1 general decoding behaviour")
    struct General {

        @Test(.tags(.errorCondition))
        func unexpectedEndOfData() throws {
            let enc = Data()
            let decoder = ASN1.BER.Decoder(data: enc)
            let error = try #require(throws: ASN1.DecodingError.self) {
                try decoder.withTransaction {
                    try decoder.readTag()
                }
            }
            if case .unexpected_end_of_data = error {} else {
                let exp = ASN1.DecodingError.unexpected_end_of_data
                Issue.record(
                    "Expected \(exp); found \(error)",
                    severity: .error)
            }
        }
    }

    @Suite("ASN.1 null values")
    struct Nulls {

        @Test(.tags(.happyPath))
        func berNullShort() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encNull = ENC_NULL_SHORT
            let decoder = ASN1.BER.Decoder(data: encNull + trailingData)
            try decoder.expectNull()
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func berNullLong() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encNull = ENC_NULL_LONG
            let decoder = ASN1.BER.Decoder(data: encNull + trailingData)
            try decoder.expectNull()
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.errorCondition))
        func berNullIndef() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encNull = Data([0x05, 0x80])
            let decoder = ASN1.BER.Decoder(data: encNull + trailingData)
            #expect(throws: ConversionError.self) {
                try decoder.expectNull()
            }
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 5)
        }

        @Test(.tags(.errorCondition))
        func berNotANull() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encNull = ENC_BOOL_LONG_FALSE
            let decoder = ASN1.BER.Decoder(data: encNull + trailingData)
            #expect(throws: DecodingError.self) {
                try decoder.expectNull()
            }
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 7)
        }

    }

    @Suite("ASN.1 booleans")
    struct Booleans {

        @Test(.tags(.happyPath))
        func berBoolShortFalse() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = ENC_BOOL_SHORT_FALSE
            let decoder = ASN1.BER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == false)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func berBoolLongFalse() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = ENC_BOOL_LONG_FALSE
            let decoder = ASN1.BER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == false)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func derBoolShortFalse() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = ENC_BOOL_SHORT_FALSE
            let decoder = ASN1.DER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == false)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func derBoolLongFalse() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = ENC_BOOL_LONG_FALSE
            let decoder = ASN1.DER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == false)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func berBoolShortTrue() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let bTruth = Octet.random(in: 0x01...0xff)
            let encBool = ENC_BOOL_SHORT(bTruth)
            let decoder = ASN1.BER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == true)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func berBoolLongTrue() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let bTruth = Octet.random(in: 0x01...0xff)
            let encBool = ENC_BOOL_LONG(bTruth)
            let decoder = ASN1.BER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == true)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func derBoolTrue() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = ENC_BOOL_SHORT_TRUE_DER
            let decoder = ASN1.DER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == true)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.errorCondition))
        func berNotABool() throws {
            let encBool = ENC_NULL_SHORT
            let decoder = ASN1.BER.Decoder(data: encBool)
            let error = try #require(throws: ASN1.DecodingError.self) {
                try decoder.expectInteger().convert(to: Int.self)
            }
            if case .unexpected_tag(expected: _, actual: _) = error {} else {
                Issue.record(
                    "Expected .unexpected_tag; found \(error)",
                    severity: .error)
            }
        }

        @Test(.tags(.errorCondition))
        func derNotLegalTrue() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let bTrue = ASN1.Octet.random(in: 0x01...0xfe)
            let encBool = Data([0x01, 0x01, bTrue])
            let decoder = ASN1.DER.Decoder(data: encBool + trailingData)
            let error = try #require(throws: ASN1.DecodingError.self) {
                try decoder.expectBoolean()
            }
            if case .boolean_value_illegal(_) = error {} else {
                Issue.record(
                    "Expected .boolean_value_illegal; found \(error)",
                    severity: .error)
            }
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 6)
        }

    }

    @Suite("ASN.1 integers")
    struct Integers {

        @Test(.tags(.happyPath), arguments: (-128)...127)
        func berInt8(_ value: Int8) throws {
            let trailing = Data(repeating: 0xff, count: 3)
            let encInt = Data([0x02, 0x01, ASN1.Octet(bitPattern: value)])
            let decoder = ASN1.BER.Decoder(data: encInt + trailing)
            let n = try decoder.expectInteger().convert(to: Int8.self)
            #expect(n == value)
        }

        @Test(.tags(.happyPath),
              arguments: Array(capacity: 16, initializingWith: { span in
            for _ in 1...16 {
                span.append(Int16.random(in: Int16.min...Int16.max))
            }
        }))
        func berInt16(_ expected: Int16) throws {
            let trailing = Data(repeating: 0xff, count: 3)
            let uval = UInt16(bitPattern: expected)
            let b1 = ASN1.Octet(truncatingIfNeeded: uval >> 8)
            let b0 = ASN1.Octet(truncatingIfNeeded: uval >> 0)
            let enc = Data([0x02, 0x02, b1, b0]) + trailing
            let decoder = ASN1.BER.Decoder(data: enc)
            let actual = try decoder.expectInteger().convert(to: Int16.self)
            #expect(actual == expected)
        }

        @Test(.tags(.happyPath))
        func berInt32() throws {
            let trailing = Data(repeating: 0xff, count: 3)
            let val = Int32.random(in: Int32.min...Int32.max)
            let uval = UInt32(bitPattern: val)
            let b3 = ASN1.Octet(truncatingIfNeeded: uval >> 24)
            let b2 = ASN1.Octet(truncatingIfNeeded: uval >> 16)
            let b1 = ASN1.Octet(truncatingIfNeeded: uval >>  8)
            let b0 = ASN1.Octet(truncatingIfNeeded: uval >>  0)
            let enc = Data([0x02, 0x04, b3, b2, b1, b0]) + trailing
            let decoder = ASN1.BER.Decoder(data: enc)
            let n = Int32(try decoder.expectInteger())
            #expect(n == val)
        }

        @Test(.tags(.happyPath))
        func berInt64() throws {
            let trailing = Data(repeating: 0xff, count: 3)
            let val = Int64.random(in: Int64.min...Int64.max)
            let uval = UInt64(bitPattern: val)
            let b7 = ASN1.Octet(truncatingIfNeeded: uval >> 56)
            let b6 = ASN1.Octet(truncatingIfNeeded: uval >> 48)
            let b5 = ASN1.Octet(truncatingIfNeeded: uval >> 40)
            let b4 = ASN1.Octet(truncatingIfNeeded: uval >> 32)
            let b3 = ASN1.Octet(truncatingIfNeeded: uval >> 24)
            let b2 = ASN1.Octet(truncatingIfNeeded: uval >> 16)
            let b1 = ASN1.Octet(truncatingIfNeeded: uval >>  8)
            let b0 = ASN1.Octet(truncatingIfNeeded: uval >>  0)
            let enc = Data([0x02, 0x08, b7, b6, b5, b4, b3, b2, b1, b0]) + trailing
            let decoder = ASN1.BER.Decoder(data: enc)
            let n = try decoder.expectInteger().convert(to: Int64.self)
            #expect(n == val)
        }

        @Test(.tags(.happyPath))
        @available(macOS, introduced: 15.0)
        func berInt128() throws {
            let trailing = Data(repeating: 0xff, count: 3)
            let val = Int128.random(in: Int128.min...Int128.max)
            let uval = UInt128(bitPattern: val)
            let bf = ASN1.Octet(truncatingIfNeeded: uval >> 120)
            let be = ASN1.Octet(truncatingIfNeeded: uval >> 112)
            let bd = ASN1.Octet(truncatingIfNeeded: uval >> 104)
            let bc = ASN1.Octet(truncatingIfNeeded: uval >>  96)
            let bb = ASN1.Octet(truncatingIfNeeded: uval >>  88)
            let ba = ASN1.Octet(truncatingIfNeeded: uval >>  80)
            let b9 = ASN1.Octet(truncatingIfNeeded: uval >>  72)
            let b8 = ASN1.Octet(truncatingIfNeeded: uval >>  64)
            let b7 = ASN1.Octet(truncatingIfNeeded: uval >>  56)
            let b6 = ASN1.Octet(truncatingIfNeeded: uval >>  48)
            let b5 = ASN1.Octet(truncatingIfNeeded: uval >>  40)
            let b4 = ASN1.Octet(truncatingIfNeeded: uval >>  32)
            let b3 = ASN1.Octet(truncatingIfNeeded: uval >>  24)
            let b2 = ASN1.Octet(truncatingIfNeeded: uval >>  16)
            let b1 = ASN1.Octet(truncatingIfNeeded: uval >>   8)
            let b0 = ASN1.Octet(truncatingIfNeeded: uval >>   0)
            let enc = Data([
                0x02, 0x10,
                bf, be, bd, bc, bb, ba, b9, b8,
                b7, b6, b5, b4, b3, b2, b1, b0,
            ]) + trailing
            let decoder = ASN1.BER.Decoder(data: enc)
            let n = try decoder.expectInteger().convert(to: Int128.self)
            #expect(n == val)
        }

        @Test(.tags(.happyPath))
        func berVarIntFromIntegerLiteral() throws {
            let varInt0: ASN1.VarInt = 0
            #expect(varInt0.head == 0x00)
            #expect(varInt0.tail.isEmpty)
            let varIntp1: ASN1.VarInt = 1
            #expect(varIntp1.head == 0x01)
            #expect(varIntp1.tail.isEmpty)
            let varIntn1: ASN1.VarInt = -1
            #expect(varIntn1.head == 0xff)
            #expect(varIntn1.tail.isEmpty)
            let varIntp2: ASN1.VarInt = 128
            #expect(varIntp2.head == 0x00)
            #expect(varIntp2.tail == [0x80])
            let varIntn2: ASN1.VarInt = -129
            #expect(varIntn2.head == 0xff)
            #expect(varIntn2.tail == [0x7f])
            let varIntn64 = ASN1.VarInt(Int64.min)
            #expect(varIntn64.head == 0x80)
            #expect(varIntn64.tail == [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00])
            let varIntp64 = ASN1.VarInt(Int64.max)
            #expect(varIntp64.head == 0x7f)
            #expect(varIntp64.tail == [0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff])
            let varIntp72 = ASN1.VarInt(UInt64.max)
            #expect(varIntp72.head == 0x00)
            #expect(varIntp72.tail == [0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff])
        }

        @Test(.tags(.happyPath))
        func berUInt8() throws {
            let lb = UInt8(bitPattern: Int8.max) + 1
            let ub = UInt8.max
            let expected = UInt8.random(in: lb...ub)
            let enc = Data([0x02, 0x02, 0x00, expected, 0xff, 0xff, 0xff])
            let decoder = ASN1.BER.Decoder(data: enc)
            let varint = try decoder.expectInteger()
            let i16 = try varint.convert(to: Int16.self)
            let actual = UInt8(i16)
            #expect(actual == expected)
        }

        @Test(.tags(.happyPath))
        func initInt8FromVarInt() throws {
            #expect(   0 == Int8(ASN1.VarInt(head: 0x00)))
            #expect( 127 == Int8(ASN1.VarInt(head: 0x7f)))
            #expect(-128 == Int8(ASN1.VarInt(head: 0x80)))
            #expect(  -1 == Int8(ASN1.VarInt(head: 0xff)))
            #expect( nil == Int8(ASN1.VarInt(head: 0x01, tail: [0x00])))
        }

        @Test(.tags(.happyPath))
        func initInt16FromVarInt() throws {
            #expect(     0 == Int16(ASN1.VarInt(head: 0x00)))
            #expect(   127 == Int16(ASN1.VarInt(head: 0x7f)))
            #expect(  -128 == Int16(ASN1.VarInt(head: 0x80)))
            #expect(    -1 == Int16(ASN1.VarInt(head: 0xff)))
            #expect(   256 == Int16(ASN1.VarInt(head: 0x01, tail: [0x00])))
            #expect( 32767 == Int16(ASN1.VarInt(head: 0x7f, tail: [0xff])))
            #expect(-32768 == Int16(ASN1.VarInt(head: 0x80, tail: [0x00])))
            #expect(    -1 == Int16(ASN1.VarInt(head: 0xff, tail: [0xff])))
            #expect(   nil == Int16(ASN1.VarInt(head: 0x01, tail: [0x00, 0x00])))
        }

        @Test(.tags(.happyPath))
        func initUInt8FromVarInt() throws {
            #expect(  0 == UInt8(ASN1.VarInt(head: 0x00)))
            #expect(127 == UInt8(ASN1.VarInt(head: 0x7f)))
            #expect(nil == UInt8(ASN1.VarInt(head: 0x80)))
            #expect(128 == UInt8(ASN1.VarInt(head: 0x00, tail: [0x80])))
            #expect(255 == UInt8(ASN1.VarInt(head: 0x00, tail: [0xff])))
            #expect(nil == UInt8(ASN1.VarInt(head: 0x01, tail: [0x00])))
        }

        @Test(.tags(.happyPath))
        func initUInt16FromVarInt() throws {
            #expect(    0 == UInt16(ASN1.VarInt(head: 0x00)))
            #expect(  127 == UInt16(ASN1.VarInt(head: 0x7f)))
            #expect(  nil == UInt16(ASN1.VarInt(head: 0x80)))
            #expect(  128 == UInt16(ASN1.VarInt(head: 0x00, tail: [0x80])))
            #expect(  255 == UInt16(ASN1.VarInt(head: 0x00, tail: [0xff])))
            #expect(  256 == UInt16(ASN1.VarInt(head: 0x01, tail: [0x00])))
            #expect(32767 == UInt16(ASN1.VarInt(head: 0x7f, tail: [0xff])))
            #expect(  nil == UInt16(ASN1.VarInt(head: 0x80, tail: [0x00])))
            #expect(32768 == UInt16(ASN1.VarInt(head: 0x00, tail: [0x80, 0x00])))
            #expect(65535 == UInt16(ASN1.VarInt(head: 0x00, tail: [0xff, 0xff])))
            #expect(  nil == UInt16(ASN1.VarInt(head: 0x01, tail: [0x00, 0x00])))
        }

        @Test(.tags(.happyPath))
        func initUInt32FromVarInt() throws {
            #expect(         0 == UInt32(ASN1.VarInt(head: 0x00)))
            #expect(       127 == UInt32(ASN1.VarInt(head: 0x7f)))
            #expect(       nil == UInt32(ASN1.VarInt(head: 0x80)))
            #expect(       128 == UInt32(ASN1.VarInt(head: 0x00, tail: [0x80])))
            #expect(       255 == UInt32(ASN1.VarInt(head: 0x00, tail: [0xff])))
            #expect(       256 == UInt32(ASN1.VarInt(head: 0x01, tail: [0x00])))
            #expect(     32767 == UInt32(ASN1.VarInt(head: 0x7f, tail: [0xff])))
            #expect(       nil == UInt32(ASN1.VarInt(head: 0x80, tail: [0x00])))
            #expect(     32768 == UInt32(ASN1.VarInt(head: 0x00, tail: [0x80, 0x00])))
            #expect(     65535 == UInt32(ASN1.VarInt(head: 0x00, tail: [0xff, 0xff])))
            #expect(     65536 == UInt32(ASN1.VarInt(head: 0x01, tail: [0x00, 0x00])))
            #expect(   8388607 == UInt32(ASN1.VarInt(head: 0x7f, tail: [0xff, 0xff])))
            #expect(       nil == UInt32(ASN1.VarInt(head: 0x80, tail: [0x00, 0x00])))
            #expect(   8388608 == UInt32(ASN1.VarInt(head: 0x00, tail: [0x80, 0x00, 0x00])))
            #expect(2147483647 == UInt32(ASN1.VarInt(head: 0x7f, tail: [0xff, 0xff, 0xff])))
            #expect(       nil == UInt32(ASN1.VarInt(head: 0x80, tail: [0x00, 0x00, 0x00])))
            #expect(2147483648 == UInt32(ASN1.VarInt(head: 0x00, tail: [0x80, 0x00, 0x00, 0x00])))
            #expect(4294967295 == UInt32(ASN1.VarInt(head: 0x00, tail: [0xff, 0xff, 0xff, 0xff])))
            #expect(       nil == UInt32(ASN1.VarInt(head: 0x01, tail: [0x00, 0x00, 0x00, 0x00])))
        }
    }

}
