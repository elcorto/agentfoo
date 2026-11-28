#!/bin/sh

here=$(readlink -f $(dirname $0))

podman build \
    -t pi-container \
    -f $here/Dockerfile $here
