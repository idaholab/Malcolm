#!/bin/bash

# Copyright (c) 2026 Battelle Energy Alliance, LLC.  All rights reserved.

# Runs Cont3xt or Parliament in place of the Arkime capture/viewer services.
#   Called by docker_entrypoint.sh, which provides OPENSEARCH_URL_FINAL (the
#   OpenSearch URL including credentials).
#
# usage: arkime_app.sh <cont3xt|parliament> [extra arguments for the application]
#
# If etc/<app>.ini already exists (e.g., mounted into the container) it is used
#   as-is, otherwise it is generated from environment variables.

set -e

APP="$1"
shift

ARKIME_DIR=${ARKIME_DIR:-"/opt/arkime"}
PUSER=${PUSER:-"arkime"}

# drop privileges, as supervisord does for the other Arkime processes
if [[ "$(id -u)" == "0" ]]; then
  export HOME="${ARKIME_DIR}" USER="${PUSER}"
  exec setpriv --reuid="$(id -u "${PUSER}")" --regid="$(id -g "${PUSER}")" --init-groups \
    "$0" "${APP}" "$@"
fi

case "${APP}" in
  cont3xt)
    PORT=${ARKIME_CONT3XT_PORT:-3218}
    ;;
  parliament)
    PORT=${ARKIME_PARLIAMENT_PORT:-8008}
    ;;
  *)
    echo "Unknown Arkime application \"${APP}\"" >&2
    exit 1
    ;;
esac

CONFIG_FILE="${ARKIME_DIR}/etc/${APP}.ini"
OPENSEARCH_URL=${OPENSEARCH_URL:-"https://opensearch:9200"}
OPENSEARCH_CREDS_CONFIG_FILE=${OPENSEARCH_CREDS_CONFIG_FILE:-"/var/local/curlrc/.opensearch.primary.curlrc"}
[[ "${ARKIME_SSL:-true}" != "false" ]] && /usr/local/bin/arkime_cert_setup.sh

if [[ ! -f "${CONFIG_FILE}" ]]; then
  (
    umask 077
    {
      echo "[${APP}]"
      echo "port=${PORT}"
      echo "usersElasticsearch=${OPENSEARCH_URL_FINAL}"
      echo "passwordSecret=${ARKIME_PASSWORD_SECRET}"
      # NGINX (or another reverse proxy) authenticates users
      echo "authMode=header"
      echo "userNameHeader=x-forwarded-user"
      echo "userAuthIps=::,0.0.0.0/0"
      if [[ "${ARKIME_SSL:-true}" != "false" ]]; then
        echo "certFile=${ARKIME_CERTFILE:-${ARKIME_DIR}/etc/viewer.crt}"
        echo "keyFile=${ARKIME_KEYFILE:-${ARKIME_DIR}/etc/viewer.key}"
      fi
      if [[ "${APP}" == "cont3xt" ]]; then
        echo "elasticsearch=${OPENSEARCH_URL_FINAL}"
        echo "webBasePath=${ARKIME_CONT3XT_WEB_BASE_PATH:-/cont3xt/}"
      else
        # parliament's own routes are fixed under /parliament/; this is where it
        #   keeps its issues file (the clusters themselves live in OpenSearch)
        echo "file=${ARKIME_DIR}/parliamentdata/parliament.json"
      fi

      # create users the same way the viewer does
      echo
      awk '/^\[/ { in_section = ($0 == "[user-auto-create]") } in_section' "${ARKIME_DIR}/etc/config.orig.ini"

      [[ "${ROLE_BASED_ACCESS,,}" =~ ^(1|true|yes|on)$ ]] && /usr/local/bin/arkime_role_mappings.sh
      true
    } > "${CONFIG_FILE}"
  )
fi
unset OPENSEARCH_URL_FINAL

# used by the container health check
echo "${APP}" > /var/run/arkime/app

# the users database is created by the main Arkime container, wait for it
[[ -r "${OPENSEARCH_CREDS_CONFIG_FILE}" ]] && \
  CURL_CONFIG_PARAMS=(--config "${OPENSEARCH_CREDS_CONFIG_FILE}") || \
  CURL_CONFIG_PARAMS=()
echo "Waiting for the Arkime database..."
until [[ -n "$(curl "${CURL_CONFIG_PARAMS[@]}" -fs "${OPENSEARCH_URL}/_cat/indices/arkime_users_v*" 2>/dev/null)" ]]; do
  sleep 5
done

echo "Launch ${APP}..."
cd "${ARKIME_DIR}/${APP}"
exec "${ARKIME_DIR}/bin/node" "${APP}.js" --insecure -c "${CONFIG_FILE}" "$@"
