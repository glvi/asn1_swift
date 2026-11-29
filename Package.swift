// swift-tools-version: 6.3
// vi:ai:et:sw=4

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

import PackageDescription

let package = Package(
    name: "asn1",
    products: [
        .library(name: "ASN1", targets: ["ASN1"])
    ],
    targets: [
        .target(name: "ASN1"),
        .testTarget(
            name: "ASN1Tests",
            dependencies: [.target(name: "ASN1")]),
    ],
)
