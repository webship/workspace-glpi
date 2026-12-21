#!/usr/bin/env bash

# workspace-name: GLPI (a service desk and asset manager, with the test data)

# Installed by the GLPI plugin (plugins.sh --install glpi); __WORKSPACE__ is the workspace it was installed into.
#
# Build a service desk site in containers: the release archive of GLPI, in a project of type php served by nginx at
# https://<name>.ddev.site. With --install its own command-line installer and the test data of the step pack (a group,
# two made-up computers, a ticket and an FAQ article); with --add-users its default accounts administrator, technician
# and requester in their profiles.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="glpi";
distribution_title="GLPI";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a GLPI site in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/glpi/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/glpi/args/arg-glpi.sh || exit 1 ;

shift $#;

glpi_build ;
