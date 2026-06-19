#!/usr/bin/env bash
#
# update.sh — Update company backend standards in an existing Spring Boot project.
#
# Updates standards for both Cursor and GitHub Copilot.
#
# Usage:
#   ./update.sh [target-directory]
#   ./update.sh --force [target-directory]
#   ./update.sh --dry-run [target-directory]
#
# Options:
#   --force     Overwrite all existing standards and rules files.
#   --dry-run   Show what would be updated without making changes.
#
# Examples:
#   ./update.sh                          # Update current directory
#   ./update.sh /path/to/candidate-service
#   ./update.sh --force .                # Force overwrite all files
#   ./update.sh --dry-run .              # Preview changes
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

FORCE=false
DRY_RUN=false
TARGET_DIR=""

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
while [[ $# -gt 0 ]]; do
    case "$1" in
        --force|-f)
            FORCE=true
            shift
            ;;
        --dry-run|-n)
            DRY_RUN=true
            shift
            ;;
        --help|-h)
            sed -n '2,17p' "$0" | sed 's/^# \?//'
            exit 0
            ;;
        -*)
            echo "Error: Unknown option '$1'" >&2
            exit 1
            ;;
        *)
            TARGET_DIR="$1"
            shift
            ;;
    esac
done

if [[ -z "${TARGET_DIR}" ]]; then
    TARGET_DIR="$(pwd)"
fi

TARGET_DIR="$(cd "${TARGET_DIR}" && pwd)"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
info()    { echo "[INFO]  $*"; }
warn()    { echo "[WARN]  $*"; }
error()   { echo "[ERROR] $*" >&2; }

UPDATED=0
SKIPPED=0
ADDED=0

update_file() {
    local src="$1"
    local dest="$2"
    local filename
    filename="$(basename "${dest}")"

    if [[ ! -f "${dest}" ]]; then
        if [[ "${DRY_RUN}" == "true" ]]; then
            info "[DRY-RUN] Would add: ${dest}"
        else
            cp "${src}" "${dest}"
            info "Added: ${dest}"
        fi
        ADDED=$((ADDED + 1))
        return 0
    fi

    if cmp -s "${src}" "${dest}"; then
        info "Up to date: ${filename}"
        SKIPPED=$((SKIPPED + 1))
        return 0
    fi

    if [[ "${FORCE}" == "true" ]]; then
        if [[ "${DRY_RUN}" == "true" ]]; then
            info "[DRY-RUN] Would overwrite: ${dest}"
        else
            cp "${src}" "${dest}"
            info "Updated (forced): ${dest}"
        fi
        UPDATED=$((UPDATED + 1))
        return 0
    fi

    if [[ "${DRY_RUN}" == "true" ]]; then
        info "[DRY-RUN] Would update: ${dest}"
    else
        cp "${src}" "${dest}"
        info "Updated: ${dest}"
    fi
    UPDATED=$((UPDATED + 1))
}

# ---------------------------------------------------------------------------
# Validate
# ---------------------------------------------------------------------------
if [[ ! -d "${STANDARDS_SRC}" ]]; then
    error "Standards directory not found: ${STANDARDS_SRC}"
    exit 1
fi

if [[ ! -d "${TARGET_DIR}/${AI_STANDARDS_DIR}" ]]; then
    warn "Standards not installed in ${TARGET_DIR}."
    warn "Run init.sh first: ${SCRIPT_DIR}/init.sh ${TARGET_DIR}"
    exit 1
fi

# ---------------------------------------------------------------------------
# Ensure directories exist
# ---------------------------------------------------------------------------
if [[ "${DRY_RUN}" != "true" ]]; then
    for dir in "${TARGET_DIRS[@]}"; do
        mkdir -p "${TARGET_DIR}/${dir}"
    done
fi

# ---------------------------------------------------------------------------
# Update standards files
# ---------------------------------------------------------------------------
info "Updating standards in: ${TARGET_DIR}"
if [[ "${DRY_RUN}" == "true" ]]; then
    info "Dry-run mode — no files will be modified."
fi

for src_file in "${STANDARDS_SRC}"/*.md; do
    filename="$(basename "${src_file}")"
    update_file "${src_file}" "${TARGET_DIR}/${AI_STANDARDS_DIR}/${filename}"
done

# ---------------------------------------------------------------------------
# Update Cursor, Copilot, and agent entry points
# ---------------------------------------------------------------------------
for entry in "${TEMPLATE_INSTALLS[@]}"; do
    src_name="${entry%%|*}"
    dest_rel="${entry#*|}"
    update_file "${TEMPLATES_SRC}/${src_name}" "${TARGET_DIR}/${dest_rel}"
done

# ---------------------------------------------------------------------------
# Detect removed standards (files in target but not in source)
# ---------------------------------------------------------------------------
for dest_file in "${TARGET_DIR}/${AI_STANDARDS_DIR}"/*.md; do
    filename="$(basename "${dest_file}")"
    if [[ ! -f "${STANDARDS_SRC}/${filename}" ]]; then
        warn "Orphaned standard (no longer in repository): ${filename}"
        if [[ "${FORCE}" == "true" ]]; then
            if [[ "${DRY_RUN}" == "true" ]]; then
                info "[DRY-RUN] Would remove: ${dest_file}"
            else
                rm "${dest_file}"
                info "Removed orphaned: ${dest_file}"
            fi
        fi
    fi
done

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
info "Update complete."
info "  Added:   ${ADDED}"
info "  Updated: ${UPDATED}"
info "  Skipped: ${SKIPPED} (already up to date)"
echo ""
if [[ "${DRY_RUN}" == "true" ]]; then
    info "This was a dry run. Re-run without --dry-run to apply changes."
fi
