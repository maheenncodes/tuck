Feature: Opening the list and finding an item
  As someone in the middle of work
  I want my items to appear where I am typing
  So that I do not lose my place

  @manual
  Scenario: Opening the list from any app
    When I press ⌘⇧V in any app
    Then the list opens
    And I can type in the search field straight away
    And pressing ⌘⇧V again closes it

  Scenario: The list opens just below the text cursor
    Given there is room below my text cursor
    When I open the list
    Then it opens just below the cursor

  Scenario: The list opens above when there is no room below
    Given my text cursor is near the bottom of the screen
    When I open the list
    Then it opens just above the cursor

  Scenario: The list is always fully on screen
    Given my text cursor is anywhere on any display
    When I open the list
    Then no part of it is off the screen

  Scenario: The pointer is used when the text cursor cannot be found
    Given an app reports no cursor, an empty one or one off the screen
    When I open the list
    Then that cursor is ignored and the list opens at my pointer

  Scenario: Without a search I see the order I saved in
    When the search is empty
    Then every item is listed in the order I saved it

  Scenario: Name matches come before content matches
    When I search for "proxy"
    Then names starting with it come first
    And then names with a word starting with it
    And then other names that contain it
    And then items with it only in their content

  Scenario: Search ignores capitals and accents
    When I search for "cafe"
    Then I find "Café menu"

  Scenario: Arrow keys move the highlight and wrap around
    When I press Down past the last item
    Then the first item is highlighted
    When I press Up
    Then the last item is highlighted
    And I can still type in the search field

  Scenario: A new search highlights the best match
    Given I moved the highlight
    When I search
    Then the first result is highlighted

  Scenario: A resting pointer does not move the highlight
    Given my pointer rests over the list
    When rows scroll under it
    Then the highlight stays where it was
    When I move the pointer
    Then the row under it is highlighted

  Scenario: Nothing found offers to save it
    When I search for "vpn" and nothing matches
    Then pressing Enter opens the add window with "vpn" as the name

  @manual
  Scenario: Leaving the list closes it
    When I press Escape or click in another app
    Then the list closes
