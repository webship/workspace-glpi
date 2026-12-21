#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The service desk site in this workspace.')
parser.add_argument('-r', '--run',
                    default="_none_",
                    help='A console command and its arguments, run in the web container (about, glpi:system:status, cache:clear ...). Example: --run "glpi:system:status"')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the site\'s own PHP error log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the users, groups, computers, tickets, follow-ups, solutions, articles ...), to compare test runs.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove the records a stopped test run left behind (those named "Webship test ...").')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts administrator, technician and requester again (their passwords, profiles and group back, enabled).')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Disable the default accounts technician and requester (administrator stays: it runs the site).')
ARGEOF
