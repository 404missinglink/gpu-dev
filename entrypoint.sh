#!/bin/sh
set -eu
: "${PUBLIC_KEY:?Set PUBLIC_KEY to your SSH public key}"
umask 077
mkdir -p /root/.ssh /run/sshd
printf '%s\n' "$PUBLIC_KEY" > /root/.ssh/authorized_keys
ssh-keygen -A
exec /usr/sbin/sshd -D -e
