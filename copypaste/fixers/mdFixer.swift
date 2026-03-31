//
//  Untitled.swift
//  copypaste
//
//  Created by Galen Lee on 28/03/2026.
//

import Foundation
func fixMd(_ md: String) -> String {
    let lines = md.components(separatedBy: .newlines)
    var fixedLines: [String] = []
    for line in lines {
        var fixedLine = line
        if !line.hasPrefix("|") { fixedLine = "|" + fixedLine }
        if !line.hasSuffix("|") { fixedLine = fixedLine + "|" }
        fixedLines.append(fixedLine)
    }
    return fixedLines.joined(separator: "\n")
}
