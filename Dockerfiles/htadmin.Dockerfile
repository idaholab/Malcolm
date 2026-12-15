# check=skip=InvalidDefaultArgInFrom
# image versions are set in versions.env
ARG DEBIAN_IMAGE_TAG
ARG GOSTATIC_IMAGE_TAG

FROM ghcr.io/mmguero-dev/gostatic:${GOSTATIC_IMAGE_TAG} AS gostatic

FROM debian:${DEBIAN_IMAGE_TAG}

# Copyright (c) 2026 Battelle Energy Alliance, LLC.  All rights reserved.
LABEL maintainer="malcolm@inl.gov"
LABEL org.opencontainers.image.authors='malcolm@inl.gov'
LABEL org.opencontainers.image.url='https://github.com/idaholab/Malcolm'
LABEL org.opencontainers.image.documentation='https://github.com/idaholab/Malcolm/blob/main/README.md'
LABEL org.opencontainers.image.source='https://github.com/idaholab/Malcolm'
LABEL org.opencontainers.image.vendor='Idaho National Laboratory'
LABEL org.opencontainers.image.title='ghcr.io/idaholab/malcolm/htadmin'
LABEL org.opencontainers.image.description='Malcolm container providing htadmin for managing login accounts in an htpasswd file'

ARG DEFAULT_UID=33
ARG DEFAULT_GID=33
ENV DEFAULT_UID=$DEFAULT_UID
ENV DEFAULT_GID=$DEFAULT_GID
ENV PUSER="www-data"
ENV PGROUP="www-data"
ENV PUSER_CHOWN="/var/www"
# not dropping privileges globally so nginx can bind privileged ports internally.
# nginx and php-fpm will drop privileges to "www-data" user for worker processes
ENV PUSER_PRIV_DROP=false
USER root

ENV DEBIAN_FRONTEND=noninteractive
ENV TERM=xterm

ARG PHP_VERSION
ARG BOOTSTRAP_VERSION

ENV PHP_VERSION=$PHP_VERSION
ENV BOOTSTRAP_VERSION=$BOOTSTRAP_VERSION

# Keep the upstream source fixed and verify the exact archive before extracting it.
ARG HTADMIN_COMMIT
ENV HTADMIN_COMMIT=$HTADMIN_COMMIT
ARG HTADMIN_SHA256
ENV HTADMIN_SHA256=$HTADMIN_SHA256
ENV HTADMIN_URL="https://codeload.github.com/mmguero-dev/htadmin/tar.gz/${HTADMIN_COMMIT}"

ARG JQ_VERSION
ENV JQ_VERSION=$JQ_VERSION
ENV JQ_URL="https://github.com/jqlang/jq/releases/download/jq-${JQ_VERSION}/jq-linux-"

