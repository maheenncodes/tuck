Feature: The menu bar icon and Settings
  As someone who likes a tidy Mac
  I want one small icon and a few settings
  So that Tuck stays out of the way

  @manual
  Scenario: The menu does everything the shortcuts do
    When I click the menu bar icon
    Then I can open my items, add one, open Settings, see the welcome screen or quit

  @manual
  Scenario: Changing a shortcut
    Given Settings is open
    When I click a shortcut and press new keys
    Then the new shortcut works in every app straight away
    And Escape or clicking away keeps the old one

  Scenario Outline: Shortcuts that would cause trouble are refused
    When I choose <keys> as the shortcut that opens my items
    Then it is refused because <reason>

    Examples:
      | keys | reason                             |
      | V    | it needs ⌘, ⌥ or ⌃                 |
      | ⌘V   | it is normal copy and paste        |
      | ⌘A   | other apps use it                  |
      | ⌘⇧S  | it is already my other shortcut    |

  Scenario: My settings are remembered
    When I change a shortcut and reopen Tuck
    Then the new shortcut is still there

  @manual
  Scenario: A shortcut that macOS refuses is reported
    When macOS does not allow a shortcut
    Then Settings says which one and asks me to pick another

  @manual
  Scenario: Starting at login is my choice
    Given "Start at login" is off until I turn it on
    When I turn it on
    Then Tuck opens the next time I log in
