#!/usr/bin/env bash

# Leaflet for the Webship Workspace: make a site of pages with Leaflet maps in containers (the map library at a
# pinned release, served with tiles the site draws itself, never from a public tile server), add the test app of
# the step pack (six capitals with popups and tooltips, GeoJSON shapes, a layers control, a page with two maps),
# run npm on it, and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install leaflet` in core/scripts/plugins/leaflet/functions/, where bootstrap sources it
# after the core's own functions. Everything runs in the project's container (DDEV by default), never on the host:
# the site is the project folder (package.json, serve.mjs, public/), and the web container serves it as a daemon
# with the small server of the step pack. The router sends the project's address to it.
#
# DDEV has no project type for a map site, so the project is recognised by a file (.ddev/config.leaflet.yaml,
# written by the builder), and four names are the ones the core's tools look for:
#   set_leaflet_users          an empty list: the site has no accounts   (cmd-tools-add-users.sh <project> leaflet)
#   add_leaflet_users          says so, and adds nothing                (the same tool)
#   cancel_leaflet_users       says so, and removes nothing             (cmd-tools-cancel-users.sh <project> leaflet)
#   testing_configure_leaflet  the step pack in the testing stack       (cmd-tools-testing.sh <project>)

# The step pack a site is tested with, the release line it is required at, and where the test app comes from: the
# pack's site/ folder, from npm, or from the tarball or folder LEAFLET_STEPS_SOURCE names.
readonly LEAFLET_STEPS_PACKAGE='@webship-js/leaflet-steps';
readonly LEAFLET_STEPS_VERSION='^2.0.0';

# The release of the map library a site is made with (the release the step pack was proven on).
readonly LEAFLET_DEFAULT_RELEASE='1.9.4';

# The port the site's server listens on in the web container.
readonly LEAFLET_PORT='6171';

# The site has no accounts: nobody signs in. The list is empty, so the core's tools find the plugin's list and add
# or remove nothing.
function set_leaflet_users() {
  users=();
}

# Is this folder a site of this plugin? The builder leaves .ddev/config.leaflet.yaml in it.
function leaflet_is_project() {
  [ -f "${1}/.ddev/config.leaflet.yaml" ] ;
}

# Was the test app of the step pack added (--install)? It brings its page with two maps.
function leaflet_is_installed() {
  [ -f "${1}/public/two-maps.html" ] ;
}