RUN --mount=type=bind,source=shared/pins/htadmin-assets.sha256,target=/usr/local/share/htadmin-assets.sha256,ro \
    --mount=type=bind,source=shared/bin/install-verified-binary.sh,target=/usr/local/share/install-verified-binary.sh,ro \
    --mount=type=bind,source=shared/pins/binaries.sha256,target=/usr/local/share/binaries.sha256,ro \
    apt-get -q update && \
    apt-get -y -q --allow-downgrades --allow-remove-essential --allow-change-held-packages --no-install-recommends install \
      ca-certificates \
      curl \
      nginx-light \
      php$PHP_VERSION-apcu \
      php$PHP_VERSION-cli \
      php$PHP_VERSION-fpm \
      php$PHP_VERSION-gd \
      procps \
      rsync \
      supervisor \
      tini && \
    sh /usr/local/share/install-verified-binary.sh /usr/local/bin/jq "${JQ_URL}{arch}" "jq_${JQ_VERSION}_linux_{arch}" && \
    mkdir -p /run/php && \
  cd /tmp && \
    mkdir -p ./htadmin && \
    curl -fsSL "$HTADMIN_URL" -o ./htadmin.tar.gz && \
    echo "${HTADMIN_SHA256}  ./htadmin.tar.gz" | sha256sum -c - && \
    tar xzf ./htadmin.tar.gz -C ./htadmin --strip-components 1 && \
    find /tmp/htadmin -type f -name index.php -execdir mv index.php htadmin.php \; && \
    find /tmp/htadmin -type f -exec sed -i 's/index.php/htadmin.php/g' "{}" \; && \
    mv /tmp/htadmin/sites/html/htadmin /var/www/htadmin && \
    cd /var/www/htadmin && \
    mkdir -p /tmp/htadmin-assets/fonts && \
    ( grep -rhoPi "(src|href)=['\"]https?://.+?['\"]" ./includes/* | sed "s/^[a-zA-Z]*=['\"]*//" | sed "s/['\"]$//" | ( cd /tmp/htadmin-assets && xargs -r -l curl -fsSL -J -O ) ) && \
    sed -i "s@http[^'\"]*/@@gI" ./includes/* && \
    mkdir -p fonts config auth default && \
    ( cd /tmp/htadmin-assets/fonts && \
      curl -fsSL -J -O "https://maxcdn.bootstrapcdn.com/bootstrap/$BOOTSTRAP_VERSION/fonts/glyphicons-halflings-regular.ttf" && \
      curl -fsSL -J -O "https://maxcdn.bootstrapcdn.com/bootstrap/$BOOTSTRAP_VERSION/fonts/glyphicons-halflings-regular.woff" && \
      curl -fsSL -J -O "https://maxcdn.bootstrapcdn.com/bootstrap/$BOOTSTRAP_VERSION/fonts/glyphicons-halflings-regular.woff2" ) && \
    ( cd /tmp/htadmin-assets && \
      grep -v -e '^#' -e '^$' /usr/local/share/htadmin-assets.sha256 > /tmp/htadmin-assets.expected && \
      awk '{print $2}' /tmp/htadmin-assets.expected | sort > /tmp/htadmin-assets.expected-names && \
      find . -type f | sed 's#^\./##' | sort > /tmp/htadmin-assets.found-names && \
      diff -u /tmp/htadmin-assets.expected-names /tmp/htadmin-assets.found-names && \
      sha256sum -c --strict /tmp/htadmin-assets.expected ) && \
    cp -a /tmp/htadmin-assets/. /var/www/htadmin/ && \
  chown -R ${PUSER}:${PGROUP} /var/www && \
  apt-get clean -y -q && \
  rm -rf /var/lib/apt/lists/* /var/cache/* /tmp/* /var/tmp/* /var/www/html

COPY --from=gostatic --chmod=755 /goStatic /usr/bin/goStatic
ADD --chmod=755 shared/bin/docker-uid-gid-setup.sh /usr/local/bin/
ADD --chmod=755 shared/bin/service_check_passthrough.sh /usr/local/bin/
ADD --chmod=755 container-health-scripts/htadmin.sh /usr/local/bin/container_health.sh
ADD --chmod=644 docs/images/favicon/favicon.ico /var/www/htadmin/
ADD --chmod=644 htadmin/supervisord.conf /supervisord.conf
ADD --chmod=755 htadmin/htadmin.sh /usr/local/bin/
ADD --chmod=644 htadmin/src/bootstrap.* /var/www/htadmin/
ADD --chmod=644 htadmin/src/malcolm.css /var/www/htadmin/
ADD --chmod=644 docs/images/icon/icon.svg /var/www/htadmin/malcolm-icon.svg
ADD --chmod=644 htadmin/src/includes/*.php /var/www/htadmin/includes/
ADD --chmod=644 htadmin/php/php.ini /etc/php/$PHP_VERSION/fpm/php.ini
ADD --chmod=644 htadmin/nginx/sites-available/default /etc/nginx/sites-available/default

EXPOSE 80

ENTRYPOINT ["/usr/bin/tini", \
            "--", \
            "/usr/local/bin/docker-uid-gid-setup.sh", \
            "/usr/local/bin/service_check_passthrough.sh", \
            "-s", "htadmin"]

CMD ["/usr/bin/supervisord", "-c", "/supervisord.conf", "-u", "root", "-n"]


# to be populated at build-time:
ARG BUILD_DATE
ARG MALCOLM_VERSION
ARG VCS_REVISION
ENV BUILD_DATE=$BUILD_DATE
ENV MALCOLM_VERSION=$MALCOLM_VERSION
ENV VCS_REVISION=$VCS_REVISION

LABEL org.opencontainers.image.created=$BUILD_DATE
LABEL org.opencontainers.image.version=$MALCOLM_VERSION
LABEL org.opencontainers.image.revision=$VCS_REVISION
