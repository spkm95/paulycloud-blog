#!/usr/bin/env bash
# =============================================================================
# process-draft.sh — Convert documents from drafts/inbox/ to Hugo posts
# =============================================================================
# Supported formats: .docx, .doc, .rtf, .html, .txt, .md
#
# Workflow:
#   1. Drop a file into drafts/inbox/
#   2. Run this script
#   3. It converts to markdown, asks for metadata, creates a Hugo post
#   4. Opens the post for review in your editor
#   5. After review, asks for approval to publish (commit + push)
#
# Security: Runs locally only. No network listeners. Pandoc is sandboxed.
# =============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INBOX="$REPO_ROOT/drafts/inbox"
CONTENT_DIR="$REPO_ROOT/content/posts"
PROCESSED_DIR="$REPO_ROOT/drafts/processed"

# ---------- helpers ----------------------------------------------------------
slugify() {
  printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-//;s/-$//'
}

yaml_list() {
  local IFS=','
  for item in $1; do
    item="$(printf '%s' "$item" | sed 's/^ *//;s/ *$//')"
    echo "  - \"$item\""
  done
}

check_deps() {
  if ! command -v pandoc &>/dev/null; then
    echo "Error: pandoc is required. Install with: brew install pandoc"
    exit 1
  fi
}

# ---------- find files in inbox ----------------------------------------------
find_drafts() {
  find "$INBOX" -maxdepth 1 -type f \( \
    -iname '*.docx' -o -iname '*.doc' -o -iname '*.rtf' \
    -o -iname '*.html' -o -iname '*.htm' \
    -o -iname '*.txt' -o -iname '*.md' \
  \) 2>/dev/null | sort
}

# ---------- convert to markdown ----------------------------------------------
convert_to_markdown() {
  local src="$1"
  local ext="${src##*.}"
  ext="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"

  case "$ext" in
    docx|doc|rtf|html|htm)
      # --wrap=none prevents hard line breaks
      # --extract-media extracts images to a temp dir
      pandoc --from="$ext" --to=gfm --wrap=none "$src" 2>/dev/null
      ;;
    txt)
      cat "$src"
      ;;
    md)
      # Strip any existing YAML frontmatter (we'll add our own)
      sed '/^---$/,/^---$/d' "$src"
      ;;
    *)
      echo "Error: Unsupported format: .$ext"
      return 1
      ;;
  esac
}

# ---------- extract images from docx ----------------------------------------
extract_images() {
  local src="$1"
  local dest_dir="$2"
  local ext="${src##*.}"
  ext="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"

  if [[ "$ext" == "docx" ]]; then
    local tmp_media
    tmp_media="$(mktemp -d)"
    pandoc --extract-media="$tmp_media" --to=gfm "$src" &>/dev/null || true

    if [[ -d "$tmp_media/media" ]]; then
      local count=0
      for img in "$tmp_media/media/"*; do
        [[ -f "$img" ]] || continue
        cp "$img" "$dest_dir/"
        count=$((count + 1))
      done
      if [[ $count -gt 0 ]]; then
        echo "  Extracted $count image(s) from document."
      fi
    fi
    rm -rf "$tmp_media"
  fi
}

# ---------- prompt for metadata ----------------------------------------------
prompt_metadata() {
  local filename="$1"
  local basename="${filename%.*}"

  echo ""
  echo "─── Post Metadata ───────────────────────────────────"
  echo "  Source file: $filename"
  echo ""

  # Title — default to filename
  local default_title
  default_title="$(printf '%s' "$basename" | sed 's/[-_]/ /g')"
  read -r -p "  Title [$default_title]: " TITLE </dev/tty
  TITLE="${TITLE:-$default_title}"

  # Description
  read -r -p "  Description: " DESCRIPTION </dev/tty
  DESCRIPTION="${DESCRIPTION:-}"

  # Categories
  read -r -p "  Categories (comma-separated): " CATEGORIES </dev/tty
  CATEGORIES="${CATEGORIES:-}"

  # Tags
  read -r -p "  Tags (comma-separated): " TAGS </dev/tty
  TAGS="${TAGS:-}"

  echo "────────────────────────────────────────────────────"
}

