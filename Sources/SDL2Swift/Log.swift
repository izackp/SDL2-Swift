//
//  Log.swift
//
//
//  Created by Isaac Paul on 5/23/23.
//

import SDL2

public struct Log {

    /// Receives every message SDL logs: the category, the priority and the text.
    /// SDL calls it on whichever thread logged.
    public typealias Output = @Sendable (LogCategory, LogPriority, String) -> Void

    /// Set the priority of all log categories.
    public static func setAllPriority(_ priority:LogPriority) {
        SDL_LogSetAllPriority(priority)
    }

    /// Set the priority of a particular log category.
    public static func setPriority(_ category:LogCategory, _ priority:LogPriority) {
        SDL_LogSetPriority(Int32(category.rawValue), priority)
    }

    /// Get the priority of a particular log category.
    public static func getPriority(_ category:LogCategory) -> LogPriority {
        return SDL_LogGetPriority(Int32(category.rawValue))
    }

    public static func resetPriorities() {
        SDL_LogResetPriorities()
    }

    public static func log(_ msg:String) {
        message(.application, .verbose, msg)
    }

    public static func verbose(_ cat:LogCategory, _ msg:String) {
        message(cat, .verbose, msg)
    }

    public static func debug(_ cat:LogCategory, _ msg:String) {
        message(cat, .debug, msg)
    }

    public static func info(_ cat:LogCategory, _ msg:String) {
        message(cat, .info, msg)
    }

    public static func warn(_ cat:LogCategory, _ msg:String) {
        message(cat, .warn, msg)
    }

    public static func error(_ cat:LogCategory, _ msg:String) {
        message(cat, .error, msg)
    }

    public static func critical(_ cat:LogCategory, _ msg:String) {
        message(cat, .critical, msg)
    }

    /// Log `text` as is (SDL_LogMessage). The text is passed as a "%s" argument, never as the
    /// format, so a "%" in it is printed rather than read as a format specifier.
    public static func message(_ cat:LogCategory, _ priority:LogPriority, _ text:String) {
        text.withCString { (text:UnsafePointer<CChar>) in
            withVaList([text]) {
                SDL_LogMessageV(Int32(cat.rawValue), priority, "%s", $0)
            }
        }
    }

    /// Send SDL's log messages to `output` instead of SDL's default output
    /// (SDL_LogSetOutputFunction). nil restores SDL's default.
    public static func setOutput(_ output: Output?) {
        SDL_LockMutex(outputLock)
        if defaultOutput == nil {
            var function: SDL_LogOutputFunction? = nil
            var userData: UnsafeMutableRawPointer? = nil
            SDL_LogGetOutputFunction(&function, &userData)
            defaultOutput = (function, userData)
        }
        currentOutput = output
        SDL_UnlockMutex(outputLock)

        if output == nil, let (function, userData) = defaultOutput {
            SDL_LogSetOutputFunction(function, userData)
        } else {
            SDL_LogSetOutputFunction(forwardToOutput, nil)
        }
    }
}

// SDL_LogOutputFunction is a C function pointer, which cannot capture a closure, so the closure
// lives here and one fixed C function forwards to it. SDL does not lock its own pointer swap
// (SDL_LogSetOutputFunction), so the closure is read under this lock and called outside it.
private extension Log {
    nonisolated(unsafe) static let outputLock = SDL_CreateMutex()
    nonisolated(unsafe) static var currentOutput: Output? = nil
    nonisolated(unsafe) static var defaultOutput: (SDL_LogOutputFunction?, UnsafeMutableRawPointer?)? = nil

    static let forwardToOutput: SDL_LogOutputFunction = { _, category, priority, message in
        SDL_LockMutex(outputLock)
        let output = currentOutput
        SDL_UnlockMutex(outputLock)
        guard let output, let message else { return }
        output(LogCategory(rawValue: UInt32(bitPattern: category)) ?? .application, priority, String(cString: message))
    }
}
