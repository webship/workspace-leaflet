Feature: The site answers, its maps load, and they work
  As the owner of the site
  I want the maps, their zoom, a popup and the layers control to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The site has no accounts: a scenario opens a page of it. It passes on a site built with --install (the test app
  # of the step pack); for your own pages, change the names of the maps, markers and layers.

  @critical
  Scenario: The site answers with its map
    Given I am on "/"
    Then the map should be shown
    And the map should have 6 markers

  Scenario: Zoom in and out
    Given I am on "/"
    When I zoom in on the map
    Then the zoom level of the map should be 5
    When I zoom out on the map
    Then the zoom level of the map should be 4

  Scenario: A marker's popup
    Given I am on "/"
    When I open the popup of the marker "Paris"
    Then the popup should have the heading "Paris"
    And the popup should read "Capital of France"

  Scenario: The layers control
    Given I am on "/"
    When I choose the "Dark" base layer
    Then the "Dark" base layer should be chosen
    When I turn on the "Mountain ranges" layer
    Then the map should have 5 shapes

  Scenario: The page with two maps
    Given I am on "/two-maps.html"
    Then the page should show 2 maps
    And the "Paris sights" map should have 3 markers
