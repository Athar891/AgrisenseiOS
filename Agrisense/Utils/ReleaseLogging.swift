//
//  ReleaseLogging.swift
//  Agrisense
//
//  Created by Security Audit on 26/05/26.
//

import Foundation

#if !DEBUG
@inline(__always)
public func print(_ items: Any..., separator: String = " ", terminator: String = "\n") {
}

@inline(__always)
public func debugPrint(_ items: Any..., separator: String = " ", terminator: String = "\n") {
}
#endif
