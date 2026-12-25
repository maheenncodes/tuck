Feature: Non-functional requirements
  What has to be true of Tuck whatever the user is doing

  # Privacy

  Scenario: Nothing leaves this Mac
    Then the code has no networking, analytics or logging

  Scenario: The clipboard is not watched
    Then the clipboard is read only when I save with ⌘⇧S or paste
    And no timer or background task reads it

  Scenario: What Tuck copies stays on this Mac
    When Tuck puts an item on the clipboard
    Then it is not sent to my other devices by Universal Clipboard
    And my own copy is put back the way it was

  Scenario: Only my account can read the file
    When an item is saved
    Then only my account can read or change the file

  # Safety of saved data

  Scenario: Items survive a restart
    When I reopen Tuck
    Then every item is there in the same order

  Scenario: An unreadable file is kept, not overwritten
    Given the file with my items is damaged
    When Tuck opens
    Then the damaged file is kept beside the new one
    And I am told about it

  Scenario: A failed save changes nothing
    Given the file cannot be written
    When I save an item
    Then I see an error
    And the list does not show the item

  Scenario: An interrupted private item clean-up is finished later
    Given Tuck stopped before the content of a deleted private item was gone
    When Tuck opens again
    Then the clean-up is finished
    And a private item that is in use again is left alone

  Scenario: Quitting puts my clipboard back first
    Given I pasted an item less than a second ago
    When I quit Tuck
    Then what I had copied is back on the clipboard

  Scenario: Items from earlier versions still open
    Given items and settings were saved by an earlier version
    When I open a newer Tuck
    Then they are all there

  # Speed

  Scenario: Search feels instant with a thousand items
    Given I have 1,000 saved items
    When I search
    Then the results are ready in under a tenth of a second

  @manual
  Scenario: Pasting takes about two seconds in all
    When I press ⌘⇧V, type a few letters and press Enter
    Then the text is in my app within about two seconds

  # Accessibility and look

  @picture
  Scenario: Tuck looks right in light and dark
    Then every screen is readable in light and in dark

  @manual
  Scenario: Everything works from the keyboard and with VoiceOver
    Then every action has a key or can be reached with Tab
    And VoiceOver reads names, types and results, and never hidden text

  # Compatibility and upkeep

  Scenario: One app runs on both kinds of Mac
    Then the build makes one app for Apple silicon and Intel, for macOS 14 or later

  Scenario: The rules do not depend on the screens
    Then the rules use no window or clipboard code, so they can be tested without either
    And the Mac parts never use the screens

  Scenario: The specification and the tests match
    Then every scenario without a tag has a test with the same name
    And every test has a scenario
