#!/bin/bash

# Copyright (c) 2026 Battelle Energy Alliance, LLC.  All rights reserved.

# Prints the [user-role-mappings] section (Malcolm roles to Arkime roles) used by
#   the viewer, Cont3xt and Parliament. These share one users database, and the
#   mappings *replace* a user's stored roles at login, so all of them must use
#   the same set or they would keep overwriting each other's roles.
#   - https://arkime.com/settings#user-role-mappings
#   - https://arkime.com/roles

function role_expression() {
  echo "(vals['x-forwarded-roles'] || '').split(',').map(s => s.trim()).includes('$1')"
}

printf '\n[user-role-mappings]\n'
echo "arkimeUser=true"
echo "cont3xtUser=true"
echo "parliamentUser=true"

if [[ -n "${ROLE_ARKIME_ADMIN:-}" ]]; then
  # the OpenSearch admin pages need dbAdmin, arkimeAdmin doesn't include it
  for ROLE in arkimeAdmin dbAdmin cont3xtAdmin parliamentAdmin; do
    echo "${ROLE}=$(role_expression "${ROLE_ARKIME_ADMIN}")"
  done
fi
[[ -n "${ROLE_ARKIME_WISE_READ_ACCESS:-}" ]] && \
  echo "wiseUser=$(role_expression "${ROLE_ARKIME_WISE_READ_ACCESS}")"
[[ -n "${ROLE_ARKIME_WISE_READ_WRITE_ACCESS:-}" ]] && \
  echo "wiseAdmin=$(role_expression "${ROLE_ARKIME_WISE_READ_WRITE_ACCESS}")"
printf '\n\n'
