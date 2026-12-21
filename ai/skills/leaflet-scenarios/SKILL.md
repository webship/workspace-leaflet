---
name: leaflet-scenarios
description: Write webship-js scenarios for a site with Leaflet maps in the Webship Workspace from phrases that exist — the step pack's steps by area (the map and its tiles, zoom, markers and tooltips, popups, the layers control, GeoJSON shapes, the place the view shows), the traps found on real maps, and three features that pass on a site built with the test app. Use when writing or fixing a scenario for a page with a map, choosing a step for a map, or turning a manual check of a map into a feature.
---

# leaflet-scenarios

Scenarios for a site built with the Leaflet plugin (`bash cmd-leaflet-project.sh <site> --install`, the test app of
the step pack) in a container-based workspace (DDEV by default), tested with webship-js and
`@webship-js/leaflet-steps` once `bash cmd-tools-testing.sh <site>` set the project up. Every phrase below exists in
the pack or in webship-js; a scenario names no platform. `the map` is the only map of a page; `the "Overview" map`
names one (its `aria-label`, `aria-labelledby` text, `title` or `id`).

## No accounts

The test app has no accounts: a scenario opens a page of it (`Given I am on "/"`). Never create an account in a suite.

## The map and zoom

```gherkin
Then the map should be shown
Then the "Overview" map should be shown
Then the page should show 2 maps
Then the credits of the map should read "Grid tiles drawn by the test app"
When I drag the "Paris sights" map 300 pixels to the right
When I zoom in on the map
When I zoom out on the map 2 times
When I double-click the map
Then the zoom level of the map should be 5
Then the zoom level of the map should be at least 5
Then zooming out on the map should not be available
```

## Markers and tooltips

```gherkin
Then the map should have 6 markers
Then the map view should show 1 marker
Then the map should have the markers "London, Paris, Berlin"
Then the map view should show the marker "Paris"
Then the map view should not show the marker "London"
When I click the marker "Louvre" on the "Paris sights" map
When I point at the marker "Rome"
Then the map should show the tooltip "Rome, a capital"
```

## Popups

```gherkin
When I open the popup of the marker "Paris"
Then the map should show a popup
Then the popup should have the heading "Paris"
Then the popup should read "Capital of France, on the Seine."
When I close the popup
Then the map should show no popup
```

## The layers control

```gherkin
Then the map should offer the base layers "Light, Dark"
Then the map should offer the layers "Capitals, Mountain ranges, Rivers"
When I choose the "Dark" base layer
Then the "Dark" base layer should be chosen
When I turn on the "Mountain ranges" layer
Then the "Mountain ranges" layer should be on
```

## Shapes and the view

```gherkin
Then the map should have 2 shapes
When I click the shape "Alps"
Then the map view should show the shape "Danube"
Then the map view should show the place 48.8566, 2.3522
Then the map should be centred on 41.9028, 12.4964
```

## Traps found on real maps

- Markers stay in the page when out of view: count `the map view` for what a person sees.
- Opening a popup can move the map to fit it; a flight (`flyTo`) takes a second or more: the steps wait until the map
  is at rest, so check the view after them, not a fixed time later.
- The layers control opens under the pointer and hides its button: the steps point at it, as a person does.
- A marker without `alt` or `title` has no name: ask for one in the page, do not click by position.
- The zoom level, the view and shape names need the map object (a global variable, or the library as a global script).
- Tiles from a public tile server make a suite slow and flaky: serve them from the site under test.

## Examples

- [`examples/capitals.feature`](examples/capitals.feature): the map, zoom, markers in view and a flight to a place.
- [`examples/popups-and-layers.feature`](examples/popups-and-layers.feature): a popup, the background, layers on and off.
- [`examples/two-maps.feature`](examples/two-maps.feature): two named maps on a page, a drag, a marker's popup.

Copy them into `tests/features/` of a project of a site built with `--install` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/capitals.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For pages with maps.** Start with `ch07-waiting-dynamic-content.md` (waiting on the map's own signals, never on
  the clock), `ch27-testing-spa.md` (pages that draw late and move on their own) and `ch17-custom-step-definitions.md`
  (why a map step reaches the map object for what the page does not show).
