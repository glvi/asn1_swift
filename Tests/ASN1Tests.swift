//
//  ASN1Tests.swift
//  UTISx
//
//  Created by Kai Lothar John on 19.11.26.
//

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

        @Test(.tags(.happyPath), arguments: 0...30)
        func shortTags(_ tagNumber: ASN1.Octet) throws {
            let bits876 = ASN1.Octet.random(in: 0...7)
            let octet = (bits876 << 5) | tagNumber
            let data = Data([octet])
            let decoder = ASN1.BER.Decoder(data: data)
            let tag = try decoder.readTag()
            #expect(decoder.cursor == data.endIndex)
            let TAG_CLASS_MASK: ASN1.Octet = 0b11000000
            if octet & TAG_CLASS_MASK == 0b00000000 { #expect(tag.cls == .UNIVERSAL) }
            if octet & TAG_CLASS_MASK == 0b01000000 { #expect(tag.cls == .APPLICATION) }
            if octet & TAG_CLASS_MASK == 0b10000000 { #expect(tag.cls == .CONTEXT_SPECIFIC) }
            if octet & TAG_CLASS_MASK == 0b11000000 { #expect(tag.cls == .PRIVATE) }
            let TAG_PC_MASK: ASN1.Octet = 0b00100000
            if octet & TAG_PC_MASK == 0b00000000 { #expect(tag.isPrimitive) }
            if octet & TAG_PC_MASK == 0b00100000 { #expect(tag.isConstructed) }
            #expect(try tag.number.to(ASN1.Octet.self) == tagNumber)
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
            let tag = try decoder.readTag()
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
            let len = try decoder.readLengthForm()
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
            let len = try decoder.readLengthForm()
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
            let len = try decoder.readLengthForm()
            #expect(decoder.cursor == data.endIndex)
            #expect(len == .definite(.long([d9, d8, d7, d6, d5, d4, d3, d2, d1, d0])))
        }

        @Test(.tags(.happyPath))
        func indefiniteForm() throws {
            let data = Data([0x80])
            let decoder = ASN1.BER.Decoder(data: data)
            let len = try decoder.readLengthForm()
            #expect(decoder.cursor == data.endIndex)
            #expect(len == .indefinite)
        }
    }

    @Suite("ASN.1 booleans")
    struct Booleans {

        @Test(.tags(.happyPath))
        func berBoolFalse() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = Data([0x01, 0x01, 0x00])
            let decoder = ASN1.BER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == false)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func derBoolFalse() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = Data([0x01, 0x01, 0x00])
            let decoder = ASN1.DER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == false)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func berBoolTrue() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = Data([0x01, 0x01, ASN1.Octet.random(in: 0x01...0xff)])
            let decoder = ASN1.BER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == true)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.happyPath))
        func derBoolTrue() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let encBool = Data([0x01, 0x01, 0xff])
            let decoder = ASN1.DER.Decoder(data: encBool + trailingData)
            let value = try decoder.expectBoolean()
            #expect(value == true)
            #expect(decoder.isDataAvailable)
            #expect(decoder.countRemaining == 3)
        }

        @Test(.tags(.errorCondition))
        func berDataEmpty() throws {
            let enc = Data()
            let decoder = ASN1.BER.Decoder(data: enc)
            let error = #expect(throws: ASN1.DecodingError.self) {
                try decoder.readTag()
            }
            let errorIsUnexpectedEndOfData = {
                if
                    let error,
                    case ASN1.DecodingError.unexpected_end_of_data = error
                {
                    true
                } else {
                    false
                }
            }
            #expect(errorIsUnexpectedEndOfData())
        }

        @Test(.tags(.errorCondition))
        func berWrongTag() throws {
            let encBool = Data([0x01, 0x01, 0x01]) // ASN.1 Bool true
            let decoder = ASN1.BER.Decoder(data: encBool)
            let error = #expect(throws: ASN1.DecodingError.self) {
                try decoder.expectInteger().convert(to: Int.self)
            }
            let errorIsUnexpectedTag = {
                if
                    let error,
                    case ASN1.DecodingError.unexpected_tag = error
                {
                    true
                } else {
                    false
                }
            }
            #expect(errorIsUnexpectedTag())
        }

        @Test(.tags(.errorCondition))
        func derBoolTrueFailure() throws {
            let trailingData = Data(repeating: 0xff, count: 3)
            let bTrue = ASN1.Octet.random(in: 0x01...0xfe)
            let encBool = Data([0x01, 0x01, bTrue])
            let decoder = ASN1.DER.Decoder(data: encBool + trailingData)
            let error = #expect(throws: ASN1.DecodingError.self) {
                try decoder.expectBoolean()
            }
            let errorIsBooleanValueIllegal = { () -> Bool in
                if
                    let error,
                    case ASN1.DecodingError.boolean_value_illegal = error
                {
                    true
                } else {
                    false
                }
            }
            #expect(errorIsBooleanValueIllegal())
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
