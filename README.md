<p align="center"><img src="https://raw.githubusercontent.com/webship/leaflet-steps/2.0.x/assets/logo.svg" alt="Leaflet logo" width="120"></p>

# @webship.co/workspace-leaflet

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-leaflet) · [GitHub](https://github.com/webship/workspace-leaflet) · [Issues](https://github.com/webship/workspace-leaflet/issues) · [Releases](https://github.com/webship/workspace-leaflet/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Leaflet for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
site of pages with Leaflet maps in containers (the map library at a pinned release, and the test app of the step pack:
six capitals with popups and tooltips, mountain ranges and rivers as GeoJSON, a layers control and a page with two
maps, served by the pack's small server, which draws the map tiles itself), a tool that runs npm, a restart and the
log of a site, the
[Leaflet step pack](https://github.com/webship/leaflet-steps) wired into the workspace's testing setup, and its
AI items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a site is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file of its own
(`.ddev/config.leaflet.yaml`), so the Tests menu of the row asks the plugin for its test users, and a site has
none (see [No accounts](#no-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
workspace's other JavaScript plugins run theirs: a generic project whose web container serves the site as a daemon.

No map comes from a public tile server: the site's server draws its tiles (`/tiles/<light|dark>/<z>/<x>/<y>.svg`), so a
suite runs the same offline, in CI and on a laptop.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-leaflet --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate leaflet --with-needs                        # plugins.leaflet in settings.yml
bash core/scripts/plugins.sh --install leaflet                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure leaflet                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require leaflet --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove leaflet` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-leaflet-project.sh`, `cmd-tools-leaflet-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `leaflet-site-builder`, `leaflet-tester` | `ai-agents/` |
| The skill `leaflet-scenarios` | `ai-skills/` |
| The command `/leaflet-test` | `ai-commands/` |
| The prompts `leaflet-build-and-test`, `leaflet-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate leaflet --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install leaflet
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
npm (which also fetches the test app from the step pack's package) and the site's server run in the web container.
The plugin asks for no command of its own on the machine. Its sites run on DDEV, the workspace's default runtime; the
builder does not offer the other runtimes of the workspace yet.

A site is one web container with Node.js 24, capped at 1 GB (the server needs about 50 MB), and no database container.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-leaflet-project.sh` | The builder, in the Build list as **Leaflet (pages with maps, with the test app)**, installed into every sites folder |
| `commands/cmd-tools-leaflet-cli.sh` | The run of a site: what it is, npm in its folder, a restart, its log, the files it serves |
| `scripts/functions/fun-leaflet.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_leaflet_users`, `add_leaflet_users`, `cancel_leaflet_users`, `testing_configure_leaflet`) |
| `scripts/args/arg-leaflet.sh`, `arg-leaflet-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/leaflet-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/leaflet-tester.md` | The agent that writes and runs scenarios with the Leaflet step pack |
| `ai/skills/leaflet-scenarios/` | The skill: the step pack's phrases by area, the traps found on real maps, three example features |
| `ai/commands/leaflet-test.md` | The slash command `/leaflet-test <site>`: set up, match every step, run, report |
| `ai/prompts/leaflet-build-and-test.md`, `leaflet-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Leaflet here |
| `features/leaflet.feature` | Scenarios for the dashboard's own browser suite |

The test app itself (`site/` of `@webship-js/leaflet-steps`) is not copied here: the builder takes it from the step
pack's package at the release line it pins (`^2.0.0`), so the site the workspace builds is the one the pack's CI proves.
`LEAFLET_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a CMS

A site of pages with maps ships no fixed content and has no accounts, and DDEV has no project type for it. The plugin
keeps the shape of the reference and changes only this:

| | WordPress (the reference) | Leaflet |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, no database container |
| Recognised by | The DDEV project type | The file `.ddev/config.leaflet.yaml`: the site's server as a daemon of the web container, the router's port, the release, and the plugin's claim on the project |
| Getting the code | `wp core download` | The test app of the step pack (its pages with `--install`, else a first page with one map), the map library pinned to the release, `npm install` in the web container |
| Install | `wp core install` | None: served by the pack's `serve.mjs` (node:http only), which also draws the map tiles |
| Database | MariaDB | None |
| Accounts | WP-CLI | None: the site has no accounts |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core asks the plugin's list (`leaflet`), which is empty |

No public domain, no public tile server and no account anywhere: the site answers at `https://<name>.ddev.site`
through the container tool's router. Leaflet is under the BSD 2-Clause licence.

## No accounts

The site has no accounts: nobody signs in. `set_leaflet_users` gives an empty list, so **Add the test users** and
**Cancel the test users** of the row's Tests menu (and `bash cmd-tools-add-users.sh leafletsite leaflet`) say so
and change nothing. `--add-users` of the builder is accepted for the Build form and adds nothing.

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-leaflet-project.sh leafletsite --install                              # the test app, the current release (1.9.4)
bash cmd-leaflet-project.sh leafletsite --leaflet-version 1.9.4 --install      # a release named
bash cmd-leaflet-project.sh leafletbare                                        # a first page with one map: add yours in public/
```

| Flag | What it does |
| --- | --- |
| `--install` | The test app of the step pack: "Capitals of Europe" (six capitals with popups and tooltips, mountain ranges and rivers as GeoJSON, a layers control with two backgrounds, buttons that fly to a place) and "Two maps" (two named maps on one page). Without it a first page with one map of its own |
| `--leaflet-version <X.Y.Z>` | The release of the map library, `1.9.4` (the current one) by default |
| `--add-users` | Accepted, and adds nothing: the site has no accounts |
| `--launch` | Open the site when it is ready |

The site answers at `https://leafletsite.ddev.site`. A project of the same name is deleted first. A build takes about
a minute (the container, then npm).

`ddev config`, `ddev start` and `ddev restart` run one at a time on the machine: the builder and its tool hold the
lock the dashboard and the core's ddev wrapper hold (`.ddev-router.lock` in the workspace folder; `WORKSPACE_DDEV_LOCK`
names another file), so two builds never recreate DDEV's router at once. The builder waits for the site by asking it
again, not by sleeping. Two optional keys in `core/config/plugin.leaflet.settings.yml` set how long: `wait` (the
seconds it waits for the site to answer, 240 by default) and `lock_wait` (the seconds it waits for the lock, 1800).

### Work on a site

```bash
bash cmd-tools-leaflet-cli.sh leafletsite                          # release, address, pages
bash cmd-tools-leaflet-cli.sh leafletsite --npm "ls leaflet"       # npm in the site folder of the web container
bash cmd-tools-leaflet-cli.sh leafletsite --restart                # the site's server started again
bash cmd-tools-leaflet-cli.sh leafletsite --logs                   # the end of the web container's log
bash cmd-tools-leaflet-cli.sh leafletsite --files                  # the files the site serves, to compare runs
```

A value of `--npm` that starts with a dash is joined to the flag with `=`, or the tool takes it for an option of its
own.

### Test a site

```bash
bash cmd-tools-testing.sh leafletsite                  # webship-js, the step pack, the address, a first feature
bash cmd-tools-testing.sh leafletsite --run            # run the suite in the container
bash cmd-tools-testing.sh leafletsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a site of this plugin it also adds `@webship-js/leaflet-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes an empty users registry, a
wait budget of 10 seconds for the map steps (`minWaitTime.page`: tiles after a zoom), the tags that keep the pack's
assertions that must fail out of a normal run, and the site's address in place of the starter's
`http://localhost:8080`. It places `tests/features/site.feature` when the project has none. Run it again and it adds
what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `leaflet-scenarios` lists them
by area):

```gherkin
Feature: The capitals map
  Scenario: Zoom in, then read a popup
    Given I am on "/"
    And the map should be shown
    When I zoom in on the map
    Then the zoom level of the map should be 5
    When I open the popup of the marker "Paris"
    Then the popup should have the heading "Paris"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `leaflet-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `leaflet-tester` | Set the testing stack up, look at the maps in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never writes a platform name into a step phrase |
| Skill | `leaflet-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the traps found on real maps, and three features that pass on a site with the test app |
| Command | `/leaflet-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `leaflet-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `leaflet-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh leaflet-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh leaflet-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh leaflet-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/leaflet.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

---

Logo: the Leaflet mark from [Simple Icons](https://simpleicons.org) 16.37.0 (CC0 1.0), in the project's brand colour.
