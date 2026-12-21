Feature: Two maps on one page
  Each map is found by its name.

  Background:
    Given I am on "/two-maps.html"

  Scenario: Both maps are shown
    Then the page should show 2 maps
    And the "Overview" map should be shown
    And the "Paris sights" map should be shown
    And the "Paris sights" map should have the markers "Eiffel Tower, Louvre, Notre-Dame"

  Scenario: A sight's popup
    When I open the popup of the marker "Eiffel Tower" on the "Paris sights" map
    Then the popup on the "Paris sights" map should read "330 metres high"

  Scenario: Drag the sights map
    When I drag the "Paris sights" map 300 pixels to the right
    Then the "Paris sights" map view should not show the marker "Notre-Dame"
