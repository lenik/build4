# build4

A Docker-based build tool for cross-platform compilation. Build your applications for different Linux distributions and versions without setting up multiple build environments.

## Features

- 🐳 **Docker-based builds** - Use any Docker image as your build environment
- 🔄 **Cross-platform** - Build for different OS versions (Ubuntu, Debian, Alpine, etc.)
- 📦 **Artifact copying** - Automatically copy build outputs back to your host
- 💾 **Package caches** - Persist apt/yum/dnf/apk/pip downloads on the host across runs
- 🔧 **Pre-scripts** - Run setup scripts before building (install dependencies, etc.)
- 📁 **Flexible volumes** - Mount additional directories as needed
- 🎯 **Customizable** - Configure workdir, output directory, container name, and more

## Installation

### From source

```bash
git clone <repository-url>
cd build4
sudo make install
```

### Manual installation

```bash
sudo cp build4 /usr/local/bin/
sudo cp build4.1 /usr/local/share/man/man1/
```

## Quick Start

```bash
# Build for Ubuntu 18.04
build4 --pull-before -t ubuntu:18.04 make

# Build with pre-script and copy artifacts
build4 -t alpine:3.12 -p setup.sh -i app.bin make install

# Build for multiple OS versions
for os in ubuntu:18.04 ubuntu:20.04 debian:buster; do
    build4 --pull-before -t "$os" -i app.bin make
done
```

## Usage

```
build4 [options] build-cmdline...
```

### Options

- `-t, --target OSNAME` - Specify build environment (e.g., `ubuntu:18.04`) **[REQUIRED]**
- `-v, --volume VOL` - Extra volume mappings (can be specified multiple times)
- `-p, --prescript SCRIPT` - Run pre-script before build
- `-i, --image FILE` - Image files to be copied back (can be specified multiple times)
- `-o, --outdir DIR` - Where image files will be copied to (default: `build4/OSNAME/`)
- `-w, --workdir DIR` - Working directory inside container (default: `/workspace`)
- `-n, --name NAME` - Container name (default: `build4-<random>`)
- `-k, --keep` - Keep container after build (default: remove)
- `--pull-before` - Pull Docker image before running (default: use local image)
- `--cache` - Mount host package download caches (default)
- `--no-cache` - Do not mount package download caches
- `--cache-dir DIR` - Host cache root (default: `$XDG_CACHE_HOME/build4` or `~/.cache/build4`)
- `-h, --help` - Show help message

Environment variables: `BUILD4_CACHE_DIR` (same as `--cache-dir`), `BUILD4_NO_CACHE=1` (same as `--no-cache`).

Caches are keyed by target (e.g. `ubuntu:18.04` → `~/.cache/build4/ubuntu-18.04/`) and bind-mount:

| Host dir (under cache key) | Container path |
|---|---|
| `apt/` | `/var/cache/apt` |
| `apt-lists/` | `/var/lib/apt/lists` |
| `yum/` | `/var/cache/yum` |
| `dnf/` | `/var/cache/dnf` |
| `apk/` | `/var/cache/apk` |
| `pip/` | `/root/.cache/pip` |

Before the build command, build4 also keeps downloaded packages (`APT::Keep-Downloaded-Packages`, dnf/yum `keepcache`) and drops image `docker-clean` apt hooks so `.deb` files stay in the mounted cache.

### Examples

#### Basic build
```bash
build4 -t ubuntu:18.04 make
```

#### Build with dependencies
```bash
# Create setup script
cat > setup.sh << 'EOF'
#!/bin/sh
apt-get update
apt-get install -y build-essential libglib2.0-dev
EOF
chmod +x setup.sh

# Build with pre-script
build4 -t ubuntu:18.04 -p setup.sh -i myapp make install
```

#### Multiple output files
```bash
build4 -t alpine:3.12 -i app.bin -i app.so -i app.h make install
```

#### Custom output directory
```bash
build4 -t debian:bullseye -o dist/debian -i app.bin make
```

#### Build for different architectures
```bash
# Build for ARM64
build4 -t arm64v8/ubuntu:20.04 -i app.bin make
```

## Demo Application

See the `demo/` directory for a complete example using GLib, which demonstrates:
- Building for multiple OS versions
- Handling dependency version differences
- Using pre-scripts for different package managers

```bash
cd demo
../build4 --pull-before -t ubuntu:18.04 -p setup_debian.sh -i hello_glib make install
```

## How It Works

1. **Mounts your current directory** into the Docker container at `/workspace` (or custom workdir)
2. **Mounts package caches** for the target under `~/.cache/build4/<target>/` (unless `--no-cache`)
3. **Runs pre-script** (if specified) to install dependencies, configure environment, etc.
4. **Executes your build command** in the container
5. **Copies specified files** back to the host in `build4/OSNAME/` (or custom outdir)
6. **Cleans up** the container (unless `--keep` is used)

## Requirements

- Docker installed and running
- Bash 4.0+
- Linux, macOS, or Windows with WSL2

## Testing

Run the comprehensive test suite:

```bash
# Run all tests
./test_build4.sh

# Run a specific test
./test_build4.sh -i 5

# Show help
./test_build4.sh --help
```

## Use Cases

- **Cross-distribution builds** - Ensure your app works on Ubuntu, Debian, Alpine, etc.
- **Dependency testing** - Test against different library versions
- **CI/CD pipelines** - Build for multiple targets in parallel
- **Legacy system support** - Build for older OS versions
- **Clean builds** - Isolated build environments without polluting your system

## Troubleshooting

### Docker daemon not running
```bash
sudo systemctl start docker  # Linux
# or start Docker Desktop on macOS/Windows
```

### Permission denied
```bash
# Add your user to docker group (Linux)
sudo usermod -aG docker $USER
# Log out and back in
```

### Image pull fails
- Check your internet connection
- Verify the image name is correct
- Try pulling manually: `docker pull ubuntu:18.04`

### Files not copied back
- Ensure the file paths are relative to the workdir
- Check that files exist in the container after build
- Use `-k` to keep the container and inspect: `docker exec -it <container> ls /workspace`

## Contributing

Contributions welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new features
4. Submit a pull request

## License

GPL-3+

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

See the [LICENSE](LICENSE) file for the full license text.

## Author

Lenik
lenik@github

