---
name: glpi-scenarios
description: Write webship-js scenarios for a service desk site of GLPI in the Webship Workspace from phrases that exist — the service desk step pack's steps by area (the login and its refusal, the profiles and their interfaces, the main menu and refused pages, record and help desk forms, tickets and their timeline with follow-ups, tasks, solutions and approval, computers linked to tickets, users and groups, lists searched and read by their column headers, the knowledge base and the FAQ, the help desk of a requester), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the test data and the default accounts. Use when writing or fixing a scenario for a service desk site, choosing a step for a page or a ticket's journey, or turning a manual check of a profile into a feature.
---

# glpi-scenarios

Scenarios for a service desk site built with the GLPI plugin (`bash cmd-glpi-project.sh <site> --install
--add-users`, the release with the test data of the step pack) in a container-based workspace (DDEV by default),
tested with webship-js and `@webship-js/glpi-steps` once `bash cmd-tools-testing.sh <site>` set the project up.
Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## The accounts

Log in by a handle of the users registry in `cucumber.js`: `administrator` (Super-Admin), `technician` (Technician,
in the group Service Desk) and `requester` (Self-Service). Never write a password; never create or delete an account
in a suite.

## The session and access

```gherkin
Given I am logged in as the "technician" user
When I log in with the login "technician" and the password "Not-the-password-1"
Then the page should show the error "Incorrect username or password"
Then I should be logged in as "technician"
Then I should not be logged in
Then my profile should be "Technician"
Then I should be on the simplified interface
Then I should see the login form
When I log out
When I open the "Computers" page
Then I should be refused access to the page
Then the navigation should offer "Assets"
Then the navigation should not offer "Administration"
```

## Forms and records

```gherkin
When I open the "New computer" page
When I put "Webship test PC" in the "Name" field
When I enter in the form:
  | Type     | Desktop     |
  | Location | Head office |
When I press "Add" in the form
Then the page should show the message "Item successfully added"
Then the page should show the record "Webship test PC"
Then the "Type" field should read "Desktop"
When I open the "Users" tab of the record
Then the "Users" tab should list "Technician Tom"
```

## Tickets

```gherkin
When I open the record of the ticket "The laptop does not start"
When I add the followup "I am on my way."
When I add the private followup "The cable is loose."
When I add the task "Order a new cable."
When I add the solution "The cable is replaced."
Then the timeline should show the solution "The cable is replaced."
Then the timeline should not show the followup "The cable is loose."
Then the ticket status should be "Solved"
When I approve the solution
When I refuse the solution with "It still does not start."
When I link the computer "LAPTOP-0042" to the ticket
Then the ticket should list the item "LAPTOP-0042"
When I delete the record of the ticket "Webship test printer" for good
```

## Lists

```gherkin
When I open the "Computers" page
When I look up "0042" in the list
Then the list should show the row "LAPTOP-0042"
Then the list should show a row with:
  | Name          | LAPTOP-0042  |
  | Serial number | EX-0042-2026 |
Then the list should show 1 row
Then the list should show no rows
When I open the row "DESKTOP-0007"
When I open the record of the computer "LAPTOP-0042"
When I open the record of the group "Service Desk"
When I open the record of the user "technician"
```

## The knowledge base and the help desk

```gherkin
When I open the "Knowledge base" page
When I search the articles for "password"
Then the articles list should offer "How to reset your password"
When I open the article "How to reset your password"
Then the article should say "Forgotten password?"
When I write the article "Webship test article" saying "Restart the router first."
When I delete the article
When I search the help desk for "password"
Then the help desk search should offer "How to reset your password"
When I open the help desk form "Report an issue"
```

## Traps found on a real site

- A list remembers its last search for the account: the page steps open the lists with their default search, and a
  search replaces every filter of the list, so a solved ticket is found too.
- Drop-down lists ask the site for their options as they are typed into: name the option as the list shows it, a person
  by "Last First" ("Technician Tom"), a computer by its name, a category without its "»".
- A technician may not change the actors of a ticket once it is made: create a ticket and assign it as the
  administrator, then answer it as the technician.
- A private follow-up is hidden from the requester only.
- The site asks for the password again before some pages of the administration: the page steps give the password of
  the account of the scenario.
- A record goes to the trash before it is deleted for good, with a browser confirmation; a group has no trash.
- Name what a scenario makes "Webship test …" and delete it for good at its end: a stopped run otherwise leaves a
  record that changes the counts (`cmd-tools-glpi-console.sh <site> --tidy` removes those).

## Examples

Three features that pass on a site built with `--install --add-users`: `examples/session.feature`,
`examples/tickets.feature` and `examples/helpdesk.feature`.

Copy them into `tests/features/` of the project and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For a service desk.** Start with `ch10-authentication-authorization.md` (logins, refusals and what each profile
  may do), `ch06-form-testing-recipes.md` (the fields and buttons of a form) and `ch07-waiting-dynamic-content.md`
  (waiting on the site's own signals, never on the clock).
