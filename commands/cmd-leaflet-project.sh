#!/usr/bin/env bash

# workspace-name: Leaflet (pages with maps, with the test app)

# Installed by the Leaflet plugin (plugins.sh --install leaflet); __WORKSPACE__ is the workspace it was installed into.
#
# Build a site of pages with Leaflet maps in containers: the map library at a pinned release, in a generic project
# at https://<name>.ddev.site, served by the small server of the step pack with tiles it draws itself (no public
# tile server). With --install the test app of the step pack (six capitals with popups and tooltips, GeoJSON shapes,
# a layers control, a page with two maps); without it a first page with one map to build on. No accounts.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="leaflet";
distribution_title="Leaflet";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build a site of pages with ${distribution_title} maps in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/leaflet/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/leaflet/args/arg-leaflet.sh || exit 1 ;

shift $#;

leaflet_build ;
