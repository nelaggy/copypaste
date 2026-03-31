//
//  mdToCsv.swift
//  copypaste
//
//  Created by Galen Lee on 28/03/2026.
//

import Foundation
func convertMdToCsv(_ md: String) -> String {
    let lines = md.components(separatedBy: .newlines)
    var csvLines: [String] = []
    
    for line in lines {
        let trimmedLine = line.trimmingCharacters(in: .whitespaces)
        // Determine if it's a separator line (e.g. |---|---|)
        let contentWithoutPipesAndDashes = trimmedLine
            .replacingOccurrences(of: "|", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
        
        if contentWithoutPipesAndDashes.isEmpty {
            print("skipping")
            continue // Skip markdown table separator lines
        }
        
        // Replace | with ,
        var csvLine = trimmedLine
        if csvLine.hasPrefix("|") { csvLine.removeFirst() }
        if csvLine.hasSuffix("|") { csvLine.removeLast() }
        
        let cells = csvLine.split(separator: "|", omittingEmptySubsequences: false).map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        
        csvLines.append(cells.joined(separator: "\t"))
    }
    
    return csvLines.joined(separator: "\n")
}
