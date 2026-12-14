#!/usr/bin/env bash
set -euo pipefail

# Strict whitelist of the 5 skill directories managed by the justplan suite.
# Never reads, modifies, or deletes any other directory in the target folder.
readonly SKILLS=(
  "justplan-init"
  "justplan-discuss"
  "justplan-phase"
  "justplan-run"
  "justplan-check"
)
readonly MARKER_FILE=".justplan-managed"
readonly LOCK_NAME=".justplan-install.lock"
readonly PACKAGE_NAME="justplan"

RAW_SCRIPT_DIR="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
RUN_ID="$$-$(date +%s)-${RANDOM}-${RANDOM}"

ACTION=""
TARGET_DIR="${JUSTPLAN_TARGET_DIR:-${HOME}/.agents/skills}"
TARGET_SET_BY_CLI=0
AGENT_PRESET=""
FORCE=0
DRY_RUN=0

LOCK_DIR=""
LOCK_ACQUIRED=0
PROBE_DIR=""
STAGE_DIR=""
BACKUP_DIR=""
TRASH_DIR=""
ROLLBACK_NEEDED=0
ROLLBACK_MODE=""
IN_ROLLBACK=0
SIGNAL_RECEIVED=""

usage() {
  cat <<EOF
Usage: $(basename -- "$0") [install|uninstall] [options]

Install, cleanly update, or uninstall the cross-agent 5-Skill justplan suite.
Compatible with any agent supporting the open SKILL.md standard
(Claude Code, Codex CLI, Cursor, Antigravity, Gemini CLI, OpenCode, etc.).
Only the 5 whitelisted directories are ever touched:
  justplan-init, justplan-discuss, justplan-phase, justplan-run, justplan-check

Actions:
  install             Stage, validate, and install/update the 5 skills with backup/rollback (default)
  uninstall           Safely remove installed justplan-managed skills with trash/rollback

Options:
  --uninstall         Alias for the uninstall action
  --agent <name>      Preset target directory for a specific agent or scope (supports --agent=<name>):
                        agents       -> ~/.agents/skills (default universal global)
                        antigravity  -> ~/.gemini/config/skills
                        claude       -> ~/.claude/skills
                        codex        -> ~/.codex/skills
                        cursor       -> ~/.cursor/skills
                        project      -> ./.agents/skills (current project-local shared skills)
  --target <dir>      Custom target skills directory (also supports --target=<dir>)
                      Mutually exclusive with --agent.
                      Precedence: --target / --agent > \$JUSTPLAN_TARGET_DIR > ~/.agents/skills
  --force             On install: overwrite existing unmanaged directories
                      On uninstall: ALSO delete unmanaged whitelisted directories
  --dry-run           Run pre-flight checks and preview actions without modifying files
  -h, --help          Show this help message

Environment:
  JUSTPLAN_TARGET_DIR Default target skills directory (overridden by --target or --agent)

Requirements:
  Requires python3 and kernel/filesystem exclusive-rename support:
  - macOS: renameatx_np(..., RENAME_EXCL)
  - Linux: renameat2(..., RENAME_NOREPLACE)
  Fails closed before any live directory mutation if unavailable.
EOF
}

resolve_agent_target() {
  local agent="$1"
  case "${agent}" in
    agents)
      echo "${HOME}/.agents/skills"
      ;;
    antigravity)
      echo "${HOME}/.gemini/config/skills"
      ;;
    claude)
      echo "${HOME}/.claude/skills"
      ;;
    codex)
      echo "${HOME}/.codex/skills"
      ;;
    cursor)
      echo "${HOME}/.cursor/skills"
      ;;
    project)
      echo "${PWD}/.agents/skills"
      ;;
    *)
      echo "Error: unknown agent preset '${agent}'." >&2
      echo "Supported --agent values: agents, antigravity, claude, codex, cursor, project" >&2
      return 1
      ;;
  esac
}

set_action() {
  local new_action="$1"
  if [[ -n "${ACTION}" && "${ACTION}" != "${new_action}" ]]; then
    echo "Error: conflicting actions '${ACTION}' and '${new_action}'." >&2
    exit 1
  fi
  ACTION="${new_action}"
}

is_flag_like_target() {
  local val="$1"
  if [[ -z "${val}" ]]; then
    return 0
  fi
  case "${val}" in
    --*|-[a-zA-Z]|-)
      return 0
      ;;
  esac
  return 1
}

path_exists() {
  local path="$1"
  [[ -e "${path}" || -L "${path}" ]]
}

is_dir_empty() {
  local dir="$1"
  [[ -d "${dir}" ]] && [[ -z "$(ls -A -- "${dir}" 2>/dev/null)" ]]
}

