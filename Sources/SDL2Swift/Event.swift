//
//  Event.swift
//  SDL
//
//  Created by Alsey Coleman Miller on 6/6/17.
//

import SDL2

/// A key's virtual keycode (SDL_KeyCode). Open: values SDL adds later are kept, and a printable
/// key's value is its character (`a` is 97).
public typealias Keycode = SDL_KeyCode

/// Which window event happened (SDL_WindowEventID). Open, like every value SDL sends at runtime.
public typealias WindowEventID = SDL_WindowEventID

/// A game controller button (SDL_GameControllerButton).
public typealias GameControllerButton = SDL_GameControllerButton

/// A game controller axis (SDL_GameControllerAxis).
public typealias GameControllerAxis = SDL_GameControllerAxis

/// An SDL event. The wrapper reads SDL's C union once here, so each case carries only the
/// fields that belong to it. Event kinds the wrapper does not model arrive as `.other`.
public enum Event {
    case quit
    case window(Window)
    case key(Key)
    case mouseMotion(MouseMotion)
    case mouseButton(MouseButton)
    case mouseWheel(MouseWheel)
    case controllerButton(ControllerButton)
    case controllerAxis(ControllerAxis)
    /// A controller was connected. `deviceIndex` is not an instance id.
    case controllerAdded(deviceIndex: Int32)
    /// A controller was disconnected. `instanceID` matches the other controller events' `instanceID`.
    case controllerRemoved(instanceID: Int32)
    /// An event kind this wrapper does not model yet; `type` is its SDL_EventType value.
    case other(type: UInt32)

    /// Remove and return the next queued event, or nil when the queue is empty.
    public static func poll() -> Event? {
        var event = SDL_Event()
        guard SDL_PollEvent(&event) == 1 else { return nil }
        return Event(event)
    }

    /// Gather pending input from devices into the event queue.
    public static func pump() {
        SDL_PumpEvents()
    }
}

public extension Event {

    struct Window: Equatable, Sendable {
        public var windowID: UInt32
        public var id: WindowEventID
        /// Meaning depends on `id`: x or width for moved/resized/sizeChanged, display index for displayChanged.
        public var data1: Int32
        /// Meaning depends on `id`: y or height for moved/resized/sizeChanged.
        public var data2: Int32

        public init(windowID: UInt32 = 0, id: WindowEventID, data1: Int32 = 0, data2: Int32 = 0) {
            self.windowID = windowID
            self.id = id
            self.data1 = data1
            self.data2 = data2
        }
    }

    struct Key: Equatable, Sendable {
        public var windowID: UInt32
        public var keycode: Keycode
        public var isDown: Bool
        /// True when the OS repeats a held key.
        public var isRepeat: Bool

        public init(windowID: UInt32 = 0, keycode: Keycode, isDown: Bool, isRepeat: Bool = false) {
            self.windowID = windowID
            self.keycode = keycode
            self.isDown = isDown
            self.isRepeat = isRepeat
        }
    }

    struct MouseMotion: Equatable, Sendable {
        public var windowID: UInt32
        public var x: Int32
        public var y: Int32
        /// Movement since the previous motion event.
        public var xrel: Int32
        public var yrel: Int32

        public init(windowID: UInt32 = 0, x: Int32, y: Int32, xrel: Int32 = 0, yrel: Int32 = 0) {
            self.windowID = windowID
            self.x = x
            self.y = y
            self.xrel = xrel
            self.yrel = yrel
        }
    }

    struct MouseButton: Equatable, Sendable {
        /// A mouse button index. Mice can report more buttons than SDL names, so this is open.
        public struct Index: RawRepresentable, Hashable, Sendable {
            public let rawValue: UInt8
            public init(rawValue: UInt8) { self.rawValue = rawValue }

            // SDL_BUTTON_* are #defines, which API notes cannot name.
            public static let left = Index(rawValue: UInt8(SDL_BUTTON_LEFT))
            public static let middle = Index(rawValue: UInt8(SDL_BUTTON_MIDDLE))
            public static let right = Index(rawValue: UInt8(SDL_BUTTON_RIGHT))
            public static let x1 = Index(rawValue: UInt8(SDL_BUTTON_X1))
            public static let x2 = Index(rawValue: UInt8(SDL_BUTTON_X2))
        }

