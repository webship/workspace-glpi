/**
 * GLPI for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the console tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/glpi/ (with the first feature of a site), and its
 * AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the
 * command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the
 * Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other.
 * What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A site is a DDEV project of type php: the plugin claims it with .ddev/config.glpi.yaml, and the
 * core's tools call its functions under glpi.
 */
export const PLATFORM = 'glpi';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-glpi-project.sh', 'cmd-tools-glpi-console.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['glpi-site-builder', 'glpi-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['glpi-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['glpi-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['glpi-build-and-test', 'glpi-scenarios-for-an-area'];

/** What the assistant is told about GLPI in this workspace. */
export function assistantContext(): string {
  return [
    'GLPI (a plugin, @webship.co/workspace-glpi): a service desk and asset manager site is built with',
    '`bash cmd-glpi-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the release archive (12.0.3 by default, with `--glpi-version`) installed with the system\'s own command-line installer,',
    'in a DDEV project of type php served by nginx (PHP 8.3, MariaDB 10.11, each container capped at 1 GB) at https://<name>.ddev.site.',
    '`--install` adds the test data of the step pack @webship-js/glpi-steps: the group Service Desk, the ticket categories Hardware and Software,',
    'the computers LAPTOP-0042 and DESKTOP-0007, the ticket "The laptop does not start" and an FAQ article; the installer\'s own accounts are turned off;',
    '`--add-users` makes the accounts administrator (Super-Admin), technician (Technician) and requester (Self-Service), with the workspace\'s shared password.',
    '`bash cmd-tools-glpi-console.sh <name>` says what the site is; `--run "<command>"` runs the system\'s console in the web container,',
    '`--logs` shows its log, `--counts` says what the site holds, `--tidy` removes what a stopped test run left, `--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the service desk step pack; `--run` runs the suite.',
    `For service desk work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source release: never a paid service, the marketplace or a sign-in to any service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
