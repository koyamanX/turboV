#!/usr/bin/env bash
set -euo pipefail

INSTALL_APT=0
for arg in "$@"; do
  case "$arg" in
    --install-apt)
      INSTALL_APT=1
      ;;
    -h|--help)
      echo "Usage: $0 [--install-apt]"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

APT_PKGS=(
  verilator
  gcc-riscv64-unknown-elf
  binutils-riscv64-unknown-elf
  picolibc-riscv64-unknown-elf
  binutils-multiarch
  binutils-multiarch-dev
)

need_apt=0
for cmd in verilator riscv64-unknown-elf-gcc riscv64-unknown-elf-as; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    need_apt=1
  fi
done
if [[ ! -d /usr/lib/picolibc/riscv64-unknown-elf/include || ! -f /usr/include/bfd.h ]]; then
  need_apt=1
fi

if [[ $need_apt -eq 1 ]]; then
  if [[ $INSTALL_APT -eq 1 ]]; then
    sudo apt-get update
    sudo apt-get install -y "${APT_PKGS[@]}"
  else
    echo "Missing required host apt packages. Re-run with --install-apt or run:" >&2
    echo "  sudo apt-get update && sudo apt-get install -y ${APT_PKGS[*]}" >&2
    exit 1
  fi
fi

mkdir -p /tmp/bin /tmp/rv32-bin /tmp/host-tools/debs /tmp/host-tools/root

# 1. Extract user-space RV32 linker and nlohmann-json headers from apt .debs into /tmp/host-tools
if [[ ! -x /tmp/host-tools/root/usr/bin/riscv64-linux-gnu-ld.bfd || \
      ! -f /tmp/host-tools/root/usr/include/nlohmann/json.hpp ]]; then
  DEB_PKGS=(
    binutils-riscv64-linux-gnu
    nlohmann-json3-dev
  )
  (
    cd /tmp/host-tools/debs
    apt download "${DEB_PKGS[@]}"
    for deb in ./*.deb; do
      dpkg-deb -x "$deb" /tmp/host-tools/root
    done
  )
fi

# 3. Create RV32 bare-metal wrappers (/tmp/rv32-bin & /tmp/bin)
cat > /tmp/rv32-bin/as <<'EOF'
#!/usr/bin/env python3
import os, re, subprocess, sys, tempfile

CSR_MAP = {"sptbr": "satp", "sbadaddr": "stval", "mbadaddr": "mtval"}
pat = re.compile(r'\b(sptbr|sbadaddr|mbadaddr)\b')

args = sys.argv[1:]
new_args = []
tmps = []
try:
    for a in args:
        if a.startswith("-march=rv32") and "g" not in a[7:] and "_zicsr" not in a:
            a = a + "_zicsr_zifencei"
        elif not a.startswith("-") and a.endswith((".s", ".S")) and os.path.isfile(a):
            txt = open(a, "r", encoding="utf-8", errors="replace").read()
            new_txt = pat.sub(lambda m: CSR_MAP[m.group(1)], txt)
            if new_txt != txt:
                fd, tpath = tempfile.mkstemp(suffix=".s", prefix="rv32as_")
                os.close(fd)
                with open(tpath, "w", encoding="utf-8") as fp:
                    fp.write(new_txt)
                tmps.append(tpath)
                new_args.append(tpath)
                continue
        new_args.append(a)
    sys.exit(subprocess.call(["/usr/bin/riscv64-unknown-elf-as"] + new_args))
finally:
    for t in tmps:
        try:
            os.unlink(t)
        except OSError:
            pass
EOF
chmod +x /tmp/rv32-bin/as

cat > /tmp/rv32-bin/ld <<'EOF'
#!/bin/bash
export LD_LIBRARY_PATH="/tmp/host-tools/root/usr/lib/x86_64-linux-gnu:/tmp/host-tools/root/usr/lib/riscv64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec /tmp/host-tools/root/usr/bin/riscv64-linux-gnu-ld.bfd "$@"
EOF
chmod +x /tmp/rv32-bin/ld
ln -sf ld /tmp/rv32-bin/real-ld
ln -sf ld /tmp/rv32-bin/riscv64-unknown-elf-ld

cat > /tmp/bin/riscv32-unknown-elf-gcc <<'EOF'
#!/bin/bash
args=()
use_picolibc=1
for arg in "$@"; do
  case "$arg" in
    -nostdinc)
      use_picolibc=0
      args+=("$arg")
      ;;
    -march=rv32*)
      if [[ "$arg" != *g* && "$arg" != *_zicsr* ]]; then
        args+=("${arg}_zicsr_zifencei")
      else
        args+=("$arg")
      fi
      ;;
    *)
      args+=("$arg")
      ;;
  esac
done
extra=()
if [[ $use_picolibc -eq 1 ]]; then
  extra+=(-isystem /usr/lib/picolibc/riscv64-unknown-elf/include)
fi
exec /usr/bin/riscv64-unknown-elf-gcc -B/tmp/rv32-bin "${extra[@]}" "${args[@]}"
EOF
chmod +x /tmp/bin/riscv32-unknown-elf-gcc

cat > /tmp/bin/riscv32-unknown-elf-as <<'EOF'
#!/bin/bash
exec /tmp/rv32-bin/as -march=rv32ima_zicsr_zifencei -mabi=ilp32 "$@"
EOF
chmod +x /tmp/bin/riscv32-unknown-elf-as

cat > /tmp/bin/riscv32-unknown-elf-ld <<'EOF'
#!/bin/bash
if [[ " $* " == *" -m"* ]]; then
  exec /tmp/rv32-bin/ld "$@"
else
  exec /tmp/rv32-bin/ld -melf32lriscv "$@"
fi
EOF
chmod +x /tmp/bin/riscv32-unknown-elf-ld

for tool in ar cpp nm objcopy objdump ranlib readelf size strip; do
  cat > "/tmp/bin/riscv32-unknown-elf-$tool" <<EOF
#!/bin/bash
exec /usr/bin/riscv64-unknown-elf-$tool "\$@"
EOF
  chmod +x "/tmp/bin/riscv32-unknown-elf-$tool"
done

echo "[host-tools] Installed/verified tools in /tmp/bin, /tmp/rv32-bin, and /tmp/host-tools"
