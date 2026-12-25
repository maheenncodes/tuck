Feature: One-step pasting
  As someone who does not want to press ⌘V each time
  I want to understand the macOS permission before I give it
  So that I can decide calmly

  @picture
  Scenario: The permission is explained before macOS asks
    When I am offered one-step pasting
    Then I am told what changes with it on and off
    And I am told that the macOS warning sounds broad, and what Tuck uses it for

  Scenario Outline: The steps match my version of macOS
    Given my Mac runs macOS <version>
    When I turn on one-step pasting
    Then the steps name "<permission>"

    Examples:
      | version | permission                       |
      | 14.0    | Accessibility                    |
      | 26.5    | Accessibility                    |
      | 27.0    | Device Control and Data Access   |
      | 27.2    | Device Control and Data Access   |
      | 27.3    | System & App Protection Override |
      | 28.0    | System & App Protection Override |

  @manual
  Scenario: Tuck notices the permission by itself
    Given the steps are on screen
    When I give the permission in System Settings
    Then Tuck says that one-step pasting is on without being reopened

  @picture
  Scenario: Help is there if I get stuck
    Given the steps are on screen
    When I click "Need help?"
    Then I see what to do if nothing changes

  @picture
  Scenario: The reminder in the list can be hidden
    Given one-step pasting is off
    When I open the list
    Then a small reminder offers to turn it on, with a button to hide it

  Scenario: A hidden reminder stays hidden
    Given I hid the reminder
    When I open Tuck another day
    Then the reminder is still hidden
