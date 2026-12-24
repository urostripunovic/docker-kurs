#!/usr/bin/env bash
# Module 0: verify that Docker works on this machine.
# Works on macOS and Linux. Prints one line per check and exits non-zero if any failed.

set -u

failures=0

pass() { printf '✅ %s\n' "$1"; }
fail() { printf '❌ %s\n' "$1"; printf '   → %s\n' "$2"; failures=$((failures + 1)); }

# 1. CLI installed
if command -v docker >/dev/null 2>&1; then
  pass "docker CLI found ($(docker --version 2>/dev/null))"
else
  fail "docker CLI not found" "Install Docker, see the macOS or Linux install section of the README."
  printf '\nCannot continue without the CLI.\n'
  exit 1
fi

# 2. Daemon reachable
if server_version=$(docker version --format '{{.Server.Version}}' 2>/dev/null) && [ -n "$server_version" ]; then
  pass "Docker daemon reachable (server $server_version)"
  daemon_ok=1
else
  daemon_ok=0
  err=$(docker version --format '{{.Server.Version}}' 2>&1 >/dev/null | head -n 1)
  case "$err" in
    *"permission denied"*)
      fail "Docker daemon not usable by this user" \
           "Add yourself to the docker group: sudo usermod -aG docker \$USER, then log out and in." ;;
    *)
      fail "Docker daemon not reachable" \
           "macOS: start Docker Desktop. Linux: sudo systemctl enable --now docker." ;;
  esac
fi

# 3. Plugins
if docker compose version >/dev/null 2>&1; then
  pass "docker compose plugin ($(docker compose version --short 2>/dev/null))"
else
  fail "docker compose plugin missing" "macOS: update or reinstall Docker Desktop. Linux: install docker-compose-plugin."
fi

if docker buildx version >/dev/null 2>&1; then
  pass "docker buildx plugin ($(docker buildx version 2>/dev/null | awk '{print $2}'))"
else
  fail "docker buildx plugin missing" "macOS: update or reinstall Docker Desktop. Linux: install docker-buildx-plugin."
fi

# 4. Run a container (needs a working daemon and network access to Docker Hub)
if [ "$daemon_ok" -eq 1 ]; then
  if docker run --rm hello-world 2>/dev/null | grep -q "Hello from Docker!"; then
    pass "hello-world container ran"
  else
    fail "hello-world container failed" \
         "Run: docker run --rm hello-world and read the error. If it mentions docker-credential-desktop, open a new terminal window. Otherwise it is usually network or proxy settings, or Docker Hub's pull rate limit (shared office networks hit it often)."
  fi
else
  printf '⏭️  Skipping container test, daemon not available\n'
fi

printf '\n'
if [ "$failures" -eq 0 ]; then
  printf 'All checks passed. You are ready for Module 1.\n'
else
  printf '%d check(s) failed. See the messages above and the Troubleshooting section of the README.\n' "$failures"
  exit 1
fi
