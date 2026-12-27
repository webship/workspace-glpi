# @webship.co/workspace-glpi

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-glpi) · [GitHub](https://github.com/webship/workspace-glpi) · [Issues](https://github.com/webship/workspace-glpi/issues) · [Releases](https://github.com/webship/workspace-glpi/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

GLPI for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real service
desk and asset manager site, in containers (the release archive installed with the system's own command-line
installer, and the test data of the step pack: a group, ticket categories, two made-up computers, a ticket and an FAQ
article), a tool that runs the system's console in the site's container, the default accounts in their profiles, the
[service desk step pack](https://github.com/webship/glpi-steps) wired into the workspace's testing setup, and its AI
items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a service desk site is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file of
its own (`.ddev/config.glpi.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
workspace's other PHP plugins do: the system's code in the web container.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-glpi --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate glpi --with-needs                        # plugins.glpi in settings.yml
bash core/scripts/plugins.sh --install glpi                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure glpi                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require glpi --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove glpi` then takes the package out of the
dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-glpi-project.sh`, `cmd-tools-glpi-console.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `glpi-site-builder`, `glpi-tester` | `ai-agents/` |
| The skill `glpi-scenarios` | `ai-skills/` |
| The command `/glpi-test` | `ai-commands/` |
| The prompts `glpi-build-and-test`, `glpi-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate glpi --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install glpi
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
curl (which fetches the release archive), PHP, npm (which fetches the test data tool from the step pack's package) and
the database are the containers'. The plugin asks for no command of its own on the machine. Its sites run on DDEV, the
workspace's default runtime; the builder does not offer the other runtimes of the workspace yet.

A site is light: a web and a database container, each capped at 1 GB, about 500 MB of memory in use, on the images the
workspace's PHP projects share; the installed site is about 400 MB.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-glpi-project.sh` | The builder, in the Build list as **GLPI (a service desk and asset manager, with the test data)**, installed into every sites folder |
| `commands/cmd-tools-glpi-console.sh` | The console and the run of a site: what the site is, a console command, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-glpi.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_glpi_users`, `add_glpi_users`, `cancel_glpi_users`, `testing_configure_glpi`) |
| `scripts/args/arg-glpi.sh`, `arg-glpi-console.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/glpi-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/glpi-tester.md` | The agent that writes and runs scenarios with the service desk step pack |
| `ai/skills/glpi-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/glpi-test.md` | The slash command `/glpi-test <site>`: set up, match every step, run, report |
| `ai/prompts/glpi-build-and-test.md`, `glpi-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about GLPI here |
| `features/glpi.feature` | Scenarios for the dashboard's own browser suite |

The test data tool itself (`site/tools/webship-test-setup.php` of `@webship-js/glpi-steps`) is not copied here: the
builder takes it from the step pack's package at the release line it pins (`^2.0.0`), so the site the workspace builds
is the one the pack's CI proves. `GLPI_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there
instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from the reference

GLPI is a PHP application with its own entry point. The plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | GLPI |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=php --docroot=public`, PHP 8.3, MariaDB 10.11, nginx sending every address to `public/index.php` (its pages under `/front/` are routes, not files) |
| Recognised by | The DDEV project type | The file `.ddev/config.glpi.yaml` (the type php is no system's own): the release, whether the test data is in, and the plugin's claim on the project |
| Getting the code | `wp core download` | The release archive from the system's GitHub releases, fetched and unpacked in the web container |
| Install | `wp core install` | `--install`: the system's own installer (`php bin/console db:install`, in British English), then the test data of the step pack (group, accounts, categories, location, computers, ticket, article); the installer's own accounts are turned off |
| Accounts | WP-CLI | The step pack's test data tool (`php webship-test-setup.php users`) in the web container, the password in a file only its owner reads (never on a command line) |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`glpi`) |

No public domain and no account anywhere: the site answers at `https://<name>.ddev.site` through the container tool's
router, sends no mail, and its usage statistics stay off. GLPI is under the GPL-3.0 licence.

## Users and profiles

The accounts the plugin makes, the ones a scenario logs in as.

| User | Profile | What they can do |
| --- | --- | --- |
| `administrator` | Super-Admin | Everything |
| `technician` | Technician, in the group "Service Desk" | Tickets, assets and the knowledge base; no administration |
| `requester` | Self-Service | The simplified interface: their own tickets, the FAQ, the help desk forms |

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-glpi-project.sh glpisite --install --add-users                             # the release 12.0.3
bash cmd-glpi-project.sh glpisite --glpi-version 12.0.3 --install --add-users       # a release of its archives
bash cmd-glpi-project.sh glpibare                                                   # the release as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The system's own installer and the test data of the step pack: the group Service Desk, the ticket categories Hardware and Software, the location Head office, the computers LAPTOP-0042 and DESKTOP-0007, the ticket "The laptop does not start" (from the requester, assigned to the technician, linked to the laptop) and the FAQ article "How to reset your password"; the installer's own accounts turned off. Without it the release as it comes, its web installer waiting |
| `--add-users` | With `--install`: the accounts technician and requester enabled in their profiles (without it only administrator logs in) |
| `--glpi-version <X.Y.Z>` | The release, `12.0.3` (the one the step pack is proven on) by default |
| `--launch` | Open the login page when the site is ready |

The site answers at `https://glpisite.ddev.site`. A project of the same name is deleted first, with its database. A
build takes a few minutes (the archive, about 115 MB, then the installer).

`ddev config`, `ddev start` and the delete before a build run one at a time on the machine: the builder and its tool
hold the lock the dashboard and the core's ddev wrapper hold (`.ddev-router.lock` in the workspace folder;
`WORKSPACE_DDEV_LOCK` names another file), so two builds never recreate DDEV's router at once. `lock_wait` in
`core/config/plugin.glpi.settings.yml` (optional) is how many seconds it waits for the lock, 1800 by default.

### Work on a site

```bash
bash cmd-tools-glpi-console.sh glpisite                                  # release, address, accounts
bash cmd-tools-glpi-console.sh glpisite --run "system:status"       # a console command in the web container
bash cmd-tools-glpi-console.sh glpisite --run "cache:clear"
bash cmd-tools-glpi-console.sh glpisite --logs                           # the end of the site's PHP error log
bash cmd-tools-glpi-console.sh glpisite --counts                         # the users, computers, tickets, articles … it holds
bash cmd-tools-glpi-console.sh glpisite --tidy                           # remove what a stopped test run left ("Webship test …")
bash cmd-tools-glpi-console.sh glpisite --add-users                      # the default accounts again
bash cmd-tools-glpi-console.sh glpisite --cancel-users                   # disable technician and requester (administrator stays)
```

### The default accounts

| Account | Profile | Handle in the tests |
| --- | --- | --- |
| `administrator` | Super-Admin | `administrator` |
| `technician` | Technician | `technician` |
| `requester` | Self-Service | `requester` |

Each account has the password of the workspace's other default lists and logs in with its login; its address is
`<login>@example.com`. They are written by the step pack's test data tool, run in the web container; the password goes
in a file only its owner reads, which is deleted right after (never on a command line). **Cancel** disables technician
and requester (the site keeps their records, and administrator, which runs the site, stays). They are for local sites
and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh glpisite glpi       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh glpisite glpi
```

A site built without `--install` has not the test data: the tools say so and change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh glpisite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh glpisite --run            # run the suite in the container
bash cmd-tools-testing.sh glpisite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a service desk site it also adds `@webship-js/glpi-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the browser messages the
site's error statuses cause (401, 403, 404), the users registry (the handles above, overridable with
`WEBSHIP_USER_<HANDLE>_USERNAME` and `_PASSWORD`), the wait lengths of the pack's steps, the tags that keep the pack's
assertions that must fail out of a normal run, and the site's address in place of the starter's
`http://localhost:8080`. It places `tests/features/site.feature` when the project has none, and makes sure the default
accounts are in a site with the test data. Run it again and it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `glpi-scenarios` lists them by
area):

```gherkin
Feature: The ticket of the requester
  Scenario: The ticket is assigned and linked to the laptop
    Given I am logged in as the "technician" user
    When I open the record of the ticket "The laptop does not start"
    Then the ticket status should be "Processing (assigned)"
    And the ticket should list the item "LAPTOP-0042"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places it in
the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `glpi-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `glpi-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `glpi-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the test data and the default accounts |
| Command | `/glpi-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `glpi-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `glpi-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command into
Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh glpi-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh glpi-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh glpi-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's **New
screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from the folder
it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout are
Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says in words
what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/glpi.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
