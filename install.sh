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
LANG_CODE="zh"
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
  uninstall           Remove managed skills with trash/rollback; skip unmanaged paths
                      unless --force is supplied (skips are reported, not an error)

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
  --lang <zh|en>      Language of the skills to install (also supports --lang=<zh|en>):
                        zh -> skills/     (default, Chinese)
                        en -> skills-en/  (English)
                      Switching languages updates managed skills in place; existing plans/
                      markers are not migrated (finish active milestones or migrate first).
                      uninstall removes managed skills regardless of language.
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
    agents)      echo "${HOME}/.agents/skills" ;;
    antigravity) echo "${HOME}/.gemini/config/skills" ;;
    claude)      echo "${HOME}/.claude/skills" ;;
    codex)       echo "${HOME}/.codex/skills" ;;
    cursor)      echo "${HOME}/.cursor/skills" ;;
    project)     echo "${PWD}/.agents/skills" ;;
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

# Two paths overlap if either is a lexical prefix of the other, OR if they (or any
# existing ancestor on either side) are the same filesystem object. The identity
# walk catches case-insensitive aliases (e.g. ../JUSTPLAN/skills-en on macOS) and
# symlinked ancestors that pure string comparison misses.
paths_overlap() {
  local a="$1"
  local b="$2"
  local cur

  if [[ "${a}" == "${b}" || "${a}" == "${b}/"* || "${b}" == "${a}/"* ]]; then
    return 0
  fi

  # Walk a's existing ancestors upward; never test '/' against anything.
  cur="${a}"
  while [[ -n "${cur}" && "${cur}" != "/" ]]; do
    if [[ "${cur}" -ef "${b}" ]]; then
      return 0
    fi
    cur="${cur%/*}"
    if [[ -z "${cur}" ]]; then
      cur="/"
    fi
  done

  # Same walk from b toward a.
  cur="${b}"
  while [[ -n "${cur}" && "${cur}" != "/" ]]; do
    if [[ "${cur}" -ef "${a}" ]]; then
      return 0
    fi
    cur="${cur%/*}"
    if [[ -z "${cur}" ]]; then
      cur="/"
    fi
  done

  return 1
}

# True if "$1" overlaps any source root: the repository itself and BOTH language
# skill trees, regardless of the selected --lang.
overlaps_source_roots() {
  local path="$1"
  local root
  for root in "${SCRIPT_DIR}" "${ZH_SKILLS_DIR}" "${EN_SKILLS_DIR}" "${SOURCE_SKILLS_DIR}"; do
    if paths_overlap "${path}" "${root}"; then
      return 0
    fi
  done
  return 1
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
lang=${LANG_CODE}
run_id=${RUN_ID}
EOF
}

# One platform dispatch for symbol checks and exact-path exclusive moves.
# No symlink following, directory nesting, or non-atomic fallback is permitted.
exclusive_rename() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Error: python3 is required for kernel-atomic exclusive moves; aborting." >&2
    return 1
  fi

  python3 - "$@" <<'PYEOF'
import ctypes, os, platform, sys

mode = sys.argv[1]
sysname = platform.system()
if sysname == "Darwin":
    libc = ctypes.CDLL("libc.dylib", use_errno=True)
    symbol, at_fdcwd, flags = "renameatx_np", -2, 0x00000004  # RENAME_EXCL
elif sysname == "Linux":
    libc = ctypes.CDLL(None, use_errno=True)
    symbol, at_fdcwd, flags = "renameat2", -100, 1  # RENAME_NOREPLACE
else:
    sys.exit("Error: unsupported OS '%s'; kernel-atomic exclusive rename is required." % sysname)
if not hasattr(libc, symbol):
    sys.exit("Error: libc.%s is unavailable; refusing non-atomic move." % symbol)
if mode == "check":
    sys.exit(0)
if mode != "move" or len(sys.argv) != 4:
    sys.exit("Error: invalid exclusive-rename request.")
fn = getattr(libc, symbol)
fn.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
fn.restype = ctypes.c_int
src, dst = sys.argv[2:4]
if fn(at_fdcwd, os.fsencode(src), at_fdcwd, os.fsencode(dst), flags) != 0:
    err = ctypes.get_errno()
    sys.exit("atomic_move_excl failed (%s -> %s): %s" % (src, dst, os.strerror(err)))
PYEOF
}

atomic_move_excl() {
  exclusive_rename move "$1" "$2"
}

