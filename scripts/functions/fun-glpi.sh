#!/usr/bin/env bash

# GLPI for the Webship Workspace: build a service desk and asset manager site of the open-source system from its release
# archive, installed with its own command-line installer, with the test data of the step pack (a group, ticket
# categories, a location, two made-up computers, a ticket and an FAQ article), run its console in its container, and
# wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install glpi` in core/scripts/plugins/glpi/functions/, where bootstrap sources it after the
# core's own functions. Everything runs in containers (DDEV by default: `ddev exec php bin/console …`), never on the
# host. Only the open-source release: no paid service, no marketplace, no sign-in to any service.
#
# A site is a project of the DDEV type php (nginx, PHP 8.3, MariaDB 10.11) whose web server sends every address to
# public/index.php. That type is no system's own: the plugin claims the project with a file of its own
# (.ddev/config.glpi.yaml, written by the builder: the release and whether the test data is in), and four names are
# the ones the core's tools look for:
#   set_glpi_users          the default accounts                     (cmd-tools-add-users.sh <project> glpi)
#   add_glpi_users          make them in the site, in their profiles (the same tool, and --add-users of the builder)
#   cancel_glpi_users       disable them again                       (cmd-tools-cancel-users.sh <project> glpi)
#   testing_configure_glpi  the step pack in the testing stack       (cmd-tools-testing.sh <project>)

# The step pack a site is tested with, and the release line it is required at. The test data tool the builder uses
# ships in that package (its site/ folder): the builder takes it from the release line below, or from the package
# tarball or folder GLPI_STEPS_SOURCE names.
readonly GLPI_STEPS_PACKAGE='@webship-js/glpi-steps';
readonly GLPI_STEPS_VERSION='^2.0.0';

# The release the builder installs when none is asked for, the one the step pack is proven on.
readonly GLPI_DEFAULT_VERSION='12.0.3';

# The default accounts, the ones a scenario logs in as, each with its profile: administrator (Super-Admin),
# technician (Technician, in the group "Service Desk"), requester (Self-Service: the simplified interface). Accounts
# are configuration: a test suite never creates or deletes one. The site logs in with the login (the name).
function set_glpi_users() {
  users=(administrator technician requester);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Super-Admin';
  user_technician_role='Technician';
  user_requester_role='Self-Service';
}

