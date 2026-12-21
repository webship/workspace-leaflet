import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-leaflet.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. An app of
 * this plugin has the builder's .ddev/config.leaflet.yaml; `installed` says whether it was built with --install (the
 * test app's pages).
 */
function project(kind: 'leaflet' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'leaflet-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'leaflet') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.leaflet.yaml'), 'web_environment:\n  - LEAFLET_RELEASE=1.9.4\n');
    if (installed) {
      fs.mkdirSync(path.join(dir, 'public'), { recursive: true });
      fs.writeFileSync(path.join(dir, 'public', 'two-maps.html'), '');
    }
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'leaflet');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines. */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  if [ ! -t 0 ] ; then cat > /dev/null ; fi ;',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the app has no accounts: the list is empty, and the core\'s tools add and remove nothing, under both names', () => {
  const p = project('leaflet');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  const list = bash('users=(x) ; set_leaflet_users ; echo "${#users[@]}"', env);
  assert.strictEqual(list.status, 0, list.stderr);
  assert.strictEqual(list.stdout.trim(), '0', 'the list is empty');
  // The core's add tool turns the dash into an underscore; its cancel tool keeps the name as given (webship/workspace#1154).
  const add = bash('distribution_name=leaflet ; fn="${distribution_name//-/_}" ; set_${fn}_users ; add_${fn}_users', env);
  assert.strictEqual(add.status, 0, add.stderr);
  assert.match(add.stdout, /has no accounts: nobody signs in, so there is nothing to add/);
  for (const fn of ['cancel_${distribution_name}_users', 'cancel_${distribution_name//-/_}_users']) {
    const cancel = bash(`distribution_name=leaflet ; declare -f ${fn} > /dev/null && ${fn}`, env);
    assert.strictEqual(cancel.status, 0, `${fn}: ${cancel.stderr}`);
    assert.match(cancel.stdout, /nothing to remove/, fn);
  }
  const none = bash('users=(x) ; set_leaflet_users ; echo "${#users[@]}" ; add_leaflet_users', env);
  assert.strictEqual(none.status, 0, none.stderr);
  assert.match(none.stdout, /^0\n.*nothing to add/);
  assert.ok(!fs.existsSync(log), 'nothing ran in the container');
});

test('the builder refuses a release that is not one and a bad name, before it changes anything', () => {
  const p = project('leaflet');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const tag = bash(`${fn} leaflet_build`, { ...env, PROJECT_NAME: 'site2', LEAFLET_VERSION: 'latest' });
  assert.notStrictEqual(tag.status, 0);
  assert.match(tag.stdout, /takes a release of the map library such as 1\.9\.4/);
  const name = bash(`${fn} leaflet_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [tag, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the serve script serves the site with the pack\'s server, and parses', () => {
  const p = project('leaflet');
  const r = bash(`leaflet_write_ddev_config "${p.dir}" 1.9.4`);
  assert.strictEqual(r.status, 0, r.stderr);
  const serve = fs.readFileSync(path.join(p.dir, '.ddev', 'leaflet-serve.sh'), 'utf8');
  assert.match(serve, /export PORT=6171 HOST=0\.0\.0\.0 ROOT=\/var\/www\/html\nexec node serve\.mjs/);
  const r2 = spawnSync('bash', ['-n', path.join(p.dir, '.ddev', 'leaflet-serve.sh')], { encoding: 'utf8' });
  assert.strictEqual(r2.status, 0, r2.stderr);
  assert.match(fs.readFileSync(path.join(p.dir, '.ddev', 'config.leaflet.yaml'), 'utf8'), /LEAFLET_RELEASE=1\.9\.4/);
});

test('without --install the site gets a first page of its own, with a named map and tiles of its own', () => {
  const p = project('leaflet', false);
  const r = bash(`leaflet_write_starter "${p.dir}"`);
  assert.strictEqual(r.status, 0, r.stderr);
  const page = fs.readFileSync(path.join(p.dir, 'public', 'index.html'), 'utf8');
  assert.match(page, /<div id="map" aria-labelledby="map-title"><\/div>/);
  assert.match(page, /L\.tileLayer\('\/tiles\/light\/\{z\}\/\{x\}\/\{y\}\.svg'/, 'tiles from the site itself');
  assert.match(page, /title: 'Head office', alt: 'Head office'/, 'a named marker');
});

test('the testing hook adds the pack, the tags, an empty users registry and the address, once', () => {
  const p = project('leaflet');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_leaflet "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/leaflet-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/leaflet-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/, 'the assertions that must fail are left out');
  assert.match(cucumber, /users: \{\},/, 'an empty users registry');
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the site');
  assert.match(cucumber, /minWaitTime: \{ page: 10000 \}/, 'the wait budget of the map steps');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /the map should be shown/, 'a first feature');
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_leaflet "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('an app built without --install: the hook says its first feature needs the test app', () => {
  const p = project('leaflet', false);
  const r = bash(`testing_configure_leaflet "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.match(r.stdout, /built without --install/);
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_leaflet "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
