#!/bin/sh
# Setup script for Debian/Ubuntu based systems

apt-get update
apt-get install -y \
    gcc \
    make \
    libglib2.0-dev \
    pkg-config

