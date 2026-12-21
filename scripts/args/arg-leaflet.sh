#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Add the test app of the step pack: six capitals with popups and tooltips, mountain ranges and rivers as GeoJSON, a layers control, and a page with two maps. Without it a first page with one map, to add your own pages to.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Accepted for the Build menu: the site has no accounts, so nothing is added.')
parser.add_argument('-v', '--leaflet-version',
                    default="",
                    help='The release of the map library, 1.9.4 (the current one) by default. Example: --leaflet-version 1.9.4')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
ARGEOF
