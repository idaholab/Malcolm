#!/usr/bin/env bash

set -euo pipefail

# set by arkime_app.sh when the container is running Cont3xt or Parliament
APP="$(cat /var/run/arkime/app 2>/dev/null || true)"
[[ "${ARKIME_SSL:-true}" != "false" ]] && STATUS_PROTOCOL=https || STATUS_PROTOCOL=http

if [[ "$APP" == "cont3xt" ]]; then
    curl --insecure --silent --output /dev/null --fail "${STATUS_PROTOCOL}://localhost:${ARKIME_CONT3XT_PORT:-3218}/_ns_/nstest.html"
elif [[ "$APP" == "parliament" ]]; then
    # parliament has no unauthenticated status page, so any HTTP response will do
    curl --insecure --silent --output /dev/null "${STATUS_PROTOCOL}://localhost:${ARKIME_PARLIAMENT_PORT:-8008}/favicon.ico"
elif [[ "${ARKIME_LIVE_CAPTURE:-false}" == "true" ]]; then
    supervisorctl status live-arkime >/dev/null 2>&1
elif [[ "${ARKIME_PCAP_PROCESSOR:-true}" == "true" ]] && [[ "${MALCOLM_PROFILE:-malcolm}" == "malcolm" ]]; then
    curl --insecure --silent --output /dev/null --fail "${STATUS_PROTOCOL}://localhost:${ARKIME_VIEWER_PORT:-8005}/_ns_/nstest.html"
else
    (( $(supervisorctl status 2>/dev/null | grep -cPv '(^INFO:|STARTING|RUNNING|EXITED|Not started$)') == 0 )) && exit 0 || exit 1
fi
