#!/bin/sh

here=$(readlink -f $(dirname $0))

# Fetch a github token from our password manager
# (https://www.passwordstore.org) and feed it to --secret. See Dockerfile for
# why.
GH_CLI_RO=$(pass github/tokens/gh_cli_ro) \
podman build \
    -t pi-container \
    --secret id=GH_CLI_RO,env=GH_CLI_RO \
    -f $here/Dockerfile $here
