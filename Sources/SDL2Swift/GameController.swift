//
//  GameController.swift
//  SDL2Swift
//

import SDL2

/// SDL Game Controller
public final class GameController {

    internal let internalPointer: OpaquePointer

    /// Persistent id used by controller events after the device is opened.
    public let instanceID: Int32

    deinit {
        SDL_GameControllerClose(internalPointer)
    }

    /// Open the game controller at an SDL device index.
    public init(index: Int32) throws {
        let internalPointer = try SDL_GameControllerOpen(index).sdlThrow(type: type(of: self))
        let joystick: OpaquePointer
        do {
            joystick = try SDL_GameControllerGetJoystick(internalPointer).sdlThrow(type: type(of: self))
        } catch {
            SDL_GameControllerClose(internalPointer)
            throw error
        }
        let instanceID = SDL_JoystickInstanceID(joystick)

        guard instanceID >= 0 else {
            let error = SDLError.current()
                ?? SDLError(errorMessage: "SDL_JoystickInstanceID failed", debugInformation: nil)
            SDL_GameControllerClose(internalPointer)
            throw error
        }

        self.internalPointer = internalPointer
        self.instanceID = instanceID
    }
}
