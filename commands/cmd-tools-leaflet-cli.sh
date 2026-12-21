#!/usr/bin/env bash

# Installed by the Leaflet plugin (plugins.sh --install leaflet); __WORKSPACE__ is the workspace it was installed into.
#
# The tools of a Leaflet site of this workspace, in its container: what the site is, npm in its folder, a restart of
# its server, the log, and the files it serves.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="leaflet";

ARGPARSE_DESCRIPTION="The tools of a Leaflet site of __WORKSPACE__: status, npm, a restart, the log, the files it serves"
source ${WORKSPACE_SCRIPTS}/plugins/leaflet/args/arg-leaflet-cli.sh || exit 1 ;

shift $#;

leaflet_cli_tool ;
