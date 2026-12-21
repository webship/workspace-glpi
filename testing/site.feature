Feature: The service desk answers, its accounts log in, and each profile reaches its pages
  As the owner of the service desk site
  I want the login, the tickets and each default account in its profile to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-glpi-console.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the test data of the step pack: the made-up computers, ticket and article).

  @critical @js-off
  Scenario: A visitor is asked to log in
    When I open the "Tickets" page
    Then the page should show the error "Your session has expired"
    And I should not be logged in

  Scenario: An account logs in and out again
    Given I am logged in as the "technician" user
    Then I should be logged in as "technician"
    When I log out
    Then I should see the login form

  @js-off
  Scenario: A wrong password is refused
    When I log in with the login "technician" and the password "Not-the-password-1"
    Then the page should show the error "Incorrect username or password"

  Scenario: The ticket of the requester is assigned and linked to the laptop
    Given I am logged in as the "technician" user
    When I open the record of the ticket "The laptop does not start"
    Then the ticket status should be "Processing (assigned)"
    And the "Assigned to" field should read "Technician Tom"
    And the ticket should list the item "LAPTOP-0042"

  Scenario Outline: Each default account logs in with its profile
    Given I am logged in as the "<account>" user
    Then I should be logged in as "<account>"
    And my profile should be "<profile>"

    Examples:
      | account       | profile      |
      | administrator | Super-Admin  |
      | technician    | Technician   |
      | requester     | Self-Service |

  Scenario: The administrator gets the administration, a requester does not
    Given I am logged in as the "administrator" user
    When I open the "Home" page
    Then the navigation should offer "Administration"
    Given I am logged in as the "requester" user
    Then I should be on the simplified interface
    And the navigation should not offer "Administration"

  @js-off
  Scenario: The requester may not open the computers
    Given I am logged in as the "requester" user
    When I open the "Computers" page
    Then I should be refused access to the page