# ---------- build Hugo post --------------------------------------------------
create_post() {
  local body="$1"
  local slug
  slug="$(slugify "$TITLE")"

  if [[ -z "$slug" ]]; then
    echo "Error: title produced an empty slug."
    return 1
  fi

  POST_DIR="$CONTENT_DIR/$slug"
  POST_FILE="$POST_DIR/index.md"

  if [[ -d "$POST_DIR" ]]; then
    echo "Error: Post already exists: $POST_DIR"
    return 1
  fi

  mkdir "$POST_DIR"

  local date
  date="$(date +%Y-%m-%d)"

  # Escape quotes for YAML safety
  local safe_title="${TITLE//\"/\\\"}"
  local safe_desc="${DESCRIPTION//\"/\\\"}"

  {
    echo "---"
    echo "title: \"$safe_title\""
    echo "date: $date"
    echo "draft: true"
    echo "description: \"$safe_desc\""

    if [[ -n "$CATEGORIES" ]]; then
      echo "categories:"
      yaml_list "$CATEGORIES"
    else
      echo "categories:"
      echo "  - \"\""
    fi

    if [[ -n "$TAGS" ]]; then
      echo "tags:"
      yaml_list "$TAGS"
    else
      echo "tags:"
      echo "  - \"\""
    fi

    echo "showHero: true"
    echo "heroStyle: \"big\""
    echo "---"
    echo ""
    echo "$body"
  } > "$POST_FILE"
}

# ---------- review and approve -----------------------------------------------
review_and_publish() {
  echo ""
  echo "✅ Post created: $POST_FILE"
  echo ""

  # Show a preview of the content
  echo "─── Preview (first 30 lines) ─────────────────────"
  head -30 "$POST_FILE"
  echo ""
  echo "───────────────────────────────────────────────────"

  # Open in editor if available
  if [[ -n "${EDITOR:-}" ]]; then
    read -r -p "Open in $EDITOR for review? [Y/n] " open_editor </dev/tty
    if [[ "$open_editor" != [nN] ]]; then
      "$EDITOR" "$POST_FILE"
    fi
  elif command -v code &>/dev/null; then
    read -r -p "Open in VS Code for review? [Y/n] " open_editor </dev/tty
    if [[ "$open_editor" != [nN] ]]; then
      code "$POST_FILE"
    fi
  fi

  echo ""
  echo "Options:"
  echo "  [p] Publish now (set draft=false, commit, push)"
  echo "  [d] Keep as draft (no commit)"
  echo "  [x] Delete post and abort"
  echo ""
  read -r -p "Choice [p/d/x]: " choice </dev/tty

  case "$choice" in
    p|P)
      # Set draft to false
      sed -i '' 's/^draft: true$/draft: false/' "$POST_FILE"

      cd "$REPO_ROOT"
      local branch
      branch="$(git rev-parse --abbrev-ref HEAD)"

      git add "$POST_DIR"
      git commit -m "post: ${TITLE:0:72}"
      git push origin "$branch"
      echo ""
      echo "🚀 Published and pushed to $branch — deployment will start."
      ;;
    d|D)
      echo ""
      echo "📝 Saved as draft at: $POST_FILE"
      echo "   Edit and publish later with: git add/commit/push"
      ;;
    x|X)
      rm -rf "$POST_DIR"
      echo "🗑️  Post deleted."
      ;;
    *)
      echo "📝 No action taken. Post saved as draft at: $POST_FILE"
      ;;
  esac
}

# ---------- process a single file --------------------------------------------
process_file() {
  local filepath="$1"
  local filename
  filename="$(basename "$filepath")"

  echo ""
  echo "═══════════════════════════════════════════════════"
  echo "  Processing: $filename"
  echo "═══════════════════════════════════════════════════"

  # Convert document to markdown
  local body
  body="$(convert_to_markdown "$filepath")" || return 1

  if [[ -z "$body" ]]; then
    echo "Warning: Document converted to empty content. Skipping."
    return 1
  fi

  # Prompt for metadata
  prompt_metadata "$filename"

  # Create the Hugo post
  create_post "$body" || return 1

  # Extract images (for docx)
  extract_images "$filepath" "$POST_DIR"

  # Review and approve
  review_and_publish

  # Move processed file out of inbox
  mkdir -p "$PROCESSED_DIR"
  mv "$filepath" "$PROCESSED_DIR/$filename"
  echo "  Source moved to: drafts/processed/$filename"
}

# =============================================================================
# Main
# =============================================================================
check_deps

echo ""
echo "📂 Scanning inbox: drafts/inbox/"
echo ""

drafts="$(find_drafts)"

if [[ -z "$drafts" ]]; then
  echo "No documents found in drafts/inbox/"
  echo ""
  echo "Supported formats: .docx .doc .rtf .html .txt .md"
  echo "Drop a file there and run this script again."
  exit 0
fi

count="$(echo "$drafts" | wc -l | tr -d ' ')"
echo "Found $count document(s):"
echo "$drafts" | while read -r f; do echo "  • $(basename "$f")"; done
echo ""

# Process each file
while IFS= read -r filepath; do
  process_file "$filepath"
done <<< "$drafts"

echo ""
echo "✨ All done!"
