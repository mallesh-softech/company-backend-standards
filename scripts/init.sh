#!/usr/bin/env bash
#
# init.sh — Install company backend standards into a Spring Boot project.
#
# Installs standards for both Cursor and GitHub Copilot.
#
# Usage:
#   ./init.sh [target-directory]
#   ./init.sh --force [target-directory]
#
# Options:
#   --force   Overwrite existing standards and rules files.
#
# Examples:
#   ./init.sh                          # Install into current directory
#   ./init.sh /path/to/candidate-service
#   ./init.sh --force .                # Force reinstall in current directory
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

FORCE=false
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
        --help|-h)
            sed -n '2,16p' "$0" | sed 's/^# \?//'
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
info()  { echo "[INFO]  $*"; }
warn()  { echo "[WARN]  $*"; }
error() { echo "[ERROR] $*" >&2; }

copy_file() {
    local src="$1"
    local dest="$2"

    if [[ -f "${dest}" && "${FORCE}" != "true" ]]; then
        warn "Skipping (already exists): ${dest}"
        return 0
    fi

    cp "${src}" "${dest}"
    info "Installed: ${dest}"
}

# ---------------------------------------------------------------------------
# Validate source files
# ---------------------------------------------------------------------------
if [[ ! -d "${STANDARDS_SRC}" ]]; then
    error "Standards directory not found: ${STANDARDS_SRC}"
    error "Run this script from the company-backend-standards repository."
    exit 1
fi

for template in "${REQUIRED_TEMPLATES[@]}"; do
    if [[ ! -f "${template}" ]]; then
        error "Template not found: ${template}"
        exit 1
    fi
done

STANDARDS_COUNT=$(find "${STANDARDS_SRC}" -maxdepth 1 -name '*.md' | wc -l)
if [[ "${STANDARDS_COUNT}" -eq 0 ]]; then
    error "No standards files found in ${STANDARDS_SRC}"
    exit 1
fi

# ---------------------------------------------------------------------------
# Create directories
# ---------------------------------------------------------------------------
info "Installing company backend standards into: ${TARGET_DIR}"
info "Repository root: ${REPO_ROOT}"

for dir in "${TARGET_DIRS[@]}"; do
    mkdir -p "${TARGET_DIR}/${dir}"
    info "Created directory: ${TARGET_DIR}/${dir}"
done

# ---------------------------------------------------------------------------
# Copy standards files (shared by Cursor and Copilot)
# ---------------------------------------------------------------------------
info "Copying standards files..."
for src_file in "${STANDARDS_SRC}"/*.md; do
    filename="$(basename "${src_file}")"
    copy_file "${src_file}" "${TARGET_DIR}/${AI_STANDARDS_DIR}/${filename}"
done

# ---------------------------------------------------------------------------
# Install Cursor, Copilot, and agent entry points
# ---------------------------------------------------------------------------
info "Installing AI tool entry points..."
for entry in "${TEMPLATE_INSTALLS[@]}"; do
    src_name="${entry%%|*}"
    dest_rel="${entry#*|}"
    copy_file "${TEMPLATES_SRC}/${src_name}" "${TARGET_DIR}/${dest_rel}"
done

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
info "Installation complete."
echo ""
info "Shared standards:      ${TARGET_DIR}/${AI_STANDARDS_DIR}/"
info "Cursor:                ${TARGET_DIR}/${CURSOR_RULES_DIR}/${CURSOR_RULE_FILE}"
info "GitHub Copilot:        ${TARGET_DIR}/${GITHUB_DIR}/${COPILOT_INSTRUCTIONS_FILE}"
info "GitHub Copilot (Java): ${TARGET_DIR}/${GITHUB_INSTRUCTIONS_DIR}/${SPRINGBOOT_INSTRUCTIONS_FILE}"
info "All agents:            ${TARGET_DIR}/${AGENTS_FILE}"
echo ""
info "Installed standards:"
for f in "${TARGET_DIR}/${AI_STANDARDS_DIR}"/*.md; do
    echo "  - $(basename "${f}")"
done
echo ""
info "Both Cursor and GitHub Copilot will read .ai-standards/ via their entry-point files."
info "To update standards later, run: ${SCRIPT_DIR}/update.sh ${TARGET_DIR}"