# Read-only prerequisite check also runs for --dry-run; the live probe stays in-lock.
check_exclusive_rename_prereq() {
  if ! exclusive_rename check; then
    echo "Error: kernel-atomic exclusive rename prerequisite check failed; aborting without modifying any files." >&2
    exit 1
  fi
}

# Live same-filesystem exclusive-rename probe inside the lock BEFORE any live mutation:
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

  if overlaps_source_roots "${TARGET_DIR}"; then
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
    if [[ "${canon_dst}" == "/" ]] || overlaps_source_roots "${canon_dst}"; then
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

# Reconcile disk state: remove only our promotions, restore originals exclusively.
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

# Restore every skill actually in trash, exclusively; never overwrite a replacement.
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

# Defer signals during critical transaction sections and rollback.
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
  # Ignore further INT/TERM while rollback and cleanup complete cleanly.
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

  # Ephemeral dirs contain only probe/source files; data-bearing dirs need recovery checks.
  local cleanup_dir
  for cleanup_dir in "${PROBE_DIR}" "${STAGE_DIR}"; do
    if [[ -n "${cleanup_dir}" && -d "${cleanup_dir}" ]]; then
      rm -rf -- "${cleanup_dir}" 2>/dev/null || true
    fi
  done
  for cleanup_dir in "${BACKUP_DIR}" "${TRASH_DIR}"; do
    if [[ -z "${cleanup_dir}" || ! -d "${cleanup_dir}" ]]; then
      continue
    fi
    if [[ ${exit_code} -eq 0 && ${rollback_ran} -eq 0 && ${rollback_failed} -eq 0 ]]; then
      rm -rf -- "${cleanup_dir}" 2>/dev/null || true
    elif is_dir_empty "${cleanup_dir}"; then
      rmdir -- "${cleanup_dir}" 2>/dev/null || true
    else
      echo "CRITICAL: rollback incomplete or aborted with unrestored data; preserved directory: ${cleanup_dir}" >&2
      rollback_failed=1
    fi
  done
  if [[ ${rollback_failed} -ne 0 && ${exit_code} -eq 0 ]]; then
    exit_code=1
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
    --agent|--agent=*|--target|--target=*)
      option="${1%%=*}"
      if [[ "$1" == *=* ]]; then
        option_value="${1#*=}"
        shift
      else
        if [[ $# -lt 2 ]]; then
          echo "Error: ${option} requires a value." >&2
          exit 1
        fi
        option_value="$2"
        shift 2
      fi
      if is_flag_like_target "${option_value}"; then
        echo "Error: ${option} requires a valid value (not missing, empty, or a flag)." >&2
        exit 1
      fi
      if [[ "${option}" == "--agent" ]]; then
        AGENT_PRESET="${option_value}"
        TARGET_DIR="$(resolve_agent_target "${AGENT_PRESET}")"
      else
        TARGET_DIR="${option_value}"
        TARGET_SET_BY_CLI=1
      fi
      ;;
    --lang|--lang=*)
      option="${1%%=*}"
      if [[ "$1" == *=* ]]; then
        option_value="${1#*=}"
        shift
      else
        if [[ $# -lt 2 ]]; then
          echo "Error: ${option} requires a value." >&2
          exit 1
        fi
        option_value="$2"
        shift 2
      fi
      if is_flag_like_target "${option_value}"; then
        echo "Error: ${option} requires a valid value (not missing, empty, or a flag)." >&2
        exit 1
      fi
      case "${option_value}" in
        zh|en) LANG_CODE="${option_value}" ;;
        *)
          echo "Error: unsupported --lang value '${option_value}'; expected 'zh' or 'en'." >&2
          exit 1
          ;;
      esac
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

# Canonicalize source and target paths BEFORE any safety check or dry-run.
SCRIPT_DIR="$(canonicalize_path "${RAW_SCRIPT_DIR}")" || {
  echo "Error: failed to canonicalize script directory '${RAW_SCRIPT_DIR}'." >&2
  exit 1
}
case "${LANG_CODE}" in
  en) SOURCE_SKILLS_SUBDIR="skills-en" ;;
  *)  SOURCE_SKILLS_SUBDIR="skills" ;;
