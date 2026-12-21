Feature: The capitals map
  The map of six capitals: shown, zoomed, and moved to one capital.

  Background:
    Given I am on "/"
    And the map should be shown

  Scenario: Six capitals in view
    Then the map should have 6 markers
    And the map view should show 6 markers
    And the zoom level of the map should be 4

  Scenario: Zoom in and out
    When I zoom in on the map 2 times
    Then the zoom level of the map should be 6
    When I zoom out on the map
    Then the zoom level of the map should be 5

  Scenario: Fly to one capital
    When I press "Show Rome"
    Then the map should be centred on 41.9028, 12.4964
    And the map view should show the marker "Rome"
    And the map view should not show the marker "London"
