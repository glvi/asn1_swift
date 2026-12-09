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

@Suite("Octet manipulations")
struct OctetTests {

    @Test(.tags(.happyPath))
    func initIs0() throws {
        #expect(Octet() == 0)
    }

    @Test(.tags(.happyPath))
    func set0() throws {
        var octet = Octet(0b00000000)
        let position = BitPosition.zeroBased(0)
        octet.setBit(at: position)
        #expect(octet == 0b00000001)
    }

    @Test(.tags(.happyPath))
    func set1() throws {
        var octet = Octet(0b00000000)
        let position = BitPosition.zeroBased(1)
        octet.setBit(at: position)
        #expect(octet == 0b00000010)
    }

    @Test(.tags(.happyPath))
    func set2() throws {
        var octet = Octet(0b00000000)
        let position = BitPosition.zeroBased(2)
        octet.setBit(at: position)
        #expect(octet == 0b00000100)
    }

    @Test(.tags(.happyPath))
    func set3() throws {
        var octet = Octet(0b00000000)
        let position = BitPosition.zeroBased(3)
        octet.setBit(at: position)
        #expect(octet == 0b00001000)
    }

    @Test(.tags(.happyPath))
    func set4() throws {
        var octet = Octet(0b00000000)
        let position = BitPosition.zeroBased(4)
        octet.setBit(at: position)
        #expect(octet == 0b00010000)
    }

    @Test(.tags(.happyPath))
    func set5() throws {
        var octet = Octet(0b00000000)
        let position = BitPosition.zeroBased(5)
        octet.setBit(at: position)
        #expect(octet == 0b00100000)
    }

    @Test(.tags(.happyPath))
    func set6() throws {
        var octet = Octet(0b00000000)
        let position = BitPosition.zeroBased(6)
        octet.setBit(at: position)
        #expect(octet == 0b01000000)
    }

    @Test(.tags(.happyPath))
    func set7() throws {
        var octet = Octet(0b00000000)
        let position = BitPosition.zeroBased(7)
        octet.setBit(at: position)
        #expect(octet == 0b10000000)
    }

    @Test(.tags(.happyPath))
    func clear0() throws {
        var octet = Octet(0b11111111)
        let position = BitPosition.zeroBased(0)
        octet.clearBit(at: position)
        #expect(octet == 0b11111110)
    }

    @Test(.tags(.happyPath))
    func clear1() throws {
        var octet = Octet(0b11111111)
        let position = BitPosition.zeroBased(1)
        octet.clearBit(at: position)
        #expect(octet == 0b11111101)
    }

    @Test(.tags(.happyPath))
    func clear2() throws {
        var octet = Octet(0b11111111)
        let position = BitPosition.zeroBased(2)
        octet.clearBit(at: position)
        #expect(octet == 0b11111011)
    }

    @Test(.tags(.happyPath))
    func clear3() throws {
        var octet = Octet(0b11111111)
        let position = BitPosition.zeroBased(3)
        octet.clearBit(at: position)
        #expect(octet == 0b11110111)
    }

    @Test(.tags(.happyPath))
    func clear4() throws {
        var octet = Octet(0b11111111)
        let position = BitPosition.zeroBased(4)
        octet.clearBit(at: position)
        #expect(octet == 0b11101111)
    }

    @Test(.tags(.happyPath))
    func clear5() throws {
        var octet = Octet(0b11111111)
        let position = BitPosition.zeroBased(5)
        octet.clearBit(at: position)
        #expect(octet == 0b11011111)
    }

    @Test(.tags(.happyPath))
    func clear6() throws {
        var octet = Octet(0b11111111)
        let position = BitPosition.zeroBased(6)
        octet.clearBit(at: position)
        #expect(octet == 0b10111111)
    }

    @Test(.tags(.happyPath))
    func clear7() throws {
        var octet = Octet(0b11111111)
        let position = BitPosition.zeroBased(7)
        octet.clearBit(at: position)
        #expect(octet == 0b01111111)
    }

    @Test(.tags(.happyPath), arguments: 0...7)
    func setTestClearTest(_ bitIndex: Int) throws {
        var octet = Octet()
        let position = BitPosition.zeroBased(bitIndex)
        octet.setBit(at: position)
        #expect(octet.isBitSet(at: position))
        octet.clearBit(at: position)
        #expect(!octet.isBitSet(at: position))
    }
}

@Suite("ASN.1 bitstring")
struct BitStringTests {

    @Suite("Empty bitstring")
    struct EmptyBitString {

        @Test(.tags(.happyPath))
        func countIsZero() throws {
            let bitstr = BitString()
            #expect(bitstr.count == 0)
        }

        @Test(.tags(.errorCondition), arguments: 0...7)
        func accessFails(_ bitIndex: Int) throws {
            let bitstr = BitString()
            let error = try #require(throws: InvalidArgument.self) {
                try bitstr.isBitSet(at: .zeroBased(bitIndex))
            }
            if case .bitstring_position_out_of_bounds = error {} else {
                Issue.record(
                    "Expected .bitstring_position_out_of_bounds; found \(error)",
                    severity: .error)
            }
        }
    }

    @Suite("Singleton bitstring")
    struct SingletonBitString {

        @Test(.tags(.happyPath))
        func singleBit() throws {
            let bitstr = BitString(count: 1)
            #expect(bitstr.count == 1)
            #expect(try bitstr.isBitSet(at: .zeroBased(0)) == false)
        }

        @Test(.tags(.errorCondition), arguments: 1...7)
        func singleBitError(_ bitIndex: Int) throws {
            let bitstr = BitString(count: 1)
            let error = try #require(throws: InvalidArgument.self) {
                try bitstr.isBitSet(at: .zeroBased(bitIndex))
            }
            if case .bitstring_position_out_of_bounds = error {} else {
                Issue.record(
                    "Expected .bitstring_position_out_of_bounds; found \(error)",
                    severity: .error)
            }
        }

    }


    @Suite("Non-trivial bitstring")
    struct NonTrivialBitString {

        @Test(.tags(.happyPath), arguments: 0...8)
        func setTestClearTest(_ bitIndex: Int) throws {
            var bitstr = BitString(count: 9)
            #expect(bitstr.count == 9)
            let position = BitPosition.zeroBased(bitIndex)
            #expect(try !bitstr.isBitSet(at: position))
            try bitstr.setBit(at: position)
            #expect(try bitstr.isBitSet(at: position))
            try bitstr.clearBit(at: position)
            #expect(try !bitstr.isBitSet(at: position))
        }

        @Test(.tags(.errorCondition), arguments: 9...17)
        func setTestClearTest2(_ bitIndex: Int) throws {
            var bitstr = BitString(count: 9)
            #expect(bitstr.count == 9)
            let position = BitPosition.zeroBased(bitIndex)
            let error = try #require(throws: InvalidArgument.self) {
                _ = try bitstr.isBitSet(at: position)
                try bitstr.setBit(at: position)
                try bitstr.clearBit(at: position)
            }
            if case .bitstring_position_out_of_bounds = error {} else {
                Issue.record(
                "Expected .bitstring_position_out_of_bounds; found \(error)",
                severity: .error)
            }
        }

        @Test(.tags(.happyPath))
        func setTestClearTest() throws {
            let bitstr = BitString(count: 97)
            #expect(bitstr.count == 97)
            #expect(bitstr.unused == 7)
            #expect(bitstr.octets.count == 13)
        }

    }
}
