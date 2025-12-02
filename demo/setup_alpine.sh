#!/bin/sh
# Setup script for Alpine Linux
# Alpine uses apk instead of apt

apk update
apk add --no-cache \
    gcc \
    make \
    glib-dev \
    pkgconfig \
    musl-dev

