//
//  copypasteApp.swift
//  copypaste
//
//  Created by Galen Lee on 27/03/2026.
//

import SwiftUI

@main
struct copypasteApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
    
}

class AppDelegate: NSObject, NSApplicationDelegate {
    
    var eventTap: CFMachPort?
    var isSimulatingPaste = false
    
    // Called once the app is ready to run but before it displays anything
    func applicationDidFinishLaunching(_ notification: Notification) {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(opts as CFDictionary)
        
        if accessEnabled {
            setupEventTap()
        } else {
            print("Accessibility access not granted. Please allow access in System Preferences.")
        }
    }
    
    func setupEventTap() {
        let eventMask = (1 << CGEventType.keyDown.rawValue)
        let observer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                guard let refcon = refcon else { return Unmanaged.passRetained(event) }
                let mySelf = Unmanaged<AppDelegate>.fromOpaque(refcon).takeUnretainedValue()
                return mySelf.handleCGEvent(proxy: proxy, type: type, event: event)
            },
            userInfo: observer
        ) else {
            print("Failed to create event tap")
            return
        }
        
        self.eventTap = tap
        let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }
    
    func handleCGEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .keyDown {
            let flags = event.flags
            let keycode = event.getIntegerValueField(.keyboardEventKeycode)
            
            // cmd + v (keycode 9)
            if flags.contains(.maskCommand), keycode == 9 {
                if isSimulatingPaste {
                    return Unmanaged.passRetained(event) // Let our programmatic paste go through
                }
                
                if let frontmostApp = NSWorkspace.shared.frontmostApplication {
                    if frontmostApp.bundleIdentifier == "com.microsoft.Excel" {
                        let pasteboard = NSPasteboard.general
                        // Check if it's an image
                        if let images = pasteboard.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage],
                           !images.isEmpty {
                            print("Excel paste with image detected! Pausing propagation...")
                            processClipboardForExcel()
                            return nil // Block the original paste event
                        }
                    } else if frontmostApp.bundleIdentifier == "md.obsidian" {
                        let pasteboard = NSPasteboard.general
                        // Check if it's an image
                        if let images = pasteboard.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage],
                           !images.isEmpty {
                            print("Obsidian paste with image detected! Pausing propagation...")
                            processClipboardForObsidian()
                            return nil // Block the original paste event
                        }
                    }
                }
            }
        }
        return Unmanaged.passRetained(event)
    }
    
    func processClipboardForExcel() {
        let pasteboard = NSPasteboard.general
        guard let images = pasteboard.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage],
              let firstImage = images.first,
              let tiffData = firstImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            print("No image found in clipboard.")
            return
        }
        
        let base64String = pngData.base64EncodedString()
        
        callOllama(base64String: base64String, prompt: "Table-recognition:") { [weak self] responseText in
            guard let self = self, let text = responseText else { return }
            
            var htmlToTest = text
            var isValid = self.isValidHTML(htmlToTest)
            
            if !isValid {
                print("Invalid HTML detected. Attempting naive fix...")
                htmlToTest = htmlToTest
                    .replacingOccurrences(of: "<ttd>", with: "<td>")
                    .replacingOccurrences(of: "</ttd>", with: "</td>")
                    .replacingOccurrences(of: "<tdd>", with: "<td>")
                    .replacingOccurrences(of: "</tdd>", with: "</td>")
                isValid = self.isValidHTML(htmlToTest)
            }
            
            if isValid {
                print("Valid HTML Table received! Simulating paste...")
                DispatchQueue.main.async {
                    pasteboard.clearContents()
                    // Set as HTML so Excel can natively interpret the tables
                    pasteboard.setString(htmlToTest, forType: .html)
                    pasteboard.setString(htmlToTest, forType: .string)
                    self.simulatePaste()
                }
            } else {
                print("Invalid HTML detected even after naive fix. Reverting to Text-recognition...")
                callOllama(base64String: base64String, prompt: "Text-recognition:") { textResponse in
                    guard let textResp = textResponse else { return }
                    print("Ollama response received. fixing")
                    let pasteText = fixMd(textResp)
                    print("Converted text:\n\(pasteText)")
                    
                    DispatchQueue.main.async {
                        pasteboard.clearContents()
                        pasteboard.setString(pasteText, forType: .string)
                        print("Updates copied to clipboard! Simulating paste...")
                        self.simulatePaste()
                    }
                }
            }
        }
    }
    
    func processClipboardForObsidian() {
        let pasteboard = NSPasteboard.general
        guard let images = pasteboard.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage],
              let firstImage = images.first,
              let tiffData = firstImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            print("No image found in clipboard.")
            return
        }
        
        let base64String = pngData.base64EncodedString()
        
        callOllama(base64String: base64String, prompt: "Text-recognition:") { [weak self] responseText in
            guard let self = self, let text = responseText else { return }
            print("Ollama response received. fixing")
            let fixedText = self.fixMaths(text)
            print("Converted text:\n\(fixedText)")
            
            DispatchQueue.main.async {
                pasteboard.clearContents()
                pasteboard.setString(fixedText, forType: .string)
                print("Updates copied to clipboard! Simulating paste...")
                self.simulatePaste()
            }
        }
    }
    
    func isValidHTML(_ html: String) -> Bool {
        // Simple script to check if HTML is structurally valid by checking for unclosed/mismatched tags via XMLParser.
        // It wraps the text in a root node to ensure single-root validity.
        // Also ensure it looks somewhat like a table if Table-recognition was successful.
        if !html.lowercased().contains("<table") {
            return false // Reject if there's no table at all
        }
        
        let wrapped = "<root>\(html)</root>"
        guard let data = wrapped.data(using: .utf8) else { return false }
        
        let parser = XMLParser(data: data)
        return parser.parse() // Returns true if valid, false if invalid/unterminated sequences
    }
    
    func simulatePaste() {
        isSimulatingPaste = true
        
        let target = CGEventSource(stateID: .hidSystemState)
        let vKeyCode: CGKeyCode = 9
        
        // Command down
        guard let cmdDown = CGEvent(keyboardEventSource: target, virtualKey: 55, keyDown: true) else { return }
        cmdDown.flags = .maskCommand
        cmdDown.post(tap: .cgSessionEventTap)
        
        // V down
        guard let vDown = CGEvent(keyboardEventSource: target, virtualKey: vKeyCode, keyDown: true) else { return }
        vDown.flags = .maskCommand
        vDown.post(tap: .cgSessionEventTap)
        
        // V up
        guard let vUp = CGEvent(keyboardEventSource: target, virtualKey: vKeyCode, keyDown: false) else { return }
        vUp.flags = .maskCommand
        vUp.post(tap: .cgSessionEventTap)
        
        // Command up
        guard let cmdUp = CGEvent(keyboardEventSource: target, virtualKey: 55, keyDown: false) else { return }
        cmdUp.post(tap: .cgSessionEventTap)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isSimulatingPaste = false
        }
    }
    
    func fixMaths(_ expression: String) -> String {
        let placeholder = "___ESCAPED_DOLLAR___"
        let temp = expression.replacingOccurrences(of: "\\$", with: placeholder)
        
        let parts = temp.components(separatedBy: "$")
            .map { $0.replacingOccurrences(of: placeholder, with: "\\$").trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            
        if parts.count <= 1 {
            return parts.first ?? ""
        } else {
            let joined = parts.joined(separator: " \\\\\n")
            return "\\begin{gather*}\n\(joined)\n\\end{gather*}"
        }
    }
    
    

    // Called when the user (or system) tries to quit the app
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        // Return .terminateNow or .terminateCancel if you need to save work first
        return .terminateNow
    }
}
