#!/bin/sh
set -eu
sh /usr/local/bin/write-origin-token.sh
exec nginx -c /etc/nginx/nginx.conf -e stderr -g 'daemon off;'