# Go to the project a tool was asked about, or say why not.
function leaflet_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! leaflet_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Leaflet project (it has no .ddev/config.leaflet.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# What the container tool is told about the site: the router sends the project's address to the site's server on
# port 6171, which the web container runs as a daemon. The web container is capped at 1 GB (the server needs about
# 50 MB).
function leaflet_write_ddev_config() {
  local project_path="$1" release="$2";
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cat > "${project_path}/.ddev/config.leaflet.yaml" <<YAMLEOF
# A site of pages with Leaflet maps in this project. Written by the Leaflet builder of the workspace; build again
# rather than editing by hand. The web container serves no files of its own: the router sends ports 80 and 443 of
# the project's address to the site's server on port ${LEAFLET_PORT}, which the web container runs as a daemon.
web_extra_exposed_ports:
  - name: app
    container_port: ${LEAFLET_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: app
    command: "bash /var/www/html/.ddev/leaflet-serve.sh"
    directory: /var/www/html
web_environment:
  - LEAFLET_RELEASE=${release}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.leaflet-memory.yaml" <<'YAMLEOF'
# A memory cap, so a site on a shared machine never takes more than its share.
# Written by the Leaflet builder of the workspace.
services:
  web:
    mem_limit: 1g
YAMLEOF
  cat > "${project_path}/.ddev/leaflet-serve.sh" <<SHEOF
#!/usr/bin/env bash
# Serves the site on port ${LEAFLET_PORT} with the small server of the step pack (node:http only; it draws the map
# tiles itself and keeps nothing). Before the map library is installed it stops at once: the builder starts it again
# when the files are in. Written by the Leaflet builder of the workspace.
cd /var/www/html && [ -f node_modules/leaflet/dist/leaflet.js ] && [ -f serve.mjs ] || exit 1
export PORT=${LEAFLET_PORT} HOST=0.0.0.0 ROOT=/var/www/html
exec node serve.mjs
SHEOF
  chmod +x "${project_path}/.ddev/leaflet-serve.sh" ;
}

# A command in the web container, with stdin closed: an open stdin pipe keeps some tools waiting for input when a
# builder runs in the background.
function leaflet_exec() {
  ddev exec "$*" < /dev/null ;
}

# The release of the map library in the project.
function leaflet_release() {
  leaflet_exec "node -p \"require('/var/www/html/node_modules/leaflet/package.json').version\"" 2>/dev/null | tr -d '\r' ;
}

# Start the site's server again.
function leaflet_restart() {
  ddev exec "supervisorctl restart webextradaemons:app >/dev/null 2>&1; true" < /dev/null ;
}

# Wait until the site's server answers on its own port: curl asks again every two seconds until it answers, for up to
# plugin_leaflet_wait seconds (core/config/plugin.leaflet.settings.yml, 240 by default).
function leaflet_wait() {
  local limit="${plugin_leaflet_wait:-240}" ;
  [[ "${limit}" =~ ^[1-9][0-9]*$ ]] || limit=240 ;
  if ddev exec "curl -fsS -o /dev/null --retry ${limit} --retry-delay 2 --retry-all-errors --retry-max-time ${limit} --max-time 10 http://127.0.0.1:${LEAFLET_PORT}/api/health" < /dev/null > /dev/null 2>&1 ; then
    return 0 ;
  fi
  echo "The site did not answer within ${limit} s; the last lines of the web container:" ;
  ddev logs -s web --tail 40 < /dev/null 2>&1 | tail -40 ;
  return 1 ;
}

# The test app of the step pack (its site/ folder) into .webship-test-app/ of the project: from the tarball or folder
# LEAFLET_STEPS_SOURCE names, else from npm at the release line of this plugin (npm runs in the web container).
function leaflet_fetch_test_app() {
  local project_path="$1" dir="$1/.webship-test-app" ;
  rm -rf "${dir}" && mkdir -p "${dir}" || return 1 ;
  if [ -n "${LEAFLET_STEPS_SOURCE:-}" ] && [ -d "${LEAFLET_STEPS_SOURCE}/site" ] ; then
    tar -C "${LEAFLET_STEPS_SOURCE}/site" --exclude=./node_modules --exclude=./app.log --exclude=./app.pid -cf - . | tar -xf - -C "${dir}" || return 1 ;
  elif [ -n "${LEAFLET_STEPS_SOURCE:-}" ] && [ -f "${LEAFLET_STEPS_SOURCE}" ] ; then
    tar -xzf "${LEAFLET_STEPS_SOURCE}" -C "${dir}" --strip-components=2 package/site || return 1 ;
  else
    ddev exec "cd /tmp && rm -f webship-js-leaflet-steps-*.tgz && npm pack --silent '${LEAFLET_STEPS_PACKAGE}@${LEAFLET_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-leaflet-steps-*.tgz -C /var/www/html/.webship-test-app --strip-components=2 package/site && rm -f webship-js-leaflet-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -f "${dir}/public/index.html" ] && [ -f "${dir}/serve.mjs" ] || { echo "The test app of ${LEAFLET_STEPS_PACKAGE} has no public/index.html or serve.mjs." ; return 1 ; } ;
}

# A first page of a site with no pages of the step pack: one named map with one marker and its popup, to build on.
function leaflet_write_starter() {
  local project_path="$1" ;
  rm -rf "${project_path}/public" && mkdir -p "${project_path}/public" || return 1 ;
  cat > "${project_path}/public/index.html" <<'HTMLEOF'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Home</title>
  <!-- The first page of the site, written by the Leaflet builder of the Webship Workspace. Replace it with yours. -->
  <link rel="stylesheet" href="/vendor/leaflet/leaflet.css">
  <style>body { margin: 0; font-family: system-ui, sans-serif; } main { padding: 24px; } #map { height: 480px; }</style>
</head>
<body>
  <main>
    <h1 id="map-title">Our place</h1>
    <div id="map" aria-labelledby="map-title"></div>
  </main>
  <script src="/vendor/leaflet/leaflet.js"></script>
  <script>
    // The tiles come from this site's own server (drawn on request), never from a public tile server.
    var map = L.map('map', { center: [48.8566, 2.3522], zoom: 6, minZoom: 3, maxZoom: 12 });
    L.tileLayer('/tiles/light/{z}/{x}/{y}.svg', { minZoom: 3, maxZoom: 12, attribution: 'Grid tiles drawn by this site' }).addTo(map);
    L.marker([48.8566, 2.3522], { title: 'Head office', alt: 'Head office' }).bindPopup('<h3>Head office</h3><p>Open from 9 to 5.</p>').addTo(map);
  </script>
</body>
</html>
HTMLEOF
}

# Put the site in the project: the test app of the step pack (--install), or its frame (the package and the server)
# with a first page of its own; the map library pinned to the release asked for.
function leaflet_add_app() {
  local project_path="$1" release="$2" install="$3" ;
  leaflet_fetch_test_app "${project_path}" || { echo "The test app could not be fetched from ${LEAFLET_STEPS_PACKAGE}." ; return 1 ; } ;
  rm -rf "${project_path}/public" ;
  cp -a "${project_path}/.webship-test-app/." "${project_path}/" || return 1 ;
  rm -rf "${project_path}/.webship-test-app" ;
  if [ "${install}" != 'yes' ] ; then
    leaflet_write_starter "${project_path}" || return 1 ;
  fi
  python3 - "${project_path}/package.json" "${release}" <<'PYEOF' || return 1
import json, os, sys
path, release = sys.argv[1:3]
pkg = json.load(open(path))
if pkg.get('dependencies', {}).get('leaflet') != release:
    pkg.setdefault('dependencies', {})['leaflet'] = release
    json.dump(pkg, open(path, 'w'), indent=2)
    open(path, 'a').write('\n')
    # The lock file holds the step pack's release: another release resolves afresh.
    lock = os.path.join(os.path.dirname(path), 'package-lock.json')
    if os.path.exists(lock):
        os.remove(lock)
PYEOF
}

# Install the map library and serve the site.
function leaflet_install_and_serve() {
  echo "Installing the site." ;
  leaflet_exec 'cd /var/www/html && npm install --no-audit --no-fund' || { echo "npm could not install the site." ; return 1 ; } ;
  leaflet_restart ;
  leaflet_wait ;
}

# Build a site from nothing: the container, the site with the map library at a pinned release, with --install the
# test app of the step pack, installed and served.
function leaflet_build() {
  trim_project_name ;
  local release="${LEAFLET_VERSION:-${LEAFLET_DEFAULT_RELEASE}}" ;
  if ! [[ "${release}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--leaflet-version takes a release of the map library such as ${LEAFLET_DEFAULT_RELEASE}, not \"${release}\"." ;
    exit 1 ;
  fi
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the site." ;
    exit 1 ;
  fi
  [ "${ADD_USERS}" == 'yes' ] && echo "--add-users: the site has no accounts; nothing is added." ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  leaflet_ddev_locked drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # A generic web server with no database container: the site's own server answers.
  leaflet_ddev_locked ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  leaflet_write_ddev_config "${project_path}" "${release}" || exit 1 ;
  leaflet_ddev_locked ddev_up start -y || exit 1 ;

  leaflet_add_app "${project_path}" "${release}" "${INSTALL}" || exit 1 ;
  leaflet_install_and_serve || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: Leaflet $(leaflet_release), the test app of ${LEAFLET_STEPS_PACKAGE}." ;
  else
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: Leaflet $(leaflet_release), with a first page (add yours in public/)." ;
  fi
  echo "Go to https://${PROJECT_NAME}.ddev.site" ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The site has no accounts: say so, and add nothing.
function add_leaflet_users() {
  echo "The Leaflet site has no accounts: nobody signs in, so there is nothing to add." ;
  return 0 ;
}

# The site has no accounts: say so, and remove nothing.
function cancel_leaflet_users() {
  echo "The Leaflet site has no accounts: nobody signs in, so there is nothing to remove." ;
  return 0 ;
}

# What the site serves (its files with their sizes) and the server's answer: to compare test runs.
function leaflet_files() {
  leaflet_exec "cd /var/www/html && find public node_modules/leaflet/dist -type f -printf '%p %s\n' | sort; curl -fsS http://127.0.0.1:${LEAFLET_PORT}/api/health; echo" ;
}

# What cmd-tools-leaflet-cli.sh does: the first of --npm, --restart, --logs, --files that was asked for; with none of
# them, what the site is.
function leaflet_cli_tool() {
  trim_project_name ;
  leaflet_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    leaflet_ddev_locked ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${NPM}" == '_none_' ] ; then
    # Unquoted on purpose: --npm "ls leaflet" is a command and its arguments.
    leaflet_exec "cd /var/www/html && npm ${NPM}" ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    leaflet_restart ;
    leaflet_wait || exit 1 ;
    echo "Leaflet $(leaflet_release): served again at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s web --tail 100 < /dev/null ;
  elif [ "${FILES}" == 'yes' ] ; then
    leaflet_files || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: Leaflet $(leaflet_release) at https://${PROJECT_NAME}.ddev.site" ;
    echo "" ;
    if leaflet_is_installed . ; then echo "Pages: the test app of ${LEAFLET_STEPS_PACKAGE}" ; else echo "Pages: a first page (add yours in public/)" ; fi
    echo "Tiles: drawn by the site's own server (/tiles/<light|dark>/<z>/<x>/<y>.svg)" ;
    echo "Answering: $(ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${LEAFLET_PORT}/api/health" < /dev/null > /dev/null 2>&1 && echo 'yes' || echo 'no: serve it again with --restart')" ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a Leaflet project. The core's testing_configure calls this in the project
# folder once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of
# this plugin it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives
# cucumber.js the tags that keep the pack's assertions that must fail out of a normal run, an empty users registry
# (the site has no accounts), the wait budget of the map steps (minWaitTime.page, 10 seconds: tiles after a zoom) and
# the address of the site, and writes a first feature when the project has none of its own. Every part is skipped
# when it is already there, so a second run adds what the first missed and never resets a suite. The site's
# package.json is a CommonJS package (its server is serve.mjs), so the cucumber.js of the scaffold loads as it is.
function testing_configure_leaflet() {
  local project_path="$1";
  leaflet_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Leaflet: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Leaflet step pack (${LEAFLET_STEPS_PACKAGE} ${LEAFLET_STEPS_VERSION}).";
  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${LEAFLET_STEPS_PACKAGE}" "${LEAFLET_STEPS_VERSION}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, os, re, sys

project, pack, version, address = sys.argv[1:5]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=2) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src
name = os.path.basename(cucumber_file)

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  %s: the step definitions of %s' % (name, pack))

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  %s: the tags that keep the assertions that must fail out of a normal run' % name)

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    src = src[:world.end()] + '\n' + pad + '// The site has no accounts: nobody signs in.\n' + pad + 'users: {},' + src[world.end():]
    print('  %s: an empty users registry (the site has no accounts)' % name)

# The wait budget of the map steps: a page: value of the scaffold's minWaitTime becomes 10 seconds, once.
if 'minWaitTime' in src and 'map steps' not in src:
    changed = re.sub(r"^([ \t]*)page:[ \t]*\d+,", lambda m: m.group(1) + "page: 10000, // the wait budget of the map steps (tiles after a zoom)", src, count=1, flags=re.M)
    if changed != src:
        src = changed
        print('  %s: a wait budget of 10 seconds for the map steps (minWaitTime.page)' % name)
elif 'minWaitTime' not in src:
    world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
    src = src[:world.end()] + '\n' + pad + 'minWaitTime: { page: 10000 }, // the wait budget of the map steps (tiles after a zoom)' + src[world.end():]
    print('  %s: a wait budget of 10 seconds for the map steps (minWaitTime.page)' % name)

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  %s: the address of the site (%s)' % (name, address))

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/leaflet/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the map, its zoom, a popup and the layers control" ;
  fi
  if ! leaflet_is_installed "${project_path}" ; then
    echo "  the site was built without --install: it has none of the step pack's pages, and site.feature needs them" ;
  fi
}

# One ddev config, start, restart or delete at a time on this machine: each one can recreate DDEV's shared router, and two at
# once can leave it removed, taking every *.ddev.site address down. The lock is the one the dashboard and the core's
# ddev wrapper hold (WORKSPACE_DDEV_LOCK names another file); a caller that holds it already says so with
# DDEV_ROUTER_LOCK_HELD, and then it is not taken again. The wait for it is plugin_leaflet_lock_wait seconds
# (core/config/plugin.leaflet.settings.yml, 1800 by default). With no flock on the machine the command runs as before.
function leaflet_ddev_locked() {
  local lock="${WORKSPACE_DDEV_LOCK:-${WORKSPACE_ROOT}/.ddev-router.lock}" wait="${plugin_leaflet_lock_wait:-1800}" fd rc ;
  [[ "${wait}" =~ ^[0-9]+$ ]] || wait=1800 ;
  if [ -n "${DDEV_ROUTER_LOCK_HELD:-}" ] || ! command -v flock > /dev/null 2>&1 || ! { exec {fd}>> "${lock}" ; } 2> /dev/null ; then
    "$@" ;
    return $? ;
  fi
  if ! flock -x -n "${fd}" ; then
    echo "Waiting for another ddev config or start on this machine to finish (${lock})." ;
    if ! flock -x -w "${wait}" "${fd}" ; then
      exec {fd}>&- ;
      echo "The ddev lock ${lock} was not free after ${wait} s." ;
      return 1 ;
    fi
  fi
  ( exec {fd}>&- ; export DDEV_ROUTER_LOCK_HELD=1 ; "$@" ) ;
  rc=$? ;
  exec {fd}>&- ;
  return ${rc} ;
}
