/**
 * Leaflet for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/leaflet/ (with the first feature of an app),
 * and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills,
 * the command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in
 * the Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any
 * other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A Leaflet site is a DDEV project of type generic: the plugin claims it with
 * .ddev/config.leaflet.yaml, and the core's tools call its functions under leaflet.
 */
export const PLATFORM = 'leaflet';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-leaflet-project.sh', 'cmd-tools-leaflet-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['leaflet-site-builder', 'leaflet-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['leaflet-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['leaflet-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['leaflet-build-and-test', 'leaflet-scenarios-for-an-area'];

/** What the assistant is told about Leaflet in this workspace. */
export function assistantContext(): string {
  return [
    'Leaflet (a plugin, @webship.co/workspace-leaflet): a site of pages with maps is built with',
    '`bash cmd-leaflet-project.sh <name> --install` from a sites folder (dev, test, sandboxes, demos):',
    'the map library (release 1.9.4 by default, with `--leaflet-version`) and the small server of the step pack, which draws the map tiles itself,',
    'in a DDEV project of type generic (the web container capped at 1 GB), served at https://<name>.ddev.site.',
    '`--install` adds the test app of the step pack @webship-js/leaflet-steps (six capitals with popups and tooltips,',
    'mountain ranges and rivers as GeoJSON, a layers control, and a page with two maps); without it the site has a first page with one map.',
    'The site has no accounts: nobody signs in, and --add-users adds nothing.',
    '`bash cmd-tools-leaflet-cli.sh <name>` says what the site is; `--npm <args>` runs npm in its folder of the web container,',
    '`--restart` starts its server again, `--logs` shows its log, `--files` lists what it serves.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Leaflet step pack; `--run` runs the suite.',
    `For Leaflet work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Tiles come from the site itself: never a public tile server in tests, a paid map service or a sign-in to any vendor.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
