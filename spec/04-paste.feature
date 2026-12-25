Feature: Pasting an item
  As someone who has found the right item
  I want it to go straight into the app I was using
  So that I can carry on

  Scenario: Enter pastes the highlighted item
    When I press Enter
    Then the highlighted item is chosen
    And holding Enter down does not choose it twice

  @manual
  Scenario: One-step pasting puts the text at my cursor
    Given one-step pasting is on
    When I choose an item by Enter or by clicking it
    Then the list closes and the text appears in the app I was using
    And no message is shown

  Scenario: Pasting is always plain text
    When I paste an item
    Then the other app gets the words and no styling

  Scenario: What I had copied is put back
    Given I copied something with text, pictures or several formats
    When I paste an item
    Then what I had copied is back on the clipboard a second later in every format

  Scenario: Two quick pastes still put back my own copy
    When I paste two items within a second
    Then the clipboard goes back to what I had copied before the first

  Scenario: A newer copy is never overwritten
    Given I pasted an item
    When I copy something else within a second
    Then my new copy stays on the clipboard

  Scenario: A command never runs by itself
    Given a saved command ends with a line break
    When I paste it into a terminal
    Then the line break at the end is left out
    And I decide when to run it

  Scenario: Without permission the item is copied
    Given one-step pasting is off
    When I choose an item
    Then it stays on the clipboard for me to paste with ⌘V
    And Tuck does not press any keys

  Scenario: Nothing is pasted when no other app would get it
    Given there is no other app in front, or it is Tuck itself
    When I choose an item
    Then it is copied instead of pasted

  @manual
  Scenario: Moving to another app stops the paste
    Given I chose an item
    When I switch to a different app before it is pasted
    Then nothing is pasted there and the item is copied instead

  Scenario: The row says that an item was copied
    Given one-step pasting is off
    When I choose an item
    Then its row says "Copied" and the list closes
    And no other message is shown

  @manual
  Scenario: I can press ⌘V straight after choosing
    Given one-step pasting is off
    When I choose an item and press ⌘V at once
    Then it is pasted into the app I was using

  @manual
  Scenario: The menu bar icon says when Tuck copied instead of pasting
    Given one-step pasting is on
    When Tuck has to copy an item instead
    Then the menu bar icon is a tick for a moment
