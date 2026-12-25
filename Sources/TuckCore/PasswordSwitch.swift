/// "Keep this private". It turns itself on when the name sounds secret, and off again if the name
/// changes, but never argues with the user's own choice.
public struct PasswordSwitch: Equatable {
    public private(set) var isOn: Bool
    /// The name turned it on, not the user.
    public private(set) var isAutomatic = false
    private var userSaidNo: Bool

    public init(isOn: Bool = false, userSaidNo: Bool = false) {
        self.isOn = isOn
        self.userSaidNo = userSaidNo
    }

    public mutating func flip() {
        userSaidNo = isOn
        isOn.toggle()
        isAutomatic = false
    }

    public mutating func nameChanged(to name: String) {
        let soundsSecret = Guess.soundsSecret(name)
        if soundsSecret, !isOn, !userSaidNo {
            isOn = true
            isAutomatic = true
        } else if !soundsSecret, isAutomatic {
            isOn = false
            isAutomatic = false
        }
    }
}
