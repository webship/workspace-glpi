#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site with the system\'s own command-line installer and add the test data of the step pack: the group Service Desk, the ticket categories Hardware and Software, the location Head office, two made-up computers, a ticket and an FAQ article; the installer\'s own accounts are turned off. Without it the release as it comes, its web installer waiting.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, make the default accounts administrator, technician and requester (each its profile, the workspace\'s shared password). What the test scenarios log in as.')
parser.add_argument('-v', '--glpi-version',
                    default="",
                    help='The release, 12.0.3 (the one the step pack is proven on) by default. Example: --glpi-version 12.0.3')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the login page in a browser when the site is ready.')
ARGEOF
