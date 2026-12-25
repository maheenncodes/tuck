Feature: Editing and deleting
  As someone whose links and commands change
  I want to keep my list up to date
  So that I can trust what I paste

  Scenario: Editing from the keyboard
    Given an item is highlighted
    When I press ⌘E
    Then the edit window opens for that item

  Scenario: Editing changes the item in place
    When I change an item's name and text
    Then it keeps its place in the list
    And there is still only one of it

  Scenario: Cancelling an edit brings me back to my search
    Given I searched and moved the highlight before editing
    When I cancel the edit
    Then the same search and highlight are back

  Scenario: Deleting from the keyboard
    Given an item is highlighted and the search is empty
    When I press ⌘⌫
    Then it is deleted and the next item is highlighted

  Scenario: ⌘⌫ edits the search while I am searching
    Given I typed a search
    When I press ⌘⌫
    Then no item is deleted

  Scenario: Undo puts an item back where it was
    Given I just deleted an item
    When I press ⌘Z or click Undo
    Then it is back in the same place and highlighted

  Scenario: Undo covers the last delete only
    Given I deleted "A" and then "B"
    When I undo
    Then "B" is back and "A" stays deleted
