# GLib Demo Application

This is a simple C program that demonstrates GLib usage. GLib is a low-level core library that provides data structure handling, portability wrappers, and interfaces for such runtime functionality as an event loop, threads, dynamic loading, and an object system.

## Why This Demo?

GLib is a common dependency that often faces version compatibility issues across different Linux distributions:
- Different distributions ship different GLib versions
- Some features may be available in newer versions but not older ones
- API changes between major versions can break compatibility

## Building

### Using build4 tool

Build for different OS versions:

```bash
# Ubuntu 18.04 (older GLib 2.56)
../build4 -t ubuntu:18.04 -p setup_debian.sh -i hello_glib -i bin/hello_glib make install

# Ubuntu 20.04 (GLib 2.64)
../build4 -t ubuntu:20.04 -p setup_debian.sh -i hello_glib -i bin/hello_glib make install

# Ubuntu 22.04 (newer GLib 2.72)
../build4 -t ubuntu:22.04 -p setup_debian.sh -i hello_glib -i bin/hello_glib make install

# Debian Buster
../build4 -t debian:buster -p setup_debian.sh -i hello_glib -i bin/hello_glib make install

# Debian Bullseye
../build4 -t debian:bullseye -p setup_debian.sh -i hello_glib -i bin/hello_glib make install

# Alpine Linux (requires different package manager)
../build4 -t alpine:3.12 -p setup_alpine.sh -i hello_glib -i bin/hello_glib make install
```

### Build all versions at once

```bash
./build_all.sh
```

This will build for all supported OS versions and place the binaries in `build4/OS-NAME/` directories.

### Local build (if dependencies installed)

```bash
make
./hello_glib
```

## Requirements

- GLib 2.0 development libraries
- pkg-config
- GCC compiler

## What the Program Does

The demo program:
1. Displays GLib version information
2. Demonstrates GString (dynamic string handling)
3. Demonstrates GList (linked list)
4. Demonstrates GHashTable (hash table)

This showcases common GLib data structures that are used in many applications.

