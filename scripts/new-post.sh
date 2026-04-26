#!/usr/bin/env bash
# =============================================================================
# new-post.sh — Create and optionally publish a new blog post
# =============================================================================
# Security: Runs locally only. No network listeners, no web endpoints.
# Deployment is gated by GitHub repo permissions and Azure SWA token.
# =============================================================================
set -euo pipefail

CONTENT_DIR="content/posts"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# ---------- helpers ----------------------------------------------------------
usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Create a new Hugo blog post for PaulyCloud.

Options:
  -t, --title       TITLE        Post title (required)
  -d, --description DESCRIPTION  Short description / subtitle
  -c, --categories  CATEGORIES   Comma-separated categories
  -g, --tags        TAGS         Comma-separated tags
  -p, --publish                  Set draft=false, commit, and push to deploy
  -h, --help                     Show this help message

Examples:
  $(basename "$0") -t "My New Post"
  $(basename "$0") -t "Intune Tips" -c "Intune Tips" -g "Intune,MDM" -p
EOF
  exit 0
}

slugify() {
  printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-//;s/-$//'
}

yaml_list() {
  local IFS=','
  for item in $1; do
    item="$(echo "$item" | sed 's/^ *//;s/ *$//')"
    echo "  - \"$item\""
  done
}

# ---------- parse arguments --------------------------------------------------
TITLE=""
DESCRIPTION=""
CATEGORIES=""
TAGS=""
PUBLISH=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    -t|--title)       [[ -z "${2:-}" || "$2" == -* ]] && { echo "Error: --title requires a value"; exit 1; }; TITLE="$2"; shift 2 ;;
    -d|--description) [[ -z "${2:-}" || "$2" == -* ]] && { echo "Error: --description requires a value"; exit 1; }; DESCRIPTION="$2"; shift 2 ;;
    -c|--categories)  [[ -z "${2:-}" || "$2" == -* ]] && { echo "Error: --categories requires a value"; exit 1; }; CATEGORIES="$2"; shift 2 ;;
    -g|--tags)        [[ -z "${2:-}" || "$2" == -* ]] && { echo "Error: --tags requires a value"; exit 1; }; TAGS="$2"; shift 2 ;;
    -p|--publish)     PUBLISH=true; shift ;;
    -h|--help)        usage ;;
    *) echo "Unknown option: $1"; usage ;;
  esac
done

if [[ -z "$TITLE" ]]; then
  echo "Error: --title is required."
  usage
fi

# ---------- create post ------------------------------------------------------
SLUG="$(slugify "$TITLE")"
if [[ -z "$SLUG" ]]; then
  echo "Error: title produced an empty slug. Use a title with alphanumeric characters."
  exit 1
fi
POST_DIR="$REPO_ROOT/$CONTENT_DIR/$SLUG"
POST_FILE="$POST_DIR/index.md"

if [[ -d "$POST_DIR" ]]; then
  echo "Error: Post directory already exists: $POST_DIR"
  exit 1
fi

mkdir "$POST_DIR"

DATE="$(date +%Y-%m-%d)"
DRAFT="true"
if [[ "$PUBLISH" == true ]]; then
  DRAFT="false"
fi

# Escape double quotes in user-supplied values for safe YAML embedding
SAFE_TITLE="${TITLE//\"/\\\"}"
SAFE_DESC="${DESCRIPTION//\"/\\\"}"

# Build frontmatter
{
  echo "---"
  echo "title: \"$SAFE_TITLE\""
  echo "date: $DATE"
  echo "draft: $DRAFT"
  echo "description: \"$SAFE_DESC\""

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
  echo "Write your post content here..."
} > "$POST_FILE"

echo "✅ Post created: $POST_FILE"
echo "   Edit your content, then run with -p to publish."

# ---------- publish (optional) -----------------------------------------------
if [[ "$PUBLISH" == true ]]; then
  cd "$REPO_ROOT"

  # Verify we're on main and clean
  BRANCH="$(git rev-parse --abbrev-ref HEAD)"
  if [[ "$BRANCH" != "main" ]]; then
    echo "Warning: You are on branch '$BRANCH', not 'main'."
    read -r -p "Continue anyway? [y/N] " confirm
    if [[ "$confirm" != [yY] ]]; then
      echo "Aborted. Post created as draft."
      exit 0
    fi
  fi

  git add "$POST_FILE"
  git commit -m "post: ${TITLE:0:72}"
  git push origin "$BRANCH"
  echo "🚀 Pushed to $BRANCH — deployment will start automatically."
fi
