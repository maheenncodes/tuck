Feature: First launch
  As someone who keeps useful text in a chat with myself
  I want to understand Tuck in one short screen
  So that I can start using it straight away

  @manual
  Scenario: The welcome screen opens once
    Given Tuck has never been opened on this Mac
    When I open Tuck
    Then I see the welcome screen
    And after I close it, it does not open again by itself

  @picture
  Scenario: The welcome screen explains the essentials
    When I see the welcome screen
    Then it says what Tuck is for
    And it shows how to save: copy with ⌘C, then press ⌘⇧S
    And it shows how to paste: press ⌘⇧V, then pick an item
    And it says that Tuck lives in the menu bar
    And it says what I do when one-step pasting is on and when it is off

  @manual
  Scenario: Saying no still leaves a working app
    Given I see the welcome screen
    When I choose "Not now"
    Then I am told that I will press ⌘V myself
    And I can add my first item

  Scenario: An empty list invites me to add an item
    Given I have no saved items
    When I open the list
    Then it tells me how to save my first item
    And pressing Enter opens an empty add window
