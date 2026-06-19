#!/usr/bin/env bash
# common.sh — Shared configuration for backend standards install scripts.
# Sourced by init.sh and update.sh. Do not execute directly.

# Repository paths (resolved relative to this file)
_COMMON_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[1]:-${BASH_SOURCE[0]}}")" && pwd)"
REPO_ROOT="$(cd "${_COMMON_SCRIPT_DIR}/.." && pwd)"
STANDARDS_SRC="${REPO_ROOT}/standards"
TEMPLATES_SRC="${REPO_ROOT}/templates"

# Target project paths (relative to TARGET_DIR)
AI_STANDARDS_DIR=".ai-standards"
CURSOR_RULES_DIR=".cursor/rules"
GITHUB_DIR=".github"
GITHUB_INSTRUCTIONS_DIR=".github/instructions"
AGENTS_FILE="AGENTS.md"
CURSOR_RULE_FILE="company.mdc"
COPILOT_INSTRUCTIONS_FILE="copilot-instructions.md"
SPRINGBOOT_INSTRUCTIONS_FILE="springboot.instructions.md"

# Template → destination map (source filename | relative destination path)
TEMPLATE_INSTALLS=(
    "${CURSOR_RULE_FILE}|${CURSOR_RULES_DIR}/${CURSOR_RULE_FILE}"
    "${COPILOT_INSTRUCTIONS_FILE}|${GITHUB_DIR}/${COPILOT_INSTRUCTIONS_FILE}"
    "${SPRINGBOOT_INSTRUCTIONS_FILE}|${GITHUB_INSTRUCTIONS_DIR}/${SPRINGBOOT_INSTRUCTIONS_FILE}"
    "${AGENTS_FILE}|${AGENTS_FILE}"
)

# Required template files (validated before install/update)
REQUIRED_TEMPLATES=(
    "${TEMPLATES_SRC}/${CURSOR_RULE_FILE}"
    "${TEMPLATES_SRC}/${COPILOT_INSTRUCTIONS_FILE}"
    "${TEMPLATES_SRC}/${SPRINGBOOT_INSTRUCTIONS_FILE}"
    "${TEMPLATES_SRC}/${AGENTS_FILE}"
)

# Directories to create in the target project
TARGET_DIRS=(
    "${AI_STANDARDS_DIR}"
    "${CURSOR_RULES_DIR}"
    "${GITHUB_DIR}"
    "${GITHUB_INSTRUCTIONS_DIR}"
)
