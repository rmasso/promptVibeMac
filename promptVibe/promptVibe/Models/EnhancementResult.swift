//
//  EnhancementResult.swift
//  promptVibe
//
//  Created by Ruben Masso on 2/24/26.
//

import Foundation

struct EnhancementResult: Codable {
    let fullPrompt: String
    let sections: [EnhancementSection]

    struct EnhancementSection: Codable, Identifiable {
        let id: String
        let title: String
        var text: String
    }
}
