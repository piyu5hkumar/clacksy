enum KeyMap {
    static let capsLock: UInt16 = 57

    static let modifierFlags: [UInt16: UInt64] = [
        59: 0x1, 56: 0x2, 60: 0x4, 55: 0x8, 54: 0x10, 58: 0x20, 61: 0x40, 62: 0x2000,
    ]

    static func isModifier(_ code: UInt16) -> Bool {
        code == capsLock || modifierFlags[code] != nil
    }

    static let keys: [(mac: UInt16, name: String, legacy: [Int])] = [
        (53, "Escape", [1]), (18, "Digit1", [2]), (19, "Digit2", [3]), (20, "Digit3", [4]),
        (21, "Digit4", [5]), (23, "Digit5", [6]), (22, "Digit6", [7]), (26, "Digit7", [8]),
        (28, "Digit8", [9]), (25, "Digit9", [10]), (29, "Digit0", [11]), (27, "Minus", [12]),
        (24, "Equal", [13]), (51, "Backspace", [14]), (48, "Tab", [15]),
        (12, "KeyQ", [16]), (13, "KeyW", [17]), (14, "KeyE", [18]), (15, "KeyR", [19]),
        (17, "KeyT", [20]), (16, "KeyY", [21]), (32, "KeyU", [22]), (34, "KeyI", [23]),
        (31, "KeyO", [24]), (35, "KeyP", [25]), (33, "BracketLeft", [26]), (30, "BracketRight", [27]),
        (36, "Enter", [28]), (59, "ControlLeft", [29]),
        (0, "KeyA", [30]), (1, "KeyS", [31]), (2, "KeyD", [32]), (3, "KeyF", [33]),
        (5, "KeyG", [34]), (4, "KeyH", [35]), (38, "KeyJ", [36]), (40, "KeyK", [37]),
        (37, "KeyL", [38]), (41, "Semicolon", [39]), (39, "Quote", [40]), (50, "Backquote", [41]),
        (56, "ShiftLeft", [42]), (42, "Backslash", [43]),
        (6, "KeyZ", [44]), (7, "KeyX", [45]), (8, "KeyC", [46]), (9, "KeyV", [47]),
        (11, "KeyB", [48]), (45, "KeyN", [49]), (46, "KeyM", [50]), (43, "Comma", [51]),
        (47, "Period", [52]), (44, "Slash", [53]), (60, "ShiftRight", [54]),
        (67, "NumpadMultiply", [55]), (58, "AltLeft", [56]), (49, "Space", [57]), (57, "CapsLock", [58]),
        (122, "F1", [59]), (120, "F2", [60]), (99, "F3", [61]), (118, "F4", [62]), (96, "F5", [63]),
        (97, "F6", [64]), (98, "F7", [65]), (100, "F8", [66]), (101, "F9", [67]), (109, "F10", [68]),
        (71, "NumLock", [69]), (89, "Numpad7", [71]), (91, "Numpad8", [72]), (92, "Numpad9", [73]),
        (78, "NumpadSubtract", [74]), (86, "Numpad4", [75]), (87, "Numpad5", [76]), (88, "Numpad6", [77]),
        (69, "NumpadAdd", [78]), (83, "Numpad1", [79]), (84, "Numpad2", [80]), (85, "Numpad3", [81]),
        (82, "Numpad0", [82]), (65, "NumpadDecimal", [83]), (10, "IntlBackslash", [86]),
        (103, "F11", [87]), (111, "F12", [88]), (105, "F13", [91]), (107, "F14", [92]), (113, "F15", [93]),
        (76, "NumpadEnter", [3612]), (62, "ControlRight", [3613]), (75, "NumpadDivide", [3637]),
        (61, "AltRight", [3640]), (115, "Home", [3655, 60999]), (126, "ArrowUp", [57416, 61000]),
        (116, "PageUp", [3657, 61001]), (123, "ArrowLeft", [57419, 61003]),
        (124, "ArrowRight", [57421, 61005]), (119, "End", [3663, 61007]),
        (125, "ArrowDown", [57424, 61008]), (121, "PageDown", [3665, 61009]),
        (114, "Insert", [3666, 61010]), (117, "Delete", [3667, 61011]),
        (55, "MetaLeft", [3675]), (54, "MetaRight", [3676]), (81, "NumpadEqual", [3597]),
    ]
}
