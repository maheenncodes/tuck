Feature: Saving an item
  As someone who reuses the same links and commands
  I want to save text with a name
  So that I can find it later

  @manual
  Scenario: Saving what I just copied
    Given I copied "https://example.com/reports" in another app
    When I press ⌘⇧S
    Then the add window opens with that text filled in
    And the cursor is in the name field

  @manual
  Scenario: Saving when nothing useful was copied
    Given my clipboard is empty or holds a file
    When I press ⌘⇧S
    Then an empty add window opens

  Scenario: Copied files are not treated as text
    Given I copied a file
    When Tuck reads the clipboard
    Then it finds no text

  Scenario: Styled text is saved as plain text
    Given I copied styled text
    When Tuck reads the clipboard
    Then it gets the words without the styling

  Scenario: A new item goes to the end of the list
    Given I have a saved item "First"
    When I save "https://example.com/r" as " Reports "
    Then my list is "First", "Reports"

  Scenario: Text and a name are both needed
    When I save without any text
    Then I am asked for the text
    When I save without a name
    Then I am asked for a name
    And nothing has been stored

  Scenario Outline: The type is worked out from the text
    When I type "<text>"
    Then it is treated as a <type>

    Examples:
      | text                  | type    |
      | https://example.com/a | link    |
      | git status            | command |
      | npm run dev           | command |
      | hello                 | text    |
      | github is nice        | text    |

  Scenario: The saved item is marked in the list
    When I save an item
    Then the list opens with that item highlighted
    And its row says "Saved" for a moment

  Scenario: The list closes by itself after a quick save
    Given I saved an item with ⌘⇧S or from the menu
    When the "Saved" mark goes away
    Then the list closes

  Scenario: The list stays open if I start using it after a save
    Given I saved an item with ⌘⇧S or from the menu
    When I press a key, change the search, delete something or press ⌘⇧V
    Then the list stays open

  Scenario: The list waits while my pointer is on it
    Given I saved an item with ⌘⇧S or from the menu
    And my pointer is over the list
    When the "Saved" mark goes away
    Then the list stays open until my pointer leaves

  Scenario: The list stays open when I saved from the list
    Given I opened the add window from the list
    When I save an item
    Then the list stays open after the "Saved" mark goes away

  Scenario: Still holding Enter after saving is not using the list
    Given I saved with Enter and am still holding it down
    When the "Saved" mark goes away
    Then nothing has been pasted
    And the list closes

  @manual
  Scenario: Unsaved typing is never thrown away by a shortcut
    Given the add window is open with text I have not saved
    When I press ⌘⇧V or ⌘⇧S
    Then the same window comes to the front with my text in it

  Scenario: Cancelling stores nothing
    Given I filled in the add window
    When I cancel
    Then nothing has been stored