check_signal() {
  if [[ -n "${SIGNAL_RECEIVED}" ]]; then
    if [[ "${SIGNAL_RECEIVED}" == "TERM" ]]; then
      exit 143
    fi
    exit 130
  fi
}

# Pure Bash 3.2-compatible canonicalizer:
# - converts relative paths (including leading '-') to absolute paths via $PWD
# - collapses '.', '..', repeated '/', trailing '/'
# - resolves all existing symlinks left-to-right (up to 40 hops)
canonicalize_path() {
  local raw="$1"
  local current remaining comp candidate link_target
  local link_hops=0

  if [[ -z "${raw}" ]]; then
    return 1
  fi

  if [[ "${raw}" != /* ]]; then
    raw="${PWD}/${raw}"
  fi

  current="/"
  remaining="${raw#/}"

  while [[ -n "${remaining}" ]]; do
    if [[ "${remaining}" == */* ]]; then
      comp="${remaining%%/*}"
      remaining="${remaining#*/}"
    else
      comp="${remaining}"
      remaining=""
    fi

    if [[ -z "${comp}" || "${comp}" == "." ]]; then
      continue
    fi

    if [[ "${comp}" == ".." ]]; then
      if [[ "${current}" != "/" ]]; then
        current="${current%/*}"
        if [[ -z "${current}" ]]; then
          current="/"
        fi
      fi
      continue
    fi

    if [[ "${current}" == "/" ]]; then
      candidate="/${comp}"
    else
      candidate="${current}/${comp}"
    fi

    if [[ -L "${candidate}" ]]; then
      link_hops=$((link_hops + 1))
      if [[ ${link_hops} -gt 40 ]]; then
        echo "Error: too many levels of symbolic links while resolving '${raw}'." >&2
        return 1
      fi
      link_target="$(readlink -- "${candidate}")" || return 1
      if [[ "${link_target}" == /* ]]; then
        current="/"
        link_target="${link_target#/}"
      fi
      if [[ -n "${remaining}" ]]; then
        remaining="${link_target}/${remaining}"
      else
        remaining="${link_target}"
      fi
    else
      current="${candidate}"
    fi
  done

  printf '%s\n' "${current}"
}

paths_overlap() {
  local a="$1"
  local b="$2"
  [[ "${a}" == "${b}" || "${a}" == "${b}/"* || "${b}" == "${a}/"* ]]
}

# Lightweight ownership convention check (not cryptographic provenance):
# - real directory (not a symlink)
# - regular marker file (not a symlink)
# - exact lines 'package=justplan' and 'skill=<name>'
is_managed_skill_dir() {
  local dir="$1"
  local skill="$2"
  local marker="${dir}/${MARKER_FILE}"
  [[ -d "${dir}" && ! -L "${dir}" && -f "${marker}" && ! -L "${marker}" ]] \
    && grep -qx -- "package=${PACKAGE_NAME}" "${marker}" 2>/dev/null \
    && grep -qx -- "skill=${skill}" "${marker}" 2>/dev/null
}

# Positive identification of a directory promoted by THIS specific run (for safe rollback).
is_our_promoted_dir() {
  local dir="$1"
  local skill="$2"
  local src="${SOURCE_SKILLS_DIR}/${skill}/SKILL.md"
  is_managed_skill_dir "${dir}" "${skill}" \
    && grep -qx -- "run_id=${RUN_ID}" "${dir}/${MARKER_FILE}" 2>/dev/null \
    && cmp -s -- "${src}" "${dir}/SKILL.md" 2>/dev/null
}

write_marker() {
  local dir="$1"
  local skill="$2"
  cat > "${dir}/${MARKER_FILE}" <<EOF
package=${PACKAGE_NAME}
skill=${skill}
source_dir=${SCRIPT_DIR}
run_id=${RUN_ID}
EOF
}

# Exact-path exclusive move with kernel-atomic fail-if-exists (EEXIST),
# zero symlink-following, and zero directory-nesting (R2-B2, R3-B1).
# Strictly fails closed: NEVER falls back to non-atomic os.rename or mv.
atomic_move_excl() {
  local src="$1"
  local dst="$2"

  if ! command -v python3 >/dev/null 2>&1; then
    echo "Error: python3 is required for kernel-atomic exclusive moves; aborting." >&2
    return 1
  fi

  python3 - "${src}" "${dst}" <<'PYEOF'
import ctypes, os, platform, sys

src_b = os.fsencode(sys.argv[1])
dst_b = os.fsencode(sys.argv[2])
sysname = platform.system()

if sysname == "Darwin":
    libc = ctypes.CDLL("libc.dylib", use_errno=True)
    if not hasattr(libc, "renameatx_np"):
        sys.stderr.write("Error: libc.renameatx_np is unavailable on this macOS host; refusing non-atomic move.\n")
        sys.exit(1)
    fn = libc.renameatx_np
    fn.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
    fn.restype = ctypes.c_int
    AT_FDCWD = -2
    RENAME_EXCL = 0x00000004
    rc = fn(AT_FDCWD, src_b, AT_FDCWD, dst_b, RENAME_EXCL)
    if rc != 0:
        err = ctypes.get_errno()
        sys.stderr.write("atomic_move_excl failed (%s -> %s): %s\n" % (sys.argv[1], sys.argv[2], os.strerror(err)))
        sys.exit(1)
    sys.exit(0)
elif sysname == "Linux":
    libc = ctypes.CDLL(None, use_errno=True)
    if not hasattr(libc, "renameat2"):
        sys.stderr.write("Error: libc.renameat2 is unavailable on this Linux host; refusing non-atomic move.\n")
        sys.exit(1)
    fn = libc.renameat2
    fn.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
    fn.restype = ctypes.c_int
    AT_FDCWD = -100
    RENAME_NOREPLACE = 1
    rc = fn(AT_FDCWD, src_b, AT_FDCWD, dst_b, RENAME_NOREPLACE)
    if rc != 0:
        err = ctypes.get_errno()
        sys.stderr.write("atomic_move_excl failed (%s -> %s): %s\n" % (sys.argv[1], sys.argv[2], os.strerror(err)))
        sys.exit(1)
    sys.exit(0)
else:
    sys.stderr.write("Error: unsupported OS '%s'; kernel-atomic exclusive rename is required.\n" % sysname)
    sys.exit(1)
PYEOF
}

# Upfront prerequisite check (runs before mutations and in --dry-run) (R3-B1).
check_exclusive_rename_prereq() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Error: python3 is required for kernel-atomic exclusive moves (macOS renameatx_np / Linux renameat2); aborting without modifying any files." >&2
    exit 1
  fi

  if ! python3 - <<'PYEOF'
import ctypes, platform, sys

sysname = platform.system()
if sysname == "Darwin":
    libc = ctypes.CDLL("libc.dylib", use_errno=True)
    if not hasattr(libc, "renameatx_np"):
        sys.stderr.write("Error: macOS libc.renameatx_np symbol is unavailable.\n")
        sys.exit(1)
elif sysname == "Linux":
    libc = ctypes.CDLL(None, use_errno=True)
    if not hasattr(libc, "renameat2"):
        sys.stderr.write("Error: Linux libc.renameat2 symbol is unavailable.\n")
        sys.exit(1)
else:
    sys.stderr.write("Error: unsupported OS '%s'; kernel-atomic exclusive rename is required.\n" % sysname)
    sys.exit(1)
PYEOF
  then
    echo "Error: kernel-atomic exclusive rename prerequisite check failed; aborting without modifying any files." >&2
    exit 1
  fi
}

# Live same-filesystem exclusive-rename probe inside the lock BEFORE any live mutation (R3-B1):
# Verifies both (a) exclusive move onto a vacant path succeeds and (b) exclusive move onto
# an existing directory or symlink fails closed without replacing or nesting.
probe_exclusive_rename_fs() {
  PROBE_DIR="$(mktemp -d "${TARGET_DIR}/.justplan-probe.XXXXXX")"
  local src_ok="${PROBE_DIR}/src_ok"
  local dst_ok="${PROBE_DIR}/dst_ok"
  local src_busy="${PROBE_DIR}/src_busy"
  local existing="${PROBE_DIR}/existing"
  local sym_existing="${PROBE_DIR}/sym_existing"

  mkdir -- "${src_ok}" "${src_busy}" "${existing}"
  ln -s -- "${existing}" "${sym_existing}"

  if ! atomic_move_excl "${src_ok}" "${dst_ok}" 2>/dev/null \
    || [[ ! -d "${dst_ok}" ]] \
    || path_exists "${src_ok}"; then
    echo "Error: target filesystem at '${TARGET_DIR}' failed exclusive-rename probe (vacant destination); aborting before modifying live directories." >&2
    exit 1
  fi

  if atomic_move_excl "${src_busy}" "${existing}" 2>/dev/null \
    || [[ ! -d "${src_busy}" ]] \
    || ! is_dir_empty "${existing}"; then
    echo "Error: target filesystem at '${TARGET_DIR}' failed exclusive-rename probe (existing directory was not rejected); aborting before modifying live directories." >&2
    exit 1
  fi

  if atomic_move_excl "${src_busy}" "${sym_existing}" 2>/dev/null \
    || [[ ! -d "${src_busy}" ]] \
    || [[ ! -L "${sym_existing}" ]] \
    || ! is_dir_empty "${existing}"; then
    echo "Error: target filesystem at '${TARGET_DIR}' failed exclusive-rename probe (symlink destination was not rejected); aborting before modifying live directories." >&2
    exit 1
  fi

  rm -rf -- "${PROBE_DIR}"
  PROBE_DIR=""
}

check_target_safety() {
  local skill canon_dst

  if [[ -z "${TARGET_DIR}" || "${TARGET_DIR}" == "/" ]]; then
    echo "Error: refusing unsafe target directory '${TARGET_DIR}'." >&2
    exit 1
  fi

  if paths_overlap "${TARGET_DIR}" "${SCRIPT_DIR}" || paths_overlap "${TARGET_DIR}" "${SOURCE_SKILLS_DIR}"; then
    echo "Error: target directory overlaps source repository; refusing to proceed:" >&2
    echo "  target: ${TARGET_DIR}" >&2
    echo "  source: ${SCRIPT_DIR}" >&2
    exit 1
  fi

  for skill in "${SKILLS[@]}"; do
    canon_dst="$(canonicalize_path "${TARGET_DIR}/${skill}")" || {
      echo "Error: failed to resolve candidate destination '${TARGET_DIR}/${skill}'." >&2
      exit 1
    }
    if [[ "${canon_dst}" == "/" ]] \
      || paths_overlap "${canon_dst}" "${SCRIPT_DIR}" \
      || paths_overlap "${canon_dst}" "${SOURCE_SKILLS_DIR}"; then
      echo "Error: destination '${TARGET_DIR}/${skill}' (resolves to '${canon_dst}') overlaps source repository or root; refusing to proceed." >&2
      exit 1
    fi
  done
}

# Cooperating-writer lock serialization (serializes concurrent install.sh runs,
# not arbitrary external filesystem writers).
acquire_lock() {
  LOCK_DIR="${TARGET_DIR}/${LOCK_NAME}"
  if ! mkdir -- "${LOCK_DIR}" 2>/dev/null; then
    echo "Error: another justplan install/uninstall is in progress (lock exists: ${LOCK_DIR})." >&2
    echo "If a previous run crashed abnormally, verify no process is running and remove '${LOCK_DIR}'." >&2
    exit 1
  fi
  LOCK_ACQUIRED=1
}

# Filesystem-reconciled rollback for install (R2-B1 + R2-B2):
# Inspects actual disk state across all 5 whitelisted skills instead of trusting
# post-move arrays, never blindly removes third-party replacements/symlinks,
# and restores originals via atomic_move_excl.
rollback_install() {
  local rc=0
  local skill dst bak

  echo "Rolling back install changes in ${TARGET_DIR}..." >&2

  for skill in "${SKILLS[@]}"; do
    dst="${TARGET_DIR}/${skill}"
    bak="${BACKUP_DIR}/${skill}"

    if [[ -n "${BACKUP_DIR}" ]] && path_exists "${bak}"; then
      if path_exists "${dst}"; then
        if is_our_promoted_dir "${dst}" "${skill}"; then
          if ! rm -rf -- "${dst}"; then
            echo "Rollback error: failed to remove promoted '${dst}'; preserving backup." >&2
            rc=1
            continue
          fi
        else
          echo "Rollback error: '${dst}' is occupied by an unexpected path/symlink; refusing to overwrite and preserving backup." >&2
          rc=1
          continue
        fi
      fi
      if ! atomic_move_excl "${bak}" "${dst}"; then
        echo "Rollback error: failed to restore backup '${bak}' -> '${dst}'." >&2
        rc=1
      fi
    elif path_exists "${dst}" && is_our_promoted_dir "${dst}" "${skill}"; then
      if ! rm -rf -- "${dst}"; then
        echo "Rollback error: failed to remove freshly promoted '${dst}'." >&2
        rc=1
      fi
    fi
  done

  if [[ ${rc} -eq 0 ]]; then
    echo "Rollback complete: previous state restored." >&2
  fi
  return "${rc}"
}

# Filesystem-reconciled rollback for uninstall (R2-B1 + R2-B2):
# Restores every skill actually present in TRASH_DIR via atomic_move_excl.
rollback_uninstall() {
  local rc=0
  local skill dst trash_dst

  echo "Rolling back uninstall changes in ${TARGET_DIR}..." >&2

  for skill in "${SKILLS[@]}"; do
    dst="${TARGET_DIR}/${skill}"
    trash_dst="${TRASH_DIR}/${skill}"

    if [[ -n "${TRASH_DIR}" ]] && path_exists "${trash_dst}"; then
      if path_exists "${dst}"; then
        echo "Rollback error: '${dst}' is already occupied; refusing to overwrite and preserving trash." >&2
        rc=1
        continue
      fi
      if ! atomic_move_excl "${trash_dst}" "${dst}"; then
        echo "Rollback error: failed to restore '${trash_dst}' -> '${dst}'." >&2
        rc=1
      fi
    fi
  done

  if [[ ${rc} -eq 0 ]]; then
    echo "Rollback complete: all previously moved directories restored." >&2
  fi
  return "${rc}"
}

# Defer signals during critical transaction sections and rollback (R2-B1).
on_signal() {
  local sig="$1"
  SIGNAL_RECEIVED="${sig}"
  if [[ ${IN_ROLLBACK} -eq 1 ]]; then
    return 0
  fi
  if [[ ${ROLLBACK_NEEDED} -eq 1 ]]; then
    echo "Interrupted by ${sig}; finishing current step and rolling back..." >&2
    return 0
  fi
  echo "Interrupted by ${sig}; aborting..." >&2
  if [[ "${sig}" == "TERM" ]]; then
    exit 143
  fi
  exit 130
}

on_exit() {
  local exit_code=$?
  # Ignore further INT/TERM while rollback and cleanup complete cleanly (R2-B1).
  trap '' INT TERM
  trap - EXIT
  IN_ROLLBACK=1

  local rollback_failed=0
  local rollback_ran=0
  if [[ ${ROLLBACK_NEEDED} -eq 1 ]]; then
    set +e
    rollback_ran=1
    if [[ "${ROLLBACK_MODE}" == "install" ]]; then
      rollback_install || rollback_failed=1
    elif [[ "${ROLLBACK_MODE}" == "uninstall" ]]; then
      rollback_uninstall || rollback_failed=1
    fi
    ROLLBACK_NEEDED=0
  fi

  # Probe & staging dirs hold only ephemeral test/source files; always safe to clean.
  if [[ -n "${PROBE_DIR}" && -d "${PROBE_DIR}" ]]; then
    rm -rf -- "${PROBE_DIR}" 2>/dev/null || true
  fi
  if [[ -n "${STAGE_DIR}" && -d "${STAGE_DIR}" ]]; then
    rm -rf -- "${STAGE_DIR}" 2>/dev/null || true
  fi

  # On abnormal/rollback exit, NEVER delete BACKUP_DIR or TRASH_DIR unless verified EMPTY (R2-B1).
  if [[ ${exit_code} -eq 0 && ${rollback_ran} -eq 0 && ${rollback_failed} -eq 0 ]]; then
    if [[ -n "${BACKUP_DIR}" && -d "${BACKUP_DIR}" ]]; then
      rm -rf -- "${BACKUP_DIR}" 2>/dev/null || true
    fi
    if [[ -n "${TRASH_DIR}" && -d "${TRASH_DIR}" ]]; then
      rm -rf -- "${TRASH_DIR}" 2>/dev/null || true
    fi
  else
    if [[ -n "${BACKUP_DIR}" && -d "${BACKUP_DIR}" ]]; then
      if is_dir_empty "${BACKUP_DIR}"; then
        rmdir -- "${BACKUP_DIR}" 2>/dev/null || true
      else
        echo "CRITICAL: rollback incomplete or aborted with unrestored backups; preserved directory: ${BACKUP_DIR}" >&2
        rollback_failed=1
      fi
    fi
    if [[ -n "${TRASH_DIR}" && -d "${TRASH_DIR}" ]]; then
      if is_dir_empty "${TRASH_DIR}"; then
        rmdir -- "${TRASH_DIR}" 2>/dev/null || true
      else
        echo "CRITICAL: rollback incomplete or aborted with unrestored directories; preserved trash: ${TRASH_DIR}" >&2
        rollback_failed=1
      fi
    fi
    if [[ ${rollback_failed} -ne 0 && ${exit_code} -eq 0 ]]; then
      exit_code=1
    fi
  fi

  if [[ ${LOCK_ACQUIRED} -eq 1 && -n "${LOCK_DIR}" ]]; then
    rmdir -- "${LOCK_DIR}" 2>/dev/null || true
    LOCK_ACQUIRED=0
  fi

  exit "${exit_code}"
}

trap on_exit EXIT
trap 'on_signal INT' INT
trap 'on_signal TERM' TERM

# Parse CLI arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    install)
      set_action "install"
      shift
      ;;
    uninstall|--uninstall)
      set_action "uninstall"
      shift
      ;;
    --agent)
      if [[ $# -lt 2 ]] || is_flag_like_target "$2"; then
        echo "Error: --agent requires a valid preset name (agents, antigravity, claude, codex, cursor, project)." >&2
        exit 1
      fi
      AGENT_PRESET="$2"
      TARGET_DIR="$(resolve_agent_target "${AGENT_PRESET}")"
      shift 2
      ;;
    --agent=*)
      AGENT_PRESET="${1#--agent=}"
      if is_flag_like_target "${AGENT_PRESET}"; then
        echo "Error: --agent requires a valid preset name (agents, antigravity, claude, codex, cursor, project)." >&2
        exit 1
      fi
      TARGET_DIR="$(resolve_agent_target "${AGENT_PRESET}")"
      shift
      ;;
    --target)
      if [[ $# -lt 2 ]] || is_flag_like_target "$2"; then
        echo "Error: --target requires a valid directory path (not missing, empty, or a flag)." >&2
        exit 1
      fi
      TARGET_DIR="$2"
      TARGET_SET_BY_CLI=1
      shift 2
      ;;
    --target=*)
      TARGET_DIR="${1#--target=}"
      if is_flag_like_target "${TARGET_DIR}"; then
        echo "Error: --target requires a valid directory path (not empty or a flag)." >&2
        exit 1
      fi
      TARGET_SET_BY_CLI=1
      shift
      ;;
    --force)
      FORCE=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown argument '$1'." >&2
      echo "Run '$(basename -- "$0") --help' for usage." >&2
      exit 1
      ;;
  esac
done

ACTION="${ACTION:-install}"

if [[ ${TARGET_SET_BY_CLI} -eq 1 && -n "${AGENT_PRESET}" ]]; then
  echo "Error: --target and --agent cannot be used together." >&2
  exit 1
fi

# Canonicalize source and target paths BEFORE any safety check or dry-run (B2, R1).
SCRIPT_DIR="$(canonicalize_path "${RAW_SCRIPT_DIR}")" || {
  echo "Error: failed to canonicalize script directory '${RAW_SCRIPT_DIR}'." >&2
  exit 1
}
SOURCE_SKILLS_DIR="$(canonicalize_path "${SCRIPT_DIR}/skills")" || {
  echo "Error: failed to canonicalize source skills directory." >&2
  exit 1
}

if [[ -z "${TARGET_DIR}" ]]; then
  echo "Error: target directory must not be empty." >&2
  exit 1
fi

TARGET_DIR="$(canonicalize_path "${TARGET_DIR}")" || {
  echo "Error: failed to canonicalize target directory." >&2
  exit 1
}

check_target_safety
check_exclusive_rename_prereq

do_install() {
  local missing_sources=()
  local conflicts=()
  local skill src dst staged bak mode
  local planned_msgs=()

  # Pre-flight 1: verify all 5 source SKILL.md files exist and are readable.
  for skill in "${SKILLS[@]}"; do
    src="${SOURCE_SKILLS_DIR}/${skill}/SKILL.md"
    if [[ ! -f "${src}" || ! -r "${src}" ]]; then
      missing_sources+=("${src}")
    fi
  done

  if [[ ${#missing_sources[@]} -gt 0 ]]; then
    echo "Error: missing or unreadable source SKILL.md file(s); aborting without modifying target:" >&2
    for src in "${missing_sources[@]}"; do
      echo "  - ${src}" >&2
    done
    exit 1
  fi

  # Pre-flight 2: ensure TARGET_DIR is not an existing non-directory path.
  if path_exists "${TARGET_DIR}" && [[ ! -d "${TARGET_DIR}" ]]; then
    echo "Error: target path exists and is not a directory: ${TARGET_DIR}" >&2
    exit 1
  fi

  if [[ ${DRY_RUN} -eq 1 ]]; then
    for skill in "${SKILLS[@]}"; do
      dst="${TARGET_DIR}/${skill}"
      if path_exists "${dst}" && ! is_managed_skill_dir "${dst}" "${skill}"; then
        conflicts+=("${dst}")
      fi
    done

    if [[ ${#conflicts[@]} -gt 0 && ${FORCE} -eq 0 ]]; then
      echo "Error: unmanaged conflict(s) detected in target directory; aborting without modifying any files:" >&2
      for dst in "${conflicts[@]}"; do
        echo "  - ${dst} (not a valid justplan-managed skill directory)" >&2
      done
      echo "Back up or remove the conflicting path(s), or re-run with --force to overwrite." >&2
      exit 1
    fi

    echo "[dry-run] Target directory: ${TARGET_DIR}"
    for skill in "${SKILLS[@]}"; do
      dst="${TARGET_DIR}/${skill}"
      if ! path_exists "${dst}"; then
        echo "  [dry-run] install   ${dst}"
      elif is_managed_skill_dir "${dst}" "${skill}"; then
        echo "  [dry-run] update    ${dst}"
      else
        echo "  [dry-run] overwrite ${dst} (--force)"
      fi
    done
    return 0
  fi

  # Create target directory if needed, then serialize cooperating runs with lock.
  if ! path_exists "${TARGET_DIR}"; then
    mkdir -p -- "${TARGET_DIR}"
  fi
  acquire_lock

  # Re-check overlap, filesystem exclusive-rename capability, and conflicts inside the lock.
  check_target_safety
  probe_exclusive_rename_fs

  for skill in "${SKILLS[@]}"; do
    dst="${TARGET_DIR}/${skill}"
    if path_exists "${dst}" && ! is_managed_skill_dir "${dst}" "${skill}"; then
      conflicts+=("${dst}")
    fi
  done

  if [[ ${#conflicts[@]} -gt 0 && ${FORCE} -eq 0 ]]; then
    echo "Error: unmanaged conflict(s) detected in target directory; aborting without modifying any files:" >&2
    for dst in "${conflicts[@]}"; do
      echo "  - ${dst} (not a valid justplan-managed skill directory)" >&2
    done
    echo "Back up or remove the conflicting path(s), or re-run with --force to overwrite." >&2
    exit 1
  fi

  # Phase 1: Stage and verify all 5 replacements on the same filesystem before touching live dirs.
  STAGE_DIR="$(mktemp -d "${TARGET_DIR}/.justplan-stage.XXXXXX")"
  for skill in "${SKILLS[@]}"; do
    src="${SOURCE_SKILLS_DIR}/${skill}/SKILL.md"
    staged="${STAGE_DIR}/${skill}"
    mkdir -p -- "${staged}"
    cp -- "${src}" "${staged}/SKILL.md"
    write_marker "${staged}" "${skill}"
    if ! cmp -s -- "${src}" "${staged}/SKILL.md" || ! is_our_promoted_dir "${staged}" "${skill}"; then
      echo "Error: staged file or marker verification failed for '${skill}'; aborting before modifying live directories." >&2
      exit 1
    fi
  done

  # Phase 2: Sequential backup & exclusive promotion with filesystem-reconciled rollback (R2-B1 + R2-B2).
  BACKUP_DIR="$(mktemp -d "${TARGET_DIR}/.justplan-backup.XXXXXX")"
  ROLLBACK_MODE="install"
  ROLLBACK_NEEDED=1

  for skill in "${SKILLS[@]}"; do
    check_signal

    src="${SOURCE_SKILLS_DIR}/${skill}/SKILL.md"
    dst="${TARGET_DIR}/${skill}"
    staged="${STAGE_DIR}/${skill}"
    bak="${BACKUP_DIR}/${skill}"

    # Immediate pre-mutation ownership, symlink & overlap re-validation inside lock.
    if [[ -L "${dst}" ]]; then
      check_target_safety
    fi
    if path_exists "${dst}"; then
      if is_managed_skill_dir "${dst}" "${skill}"; then
        mode="update"
      elif [[ ${FORCE} -eq 1 ]]; then
        mode="overwrite"
      else
        echo "Error: '${dst}' changed to an unmanaged directory or symlink before swap; rolling back." >&2
        exit 1
      fi
      atomic_move_excl "${dst}" "${bak}"
      check_signal
    else
      mode="install"
    fi

    # Exclusive exact-path promotion: fails with EEXIST if anything (incl. a symlink) appeared at dst.
    atomic_move_excl "${staged}" "${dst}"
    check_signal

    if ! is_our_promoted_dir "${dst}" "${skill}"; then
      echo "Error: post-install verification failed for '${dst}'; rolling back." >&2
      exit 1
    fi

    planned_msgs+=("$(printf "  [%-9s] %s" "${mode}" "${dst}")")
  done

  check_signal

  # All 5 skills promoted and verified; commit by disabling rollback.
  ROLLBACK_NEEDED=0

  echo "Installing justplan 5-Skill suite to: ${TARGET_DIR}"
  for dst in "${planned_msgs[@]}"; do
    echo "${dst}"
  done
  echo "Done: installed 5 justplan skills into ${TARGET_DIR}."
  case "${AGENT_PRESET}" in
    codex)
      echo "Verify: open Codex CLI and run '/skills' or type '\$justplan-init 为这个项目制定计划'."
      ;;
    claude)
      echo "Verify: open Claude Code in your project and type '/justplan-init 为这个项目制定计划'."
      ;;
    antigravity)
      echo "Verify: open Antigravity in your project and type '/justplan-init 为这个项目制定计划'."
      ;;
    cursor)
      echo "Verify: open Cursor and prompt '使用 justplan-init 为这个项目制定计划'."
      ;;
    project)
      echo "Verify: open your project in any agent supporting .agents/skills and prompt '使用 justplan-init 为这个项目制定计划'."
      ;;
    *)
      echo "First prompt: '/justplan-init 为这个项目制定计划' (or '\$justplan-init ...' in Codex / '使用 justplan-init ...' in any agent)."
      ;;
  esac
}

do_uninstall() {
  local managed_skills=()
  local unmanaged_skills=()
  local skills_to_remove=()
  local removed_msgs=()
  local skill dst trash_dst

  if path_exists "${TARGET_DIR}" && [[ ! -d "${TARGET_DIR}" ]]; then
    echo "Error: target path exists and is not a directory: ${TARGET_DIR}" >&2
    exit 1
  fi

  if ! path_exists "${TARGET_DIR}"; then
    echo "Target directory does not exist: ${TARGET_DIR} (nothing to uninstall)."
    return 0
  fi

  if [[ ${DRY_RUN} -eq 0 ]]; then
    acquire_lock
    check_target_safety
    probe_exclusive_rename_fs
  fi

  # Pre-flight: scan all 5 whitelisted paths before removing anything.
  for skill in "${SKILLS[@]}"; do
    dst="${TARGET_DIR}/${skill}"
    if path_exists "${dst}"; then
      if is_managed_skill_dir "${dst}" "${skill}"; then
        managed_skills+=("${skill}")
      else
        unmanaged_skills+=("${skill}")
      fi
    fi
  done

  if [[ ${#unmanaged_skills[@]} -gt 0 && ${FORCE} -eq 0 ]]; then
    echo "Warning: refusing to remove unmanaged whitelisted path(s); no directories were deleted:" >&2
    for skill in "${unmanaged_skills[@]}"; do
      echo "  - ${TARGET_DIR}/${skill} (not a valid justplan-managed skill directory)" >&2
    done
    echo "Inspect or remove them manually, or re-run with --force if you intend to delete them." >&2
    exit 1
  fi

  if [[ ${#managed_skills[@]} -gt 0 ]]; then
    for skill in "${managed_skills[@]}"; do
      skills_to_remove+=("${skill}")
    done
  fi

  if [[ ${FORCE} -eq 1 && ${#unmanaged_skills[@]} -gt 0 ]]; then
    for skill in "${unmanaged_skills[@]}"; do
      skills_to_remove+=("${skill}")
    done
  fi

  if [[ ${#skills_to_remove[@]} -eq 0 ]]; then
    echo "Nothing to uninstall in ${TARGET_DIR} (no justplan skills found)."
    return 0
  fi

  if [[ ${DRY_RUN} -eq 1 ]]; then
    echo "[dry-run] Target directory: ${TARGET_DIR}"
    for skill in "${skills_to_remove[@]}"; do
      dst="${TARGET_DIR}/${skill}"
      if is_managed_skill_dir "${dst}" "${skill}"; then
        echo "  [dry-run] remove ${dst}"
      else
        echo "  [dry-run] remove ${dst} (--force, unmanaged)"
      fi
    done
    return 0
  fi

  # Recoverable uninstall (R2-B1 + R2-B2): move all matching dirs to same-FS trash via
  # atomic_move_excl first; roll back from disk if any check/move/signal fails;
  # delete trash only after all moves succeed.
  TRASH_DIR="$(mktemp -d "${TARGET_DIR}/.justplan-trash.XXXXXX")"
  ROLLBACK_MODE="uninstall"
  ROLLBACK_NEEDED=1

  for skill in "${skills_to_remove[@]}"; do
    check_signal

    dst="${TARGET_DIR}/${skill}"
    trash_dst="${TRASH_DIR}/${skill}"

    if ! path_exists "${dst}"; then
      continue
    fi

    if [[ -L "${dst}" ]]; then
      check_target_safety
    fi

    # Immediate pre-mutation ownership re-validation inside lock.
    if is_managed_skill_dir "${dst}" "${skill}"; then
      atomic_move_excl "${dst}" "${trash_dst}"
      check_signal
      removed_msgs+=("  [removed] ${dst}")
    elif [[ ${FORCE} -eq 1 ]]; then
      atomic_move_excl "${dst}" "${trash_dst}"
      check_signal
      removed_msgs+=("  [removed] ${dst} (--force)")
    else
      echo "Error: '${dst}' changed to an unmanaged directory or symlink before removal; rolling back." >&2
      exit 1
    fi
  done

  check_signal

  # All moves succeeded; commit uninstall by disabling rollback and deleting trash dir.
  ROLLBACK_NEEDED=0
  rm -rf -- "${TRASH_DIR}"
  TRASH_DIR=""

  echo "Uninstalling justplan skills from: ${TARGET_DIR}"
  if [[ ${#removed_msgs[@]} -gt 0 ]]; then
    for dst in "${removed_msgs[@]}"; do
      echo "${dst}"
    done
  fi
  echo "Done: removed ${#removed_msgs[@]} justplan skill(s). Other skills were untouched."
}

case "${ACTION}" in
  install)
    do_install
    ;;
  uninstall)
    do_uninstall
    ;;
esac
