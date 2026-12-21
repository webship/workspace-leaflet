Feature: Popups and layers
  A marker's popup, the background and the layers of the capitals map.

  Background:
    Given I am on "/"
    And the map should be shown

  Scenario: Read a popup
    When I open the popup of the marker "Vienna"
    Then the popup should have the heading "Vienna"
    And the popup should read "on the Danube"
    When I close the popup
    Then the map should show no popup

  Scenario: The dark background
    When I choose the "Dark" base layer
    Then the "Dark" base layer should be chosen
    And the map should be shown

  Scenario: Mountain ranges on, capitals off
    When I turn on the "Mountain ranges" layer
    And I turn off the "Capitals" layer
    Then the map should have 5 shapes
    And the map should have no markers
    When I click the shape "Pyrenees"
    Then the popup should have the heading "Pyrenees"
