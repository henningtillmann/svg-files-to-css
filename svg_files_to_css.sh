#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'EOF'
SVG Files To CSS

Converts all .svg files in a directory into CSS classes with base64-encoded data URIs.

Usage:
  ./svg_files_to_css.sh [--verbose] <input-dir> [output-file]

Options:
  --verbose   Emit full CSS properties in every icon class (no shared base class)
  -h, --help  Show this help

Behavior:
  - If [output-file] is omitted, CSS is written to stdout.
  - Progress and warnings are written to stderr (so you can safely redirect stdout).

Examples:
  ./svg_files_to_css.sh ./svgs ./icons.css
  ./svg_files_to_css.sh ./svgs
  ./svg_files_to_css.sh --verbose ./svgs ./icons.css

Notes:
  - Only SVG files directly inside <input-dir> are processed (non-recursive).
  - Class names are generated as: .icon-<filename>
    (normalized to lower-case; invalid characters are replaced with '-')
  - Without --verbose, the script emits a shared base class ".icon" with default properties.
EOF
}

log() { printf '%s\n' "$*" >&2; }
err() { printf 'Error: %s\n' "$*" >&2; }

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    err "Required command not found: $1"
    return 1
  fi
}

sanitize_class_suffix() {
  local s="$1"
  printf '%s' "$s" \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E 's/[^a-z0-9_-]+/-/g; s/-+/-/g; s/^-+//; s/-+$//'
}

VERBOSE=false
INPUT_DIR=""
OUTPUT_FILE=""

# Parse args
if [[ $# -eq 0 ]]; then
  usage
  exit 1
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose)
      VERBOSE=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      err "Unknown option: $1"
      usage
      exit 1
      ;;
    *)
      if [[ -z "$INPUT_DIR" ]]; then
        INPUT_DIR="$1"
      elif [[ -z "$OUTPUT_FILE" ]]; then
        OUTPUT_FILE="$1"
      else
        err "Too many arguments."
        usage
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$INPUT_DIR" ]]; then
  err "Please provide an input directory."
  usage
  exit 1
fi

if [[ ! -d "$INPUT_DIR" ]]; then
  err "Input directory does not exist or is not a directory: $INPUT_DIR"
  exit 1
fi

require_cmd base64 || exit 2
require_cmd sed || exit 2
require_cmd tr || exit 2
require_cmd find || exit 2

# Decide output target.
# If output file is provided, write CSS there; otherwise write to stdout.
out_fd=1
if [[ -n "$OUTPUT_FILE" ]]; then
  : > "$OUTPUT_FILE"
  exec 3>"$OUTPUT_FILE"
  out_fd=3
fi

# Collect stable file list (non-recursive)
file_list="$(mktemp)"
cleanup() { rm -f "$file_list"; }
trap cleanup EXIT

find "$INPUT_DIR" -maxdepth 1 -type f -name "*.svg" -print0 > "$file_list"

# Count files
count=0
while IFS= read -r -d '' _; do
  count=$((count + 1))
done < "$file_list"

if [[ "$count" -eq 0 ]]; then
  err "No .svg files found in: $INPUT_DIR"
  exit 0
fi

log "Input directory: $INPUT_DIR"
if [[ -n "$OUTPUT_FILE" ]]; then
  log "Output file: $OUTPUT_FILE"
else
  log "Output: stdout"
fi
log "Mode: $([[ "$VERBOSE" == "true" ]] && echo "verbose" || echo "compact")"
log "Processing $count file(s)..."

# Header
printf '%s\n' "/* Auto-generated CSS for SVG icons */" >&"$out_fd"
printf '%s\n' "" >&"$out_fd"

# Shared base class (only in compact mode)
if [[ "$VERBOSE" == "false" ]]; then
  printf '%s\n' ".icon {" >&"$out_fd"
  printf '%s\n' "  background-repeat: no-repeat;" >&"$out_fd"
  printf '%s\n' "  background-size: contain;" >&"$out_fd"
  printf '%s\n' "  display: inline-block;" >&"$out_fd"
  printf '%s\n' "  width: 1em;" >&"$out_fd"
  printf '%s\n' "  height: 1em;" >&"$out_fd"
  printf '%s\n\n' "}" >&"$out_fd"
fi

# Generate per-icon CSS
while IFS= read -r -d '' file; do
  base="$(basename "$file")"
  name="${base%.svg}"
  suffix="$(sanitize_class_suffix "$name")"
  class_name="icon-${suffix}"

  # Base64 encode and remove line breaks (macOS base64 wraps lines by default)
  b64="$(base64 < "$file" | tr -d '\n\r')"

  printf '.%s {\n' "$class_name" >&"$out_fd"
  printf "  background-image: url('data:image/svg+xml;base64,%s');\n" "$b64" >&"$out_fd"

  if [[ "$VERBOSE" == "true" ]]; then
    printf "  background-repeat: no-repeat;\n" >&"$out_fd"
    printf "  background-size: contain;\n" >&"$out_fd"
    printf "  display: inline-block;\n" >&"$out_fd"
    printf "  width: 1em;\n" >&"$out_fd"
    printf "  height: 1em;\n" >&"$out_fd"
  fi

  printf "}\n\n" >&"$out_fd"
done < "$file_list"

if [[ -n "$OUTPUT_FILE" ]]; then
  log "Done. CSS file created: $OUTPUT_FILE"
else
  log "Done."
fi