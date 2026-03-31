//
//  ollama_api.swift
//  copypaste
//
//  Created by Galen Lee on 28/03/2026.
//

import Foundation


func callOllama(base64String: String, prompt: String, completion: @escaping (String?) -> Void) {
        guard let url = URL(string: "http://localhost:11434/api/generate") else {
            completion(nil)
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let payload: [String: Any] = [
            "model": "glm-ocr",
            "prompt": prompt,
            "images": [base64String],
            "stream": false
        ]
        
        guard let httpBody = try? JSONSerialization.data(withJSONObject: payload) else {
            completion(nil)
            return
        }
        request.httpBody = httpBody
        
        print("Calling Ollama API with prompt: \(prompt)...")
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Error calling Ollama API: \(error.localizedDescription)")
                completion(nil)
                return
            }
            
            guard let data = data,
                  let jsonObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let responseText = jsonObject["response"] as? String else {
                print("Failed to parse Ollama API response.")
                completion(nil)
                return
            }
            
            completion(responseText)
        }
        task.resume()
    }