        public var windowID: UInt32
        public var button: Index
        public var isDown: Bool
        public var x: Int32
        public var y: Int32

        public init(windowID: UInt32 = 0, button: Index, isDown: Bool, x: Int32, y: Int32) {
            self.windowID = windowID
            self.button = button
            self.isDown = isDown
            self.x = x
            self.y = y
        }
    }

    struct MouseWheel: Equatable, Sendable {
        public var windowID: UInt32
        /// Scroll amount, already corrected for SDL_MOUSEWHEEL_FLIPPED: positive y is away from the user.
        public var x: Int32
        public var y: Int32

        public init(windowID: UInt32 = 0, x: Int32, y: Int32) {
            self.windowID = windowID
            self.x = x
            self.y = y
        }
    }

    struct ControllerButton: Equatable, Sendable {
        public var instanceID: Int32
        public var button: GameControllerButton
        public var isDown: Bool

        public init(instanceID: Int32, button: GameControllerButton, isDown: Bool) {
            self.instanceID = instanceID
            self.button = button
            self.isDown = isDown
        }
    }

    struct ControllerAxis: Equatable, Sendable {
        public var instanceID: Int32
        public var axis: GameControllerAxis
        /// -32768...32767 for sticks, 0...32767 for triggers.
        public var value: Int16

        public init(instanceID: Int32, axis: GameControllerAxis, value: Int16) {
            self.instanceID = instanceID
            self.axis = axis
            self.value = value
        }
    }
}

extension Event {

    init(_ event: SDL_Event) {
        switch SDL_EventType(rawValue: event.type) {
        case SDL_QUIT:
            self = .quit
        case SDL_WINDOWEVENT:
            let window = event.window
            self = .window(Window(windowID: window.windowID,
                                  id: WindowEventID(rawValue: WindowEventID.RawValue(window.event)) ?? WindowEventID.none,
                                  data1: window.data1, data2: window.data2))
        case SDL_KEYDOWN, SDL_KEYUP:
            let key = event.key
            let keycode = Keycode(rawValue: Keycode.RawValue(truncatingIfNeeded: key.keysym.sym))
            guard let keycode else { self = .other(type: event.type); return }
            self = .key(Key(windowID: key.windowID, keycode: keycode,
                            isDown: event.type == SDL_KEYDOWN.rawValue, isRepeat: key.repeat != 0))
        case SDL_MOUSEMOTION:
            let motion = event.motion
            self = .mouseMotion(MouseMotion(windowID: motion.windowID, x: motion.x, y: motion.y,
                                            xrel: motion.xrel, yrel: motion.yrel))
        case SDL_MOUSEBUTTONDOWN, SDL_MOUSEBUTTONUP:
            let button = event.button
            self = .mouseButton(MouseButton(windowID: button.windowID, button: .init(rawValue: button.button),
                                            isDown: event.type == SDL_MOUSEBUTTONDOWN.rawValue,
                                            x: button.x, y: button.y))
        case SDL_MOUSEWHEEL:
            let wheel = event.wheel
            let sign: Int32 = wheel.direction == SDL_MOUSEWHEEL_FLIPPED.rawValue ? -1 : 1
            self = .mouseWheel(MouseWheel(windowID: wheel.windowID, x: wheel.x &* sign, y: wheel.y &* sign))
        case SDL_CONTROLLERBUTTONDOWN, SDL_CONTROLLERBUTTONUP:
            let button = event.cbutton
            let value = GameControllerButton(rawValue: GameControllerButton.RawValue(button.button))
            guard let value else { self = .other(type: event.type); return }
            self = .controllerButton(ControllerButton(instanceID: button.which, button: value,
                                                      isDown: event.type == SDL_CONTROLLERBUTTONDOWN.rawValue))
        case SDL_CONTROLLERAXISMOTION:
            let axis = event.caxis
            let value = GameControllerAxis(rawValue: GameControllerAxis.RawValue(axis.axis))
            guard let value else { self = .other(type: event.type); return }
            self = .controllerAxis(ControllerAxis(instanceID: axis.which, axis: value, value: axis.value))
        case SDL_CONTROLLERDEVICEADDED:
            self = .controllerAdded(deviceIndex: event.cdevice.which)
        case SDL_CONTROLLERDEVICEREMOVED:
            self = .controllerRemoved(instanceID: event.cdevice.which)
        default:
            self = .other(type: event.type)
        }
    }
}