# Is this folder a site of this plugin? The builder leaves .ddev/config.glpi.yaml in it.
function glpi_is_project() {
  [ -f "$1/.ddev/config.glpi.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function glpi_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! glpi_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a site of this plugin (it has no .ddev/config.glpi.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site installed with the test data of the step pack (built with --install)?
function glpi_is_installed() {
  grep -q '^  - GLPI_TEST_DATA=true$' "${1:-.}/.ddev/config.glpi.yaml" 2>/dev/null ;
}

# The plugin's claim on the project, and what the web container is told: the release and whether the test data is in.
# Also a memory cap for the web and database containers.
function glpi_write_ddev_config() {
  local project_path="$1" version="$2" install="$3" ;
  cat > "${project_path}/.ddev/config.glpi.yaml" <<YAMLEOF
# The claim of the workspace's GLPI plugin on this project (a service desk site from its release archive). Written by
# the builder of the workspace; build again rather than editing by hand.
web_environment:
  - GLPI_VERSION=${version}
  - GLPI_TEST_DATA=${install}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.glpi-memory.yaml" <<YAMLEOF
# The memory cap of the containers of this site (written by the builder of the workspace).
services:
  web:
    mem_limit: 1g
  db:
    mem_limit: 1g
YAMLEOF
  mkdir -p "${project_path}/.ddev/php" ;
  cat > "${project_path}/.ddev/php/glpi.ini" <<'INIEOF'
; The settings the system's own checks ask for (written by the builder of the workspace).
session.cookie_httponly = on
session.cookie_secure = on
session.cookie_samesite = Lax
memory_limit = 512M
INIEOF
}

# Every address to public/index.php, the system's one entry point (its pages under /front/*.php are routes, not
# files): DDEV's web server config, taken over (no "#ddev-generated" line) and written whole, before the first start,
# so it is the same on every DDEV version.
function glpi_write_nginx_config() {
  mkdir -p "$1/.ddev/nginx_full" || return 1 ;
  cat > "$1/.ddev/nginx_full/nginx-site.conf" <<'NGINX'
# The web server config of the GLPI site, taken over from DDEV (no generated-file line, so DDEV keeps it as it is).
# Every address goes to public/index.php, the application's one entry point: its pages under /front/*.php are routes,
# not files.
server {
    listen 80 default_server;
    listen 443 ssl default_server;
    root /var/www/html/public;
    ssl_certificate /etc/ssl/certs/master.crt;
    ssl_certificate_key /etc/ssl/certs/master.key;
    include /etc/nginx/monitoring.conf;
    index index.php /ddev-webserver-403-error;
    sendfile off;
    error_log /dev/stdout info;
    access_log /var/log/nginx/access.log;

    location / {
        absolute_redirect off;
        try_files $uri /index.php$is_args$args;
    }

    location = /favicon.ico {
        access_log off;
        log_not_found off;
    }

    location ~ ^/index\.php$ {
        try_files $uri =404;
        fastcgi_split_path_info ^(.+\.php)(/.+)$;
        fastcgi_pass unix:/run/php/php-fpm.sock;
        fastcgi_buffers 16 16k;
        fastcgi_buffer_size 32k;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        fastcgi_param SCRIPT_NAME $fastcgi_script_name;
        fastcgi_index index.php;
        include fastcgi_params;
        fastcgi_intercept_errors off;
        fastcgi_read_timeout 10m;
        fastcgi_param SERVER_NAME $host;
        fastcgi_param HTTPS $fcgi_https;
    }

    location ~* /\.(?!well-known\/) {
        deny all;
    }

    location ~* (?:\.(?:bak|conf|dist|fla|in[ci]|log|psd|sh|sql|sw[op])|~)$ {
        deny all;
    }

    include /etc/nginx/common.d/*.conf;
    include /mnt/ddev_config/nginx/*.conf;
}
NGINX
}

# The test data tool of the step pack (site/tools/webship-test-setup.php), into the root of the site: from the tarball
# or folder GLPI_STEPS_SOURCE names, else from npm at the release line of this plugin (npm runs in the web container).
function glpi_fetch_test_tool() {
  local project_path="$1" ;
  local target="${project_path}/webship-test-setup.php" ;
  if [ -n "${GLPI_STEPS_SOURCE:-}" ] && [ -d "${GLPI_STEPS_SOURCE}/site" ] ; then
    cp "${GLPI_STEPS_SOURCE}/site/tools/webship-test-setup.php" "${target}" || return 1 ;
  elif [ -n "${GLPI_STEPS_SOURCE:-}" ] && [ -f "${GLPI_STEPS_SOURCE}" ] ; then
    tar -xzf "${GLPI_STEPS_SOURCE}" -O package/site/tools/webship-test-setup.php > "${target}" || return 1 ;
  else
    ddev exec "cd /tmp && rm -rf webship-js-glpi-steps-*.tgz && npm pack --silent '${GLPI_STEPS_PACKAGE}@${GLPI_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-glpi-steps-*.tgz -O package/site/tools/webship-test-setup.php > /var/www/html/webship-test-setup.php && rm -f webship-js-glpi-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -s "${target}" ] || { echo "The test data tool of ${GLPI_STEPS_PACKAGE} was not found." ; return 1 ; } ;
}

# Run the test data tool (setup, users, cancel, counts, tidy) in the web container. The password of the accounts goes
# in a file only its owner reads, which the tool reads and this function deletes: never on a command line.
function glpi_test_tool() {
  local action="$1" password="${2:-}" ;
  if [ ! -s webship-test-setup.php ] ; then
    glpi_fetch_test_tool "$(pwd)" || return 1 ;
  fi
  if [ -z "${password}" ] ; then
    ddev exec "php webship-test-setup.php ${action}" < /dev/null ;
    return $? ;
  fi
  ( umask 077 ; printf '%s\n' "${password}" > .webship-test-password ) || return 1 ;
  ddev exec "WEBSHIP_TEST_PASSWORD_FILE=.webship-test-password php webship-test-setup.php ${action}" < /dev/null ;
  local status=$? ;
  rm -f .webship-test-password ;
  return ${status} ;
}

# The release the site runs.
function glpi_versions() {
  local version ;
  version="$(sed -n 's/^  - GLPI_VERSION=//p' .ddev/config.glpi.yaml)" ;
  echo "GLPI ${version:-(unknown)}" ;
}

# Build a site from nothing: the project and the release archive; with --install the system's own installer and the
# test data of the step pack, with --add-users the default accounts in their profiles.
function glpi_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${GLPI_VERSION:-${GLPI_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^1[1-9]\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--glpi-version takes a release such as ${GLPI_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts get their profiles from the test data." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  glpi_ddev_locked drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  glpi_ddev_locked ddev config --project-type=php --docroot=public --project-name=${PROJECT_NAME} --php-version=8.3 \
    --webserver-type=nginx-fpm --database=mariadb:10.11 --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  glpi_write_ddev_config "${project_path}" "${version}" "${install}" || exit 1 ;
  glpi_write_nginx_config "${project_path}" || exit 1 ;
  glpi_ddev_locked ddev_up start -y < /dev/null || exit 1 ;

  # The release archive (the code, its libraries and its built assets), fetched and unpacked in the web container.
  echo "The release ${version}, from its release archive." ;
  ddev exec "curl -fsSL --retry 5 --retry-delay 5 https://github.com/glpi-project/glpi/releases/download/${version}/glpi-${version}.tgz | tar -xz --strip-components=1" < /dev/null \
    || { echo "The release ${version} could not be fetched." ; exit 1 ; } ;

  if [ "${INSTALL}" == 'yes' ] ; then
    set_glpi_users ;
    echo "The system's own installer." ;
    ddev exec "php bin/console db:install --db-host=db --db-port=3306 --db-name=db --db-user=db --db-password=db --default-language=en_GB --force --no-interaction" < /dev/null > /dev/null \
      || { echo "The installation failed." ; exit 1 ; } ;
    glpi_fetch_test_tool "${project_path}" || { echo "The test data tool could not be fetched from ${GLPI_STEPS_PACKAGE}." ; exit 1 ; } ;
    echo "The test data: the group, the accounts, the made-up computers, ticket and article; the installer's own accounts off." ;
    glpi_test_tool setup "${user_administrator_password}" || { echo "The test data could not be made." ; exit 1 ; } ;
    if [ "${ADD_USERS}" != 'yes' ] ; then
      glpi_test_tool cancel > /dev/null ;
    fi
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(glpi_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Log in at ${base_url}. The default accounts: administrator, technician, requester (the workspace's shared password)." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "Log in at ${base_url} as administrator; add the other accounts with cmd-tools-glpi-console.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The release as it comes (built without --install): its web installer waits at ${base_url}." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts in the site, in their roles (an account that is there gets its password, role and group
# back and is enabled again).
function add_glpi_users() {
  glpi_enter_project || return 1 ;
  if ! glpi_is_installed ; then
    echo "${PROJECT_NAME} has not the test data (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: the workspace's shared password";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 password="user_${users[0]}_password" ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    glpi_ddev_locked ddev start -y < /dev/null || status=1 ;
  fi
  glpi_test_tool users "${!password}" || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Disable the default accounts technician and requester (the site keeps their records; administrator stays: it runs
# the site).
function cancel_glpi_users() {
  glpi_enter_project || return 1 ;
  if ! glpi_is_installed ; then
    echo "${PROJECT_NAME} has not the test data (it was built without --install)." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    glpi_ddev_locked ddev start -y < /dev/null || status=1 ;
  fi
  glpi_test_tool cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-glpi-console.sh does: the first of --run, --logs, --counts, --tidy, --add-users, --cancel-users that
# was asked for; with none of them, what the site is.
function glpi_console_tool() {
  trim_project_name ;
  glpi_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    glpi_ddev_locked ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${RUN}" == '_none_' ] ; then
    if ! [[ "${RUN}" =~ ^[a-z][A-Za-z0-9:_-]*( .*)?$ ]] ; then
      echo "--run takes a console command and its arguments (about, system:status, cache:clear …), not ${RUN}." ;
      exit 1 ;
    fi
    ddev exec "php bin/console ${RUN}" < /dev/null ;
    exit $? ;
  fi

  if [ "${LOGS}" == 'yes' ] ; then
    ddev exec "tail -n 200 files/_log/php-errors.log 2>/dev/null || echo 'The site has written no log yet.'" < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] || [ "${TIDY}" == 'yes' ] ; then
    if glpi_is_installed ; then
      glpi_test_tool "$([ "${TIDY}" == 'yes' ] && echo tidy || echo counts)" ;
    else
      echo "${PROJECT_NAME} has not the test data (it was built without --install)." ;
    fi
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_glpi_users ;
    add_glpi_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_glpi_users ;
    cancel_glpi_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(glpi_versions)" ;
    echo "  the site:            https://${PROJECT_NAME}.ddev.site" ;
    if glpi_is_installed ; then
      echo "  the test data:       the group, the made-up computers, ticket and FAQ article (the accounts: administrator, technician, requester, the workspace's shared password)" ;
    else
      echo "  the release as it comes (built without --install): its web installer, no accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the browser messages the site's error
# statuses cause and the users registry of the default accounts (a handle a scenario reads, mapped to an account), and
# writes a first feature when the project has none of its own. Every part is skipped when it is already there, so a
# second run adds what the first missed and never resets a suite.
function testing_configure_glpi() {
  local project_path="$1";
  glpi_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  GLPI: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the service desk step pack (${GLPI_STEPS_PACKAGE} ${GLPI_STEPS_VERSION}).";
  set_glpi_users ;
  local registry="" user user_name user_password ;
  local -A names=([administrator]='Admin Ada' [technician]='Technician Tom' [requester]='Requester Rita') ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_name}|${!user_password}|${names[${user}]}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${GLPI_STEPS_PACKAGE}" "${GLPI_STEPS_VERSION}" '' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Left out: the browser logs \"Failed to load resource ... status of N\" for a page that answers with an error",
        pad + "// status (a page a profile may not open answers 403).",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'status of (401|403|404)', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-glpi-console.sh --add-users), and the name the site gives it (\"Last First\"). Override one with",
        pad + "// WEBSHIP_USER_<HANDLE>_USERNAME and _PASSWORD.",
        pad + "users: {",
    ]
    for handle, login, password, name in rows:
        additions.append(pad + "  %s: { username: '%s', password: '%s', name: '%s' }," % (handle, login, password, name))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if not re.search(r"^[ \t]*timeouts:", src, re.M):
    additions += [
        pad + "// The wait lengths of the pack's steps, in milliseconds; WEBSHIP_WAIT_LOOKUP, _STEP and _PAGE win.",
        pad + "timeouts: { lookup: 5000, step: 15000, page: 30000 },",
    ]
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/glpi/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the login, the tickets and the accounts in their profiles" ;
  fi

  # The scenarios sign in as the default accounts: make sure a site with the test data has them.
  if glpi_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && glpi_test_tool users "${user_administrator_password}" > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]})" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has not the test data (built without --install): tests/features/site.feature needs it." ;
  fi
}

# One ddev config, start, restart or delete at a time on this machine: each one can recreate DDEV's shared router,
# and two at once can leave it removed, taking every *.ddev.site address down. The lock is the one the dashboard and
# the core's ddev wrapper hold (WORKSPACE_DDEV_LOCK names another file); a caller that holds it already says so with
# DDEV_ROUTER_LOCK_HELD, and then it is not taken again. The wait for it is plugin_glpi_lock_wait seconds
# (core/config/plugin.glpi.settings.yml, 1800 by default). With no flock on the machine the command runs as before.
function glpi_ddev_locked() {
  local lock="${WORKSPACE_DDEV_LOCK:-${WORKSPACE_ROOT}/.ddev-router.lock}" wait="${plugin_glpi_lock_wait:-1800}" fd rc ;
  [[ "${wait}" =~ ^[0-9]+$ ]] || wait=1800 ;
  if [ -n "${DDEV_ROUTER_LOCK_HELD:-}" ] || ! command -v flock > /dev/null 2>&1 || ! { exec {fd}>> "${lock}" ; } 2> /dev/null ; then
    "$@" ;
    return $? ;
  fi
  if ! flock -x -n "${fd}" ; then
    echo "Waiting for another ddev config or start on this machine to finish (${lock})." ;
    if ! flock -x -w "${wait}" "${fd}" ; then
      exec {fd}>&- ;
      echo "The ddev lock ${lock} was not free after ${wait} s." ;
      return 1 ;
    fi
  fi
  ( exec {fd}>&- ; export DDEV_ROUTER_LOCK_HELD=1 ; "$@" ) ;
  rc=$? ;
  exec {fd}>&- ;
  return ${rc} ;
}
