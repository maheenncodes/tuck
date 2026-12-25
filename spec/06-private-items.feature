Feature: Private items
  As someone who reuses test passwords
  I want them kept apart from my other items
  So that saving one is safe

  Scenario: A private item's content is kept apart
    When I save a private item
    Then the file with my items has its name but not its content

  Scenario: Private items are locked to this Mac
    Given my Mac has a security chip
    When I save a private item
    Then its content is locked with a key that only this chip can use
    And only my account can read the file

  Scenario: Private items do not need the Keychain
    Given my Mac has a security chip
    When I use a private item after an update
    Then macOS does not ask for my password

  Scenario: A damaged private file is kept, not overwritten
    Given the file with private items cannot be used
    When I open one of them
    Then I am told to type its text again
    When I do that
    Then it works, and the old file is still there

  Scenario: Private items are always dots in the list
    When I look at a private item in the list
    Then I see dots, whatever its length

  Scenario: Private items are found by name only
    When I search for part of a private item's content
    Then it is not found
    When I search for its name
    Then it is found

  Scenario Outline: A name that sounds secret turns the private switch on
    When I name an item "<name>"
    Then "Keep this private" is <state>

    Examples:
      | name              | state |
      | VPN password      | on    |
      | API key           | on    |
      | GitHub token      | on    |
      | My PIN            | on    |
      | Staging dashboard | off   |
      | Spinning          | off   |

  Scenario: My own choice beats the guess
    Given the switch turned itself on because of the name
    When I turn it off and change the name
    Then it stays off

  Scenario: A copied password is recognised
    Given a password app marked what I copied as secret
    When Tuck reads the clipboard
    Then it knows to keep it private

  Scenario: A private item is read only when needed
    When I open a private item to edit it
    Then its content is not read
    When I rename it and save
    Then its content is unchanged
    When I press Show
    Then I see its content

  Scenario: Typing replaces a private item
    Given I opened a private item to edit it
    When I type a new one without pressing Show, and save
    Then the new one is stored

  Scenario: Making an item private removes it from the file
    Given I saved a password as normal text by mistake
    When I turn on "Keep this private" and save
    Then the file no longer has its content

  Scenario: Making an item normal again removes its private copy
    When I turn off "Keep this private" and save
    Then its private copy is gone

  Scenario: A deleted private item can be undone
    Given I deleted a private item
    When I undo
    Then its content is back

  Scenario: A deleted private item is gone when Undo is gone
    Given I deleted a private item
    When the list closes
    Then its content is gone too

  Scenario: Undo never loses a private item after several deletes
    Given I deleted an item, and then a private item
    When I undo
    Then the last private item is back with its content

  Scenario: A pasted private item does not stay on the clipboard
    When I paste a private item
    Then it is marked so that clipboard tools skip it
    And a second later it is off the clipboard

  Scenario: A copied private item is cleared after a while
    Given one-step pasting is off
    When I choose a private item
    Then it is marked so that clipboard tools skip it
    And after 90 seconds, or when Tuck quits, it is off the clipboard
    But anything I copied in the meantime stays

  Scenario: Touch ID is off until I turn it on
    When I have not changed any settings
    Then using a private item does not ask who I am

  Scenario: Tuck can ask for Touch ID before using a private item
    Given I turned on "Ask before using private items"
    When I paste, copy or show a private item
    Then I am asked for Touch ID, or my Mac password if Touch ID is not available
    And without it the item is not pasted, copied or shown

  Scenario: Touch ID is not needed for other items
    Given I turned on "Ask before using private items"
    When I paste a link, a command or text
    Then I am not asked

  Scenario: Renaming or replacing a private item does not need Touch ID
    Given I turned on "Ask before using private items"
    When I rename a private item or type a new one over it
    Then I am not asked, because its content is not read

  Scenario: Turning Touch ID on works at once
    When I turn on "Ask before using private items"
    Then the switch is on straight away, without asking who I am

  Scenario: Only I can turn Touch ID off
    Given I turned on "Ask before using private items"
    When someone turns it off
    Then they are asked for Touch ID or the Mac password first
    And without it the setting stays on

  @manual
  Scenario: I can carry on after Touch ID
    Given I was asked for Touch ID in Settings or while editing
    When the Touch ID box closes
    Then the window I was in has the keyboard again

  @manual
  Scenario: Touch ID works with the real sensor
    Given I turned on "Ask before using private items"
    When I choose a private item and touch the sensor
    Then it is pasted into the app I was using

  Scenario: A problem with private items is explained and changes nothing
    Given private items cannot be read or written
    When I save, show or change a private item
    Then I see what went wrong
    And nothing is half saved
