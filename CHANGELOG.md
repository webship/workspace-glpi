# Changelog

## 1.0.0 (2026-12-21)

- First release: the GLPI builder (`cmd-glpi-project.sh`, the release 12.0.3 from its release archive in a DDEV
  project of type php whose web server sends every address to `public/index.php`, installed with the system's own
  command-line installer, with the test data of `@webship-js/glpi-steps` and the default accounts), the console tool
  (`cmd-tools-glpi-console.sh`), the four user functions the core calls, the testing hook that wires the step pack in,
  and the AI items: the agents `glpi-site-builder` and `glpi-tester`, the skill `glpi-scenarios`, the command
  `/glpi-test` and two prompts.
