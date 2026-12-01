//
//  String+Normalise.swift
//  CodeEdit
//
//  Created by Tommy Ludwig on 03.02.24.
//

import Foundation

extension String {
    /// Normalises the characters of the string by converting them to ASCII representation.
    /// Each character is transformed into its ASCII equivalent, and the resulting array
    /// of FuzzySearchCharacter objects contains both the original and normalised content.
    ///
    /// - Returns: An array of FuzzySearchCharacter objects representing the original and
    /// normalised content of each character in the string.
    func normalise() -> [FuzzySearchCharacter] {
        return self.lowercased().map { char in
            let foldedCharacter = String(char).folding(
                options: .diacriticInsensitive,
                locale: Locale(identifier: "en_US_POSIX")
            )
            guard let data = foldedCharacter.data(using: .ascii, allowLossyConversion: true),
                  let normalisedCharacter = String(data: data, encoding: .ascii) else {
                return FuzzySearchCharacter(content: String(char), normalisedContent: String(char))
            }

            return FuzzySearchCharacter(content: String(char), normalisedContent: normalisedCharacter)
        }
    }
}