esac
# Both language trees are protected source roots, whichever one --lang selects.
ZH_SKILLS_DIR="$(canonicalize_path "${SCRIPT_DIR}/skills")" || {
  echo "Error: failed to canonicalize Chinese skills directory." >&2
  exit 1
}
EN_SKILLS_DIR="$(canonicalize_path "${SCRIPT_DIR}/skills-en")" || {
  echo "Error: failed to canonicalize English skills directory." >&2
  exit 1
}
SOURCE_SKILLS_DIR="$(canonicalize_path "${SCRIPT_DIR}/${SOURCE_SKILLS_SUBDIR}")" || {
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

# Always rescan at the caller's checkpoint; never reuse an earlier conflict result.
scan_install_conflicts() {
  local conflicts=()
  local skill dst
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
}

do_install() {
  local missing_sources=()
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
    scan_install_conflicts

    echo "[dry-run] Target directory: ${TARGET_DIR} (lang: ${LANG_CODE})"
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

  scan_install_conflicts

  # Phase 1: Stage and verify all 5 replacements on the same filesystem before touching live dirs.
  STAGE_DIR="$(mktemp -d "${TARGET_DIR}/.justplan-stage.XXXXXX")"
  for skill in "${SKILLS[@]}"; do
    src="${SOURCE_SKILLS_DIR}/${skill}/SKILL.md"
    staged="${STAGE_DIR}/${skill}"
    mkdir -p -- "${staged}"
    cp -- "${src}" "${staged}/SKILL.md"
    write_marker "${staged}" "${skill}"
    if ! is_our_promoted_dir "${staged}" "${skill}"; then
      echo "Error: staged file or marker verification failed for '${skill}'; aborting before modifying live directories." >&2
      exit 1
    fi
  done

  # Phase 2: Sequential backup & exclusive promotion with filesystem-reconciled rollback.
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
  if [[ "${LANG_CODE}" == "en" ]]; then
    case "${AGENT_PRESET}" in
      codex) echo "Verify: open Codex CLI and run '/skills' or type '\$justplan-init Plan this project'." ;;
      claude|antigravity) echo "Verify: open ${AGENT_PRESET} in your project and type '/justplan-init Plan this project'." ;;
      cursor|project) echo "Verify: open your project in the selected agent and prompt 'Use justplan-init to plan this project'." ;;
      *) echo "First prompt: '/justplan-init Plan this project' (or '\$justplan-init ...' in Codex / 'Use justplan-init ...' in any agent)." ;;
    esac
  else
    case "${AGENT_PRESET}" in
      codex) echo "Verify: open Codex CLI and run '/skills' or type '\$justplan-init 为这个项目制定计划'." ;;
      claude|antigravity) echo "Verify: open ${AGENT_PRESET} in your project and type '/justplan-init 为这个项目制定计划'." ;;
      cursor|project) echo "Verify: open your project in the selected agent and prompt '使用 justplan-init 为这个项目制定计划'." ;;
      *) echo "First prompt: '/justplan-init 为这个项目制定计划' (or '\$justplan-init ...' in Codex / '使用 justplan-init ...' in any agent)." ;;
    esac
  fi
}

do_uninstall() {
  local managed_skills=()
  local unmanaged_skills=()
  local skills_to_remove=()
  local removed_msgs=()
  local skill dst trash_dst suffix
  local skipped_count=0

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
    skipped_count=${#unmanaged_skills[@]}
    echo "Warning: skipping unmanaged whitelisted path(s); --force is required to remove them:" >&2
    for skill in "${unmanaged_skills[@]}"; do
      dst="${TARGET_DIR}/${skill}"
      echo "  - ${dst} (unmanaged; left untouched)" >&2
      if [[ ${DRY_RUN} -eq 1 ]]; then
        echo "  [dry-run] skip ${dst} (unmanaged; requires --force)"
      fi
    done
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
    echo "Done: 0 managed skills removed in ${TARGET_DIR}; skipped ${skipped_count} unmanaged path(s)."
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
    echo "[dry-run] Would remove ${#skills_to_remove[@]} skill(s); skipped ${skipped_count} unmanaged path(s)."
    return 0
  fi

  # Exclusive moves to same-FS trash allow disk-reconciled rollback until all succeed.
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
    suffix=""
    if ! is_managed_skill_dir "${dst}" "${skill}"; then
      if [[ ${FORCE} -eq 0 ]]; then
        echo "Error: '${dst}' changed to an unmanaged directory or symlink before removal; rolling back." >&2
        exit 1
      fi
      suffix=" (--force)"
    fi
    atomic_move_excl "${dst}" "${trash_dst}"
    check_signal
    removed_msgs+=("  [removed] ${dst}${suffix}")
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
  echo "Done: removed ${#removed_msgs[@]} justplan skill(s); skipped ${skipped_count} unmanaged path(s). Other skills were untouched."
}

case "${ACTION}" in
  install) do_install ;;
  uninstall) do_uninstall ;;
esac
