#!/usr/bin/env bash
#
# setup.sh - Install, reinstall, or uninstall skills and commands from this repo.
#
# Usage:
#   ./setup.sh codex                                # menu
#   ./setup.sh claude install skills --global       # install all global skills
#   ./setup.sh codex reinstall all --global         # reinstall all global skills + commands
#   ./setup.sh claude install all --project --target /path/to/project
#   ./setup.sh codex reinstall skills --project frontend-patterns --dry-run
#   ./setup.sh claude uninstall commands --project qa --target /path/to/project
#   ./setup.sh all install all --global             # install everything for every provider
#
# Codex global skills -> ~/.agents/skills/
# Codex commands -> explicit skills plus compatible copies under ~/.codex/prompts/
# Codex project skills -> .agents/skills/ (current working directory)
# Codex project commands -> explicit skills plus .codex/prompts/
# Claude global installs -> ~/.claude/
# Claude project installs -> .claude/ (current working directory)
# Antigravity (agy) global skills & commands -> ~/.gemini/config/skills/
# Antigravity (agy) project skills & commands -> .agents/skills/ (current working directory)
# Note: a skill with a `compatibility:` field in its SKILL.md is installed only for the
#       listed providers; skills without the field install for every provider.

set -euo pipefail

# Add opencode or pi to re-enable them.
ALL_PROVIDERS=(codex claude agy)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROVIDER="${1:-}"
DRY_RUN=false
PROJECT_TARGET=""
PROJECT_ROOT=""

contains_item() {
  local needle="$1"
  shift
  local item
  for item in "$@"; do
    [[ "$item" == "$needle" ]] && return 0
  done
  return 1
}

if [[ "$PROVIDER" != "all" ]] && ! contains_item "$PROVIDER" "${ALL_PROVIDERS[@]}"; then
  provider_choices="$(IFS='|'; echo "${ALL_PROVIDERS[*]}|all")"
  echo "error: provider is required: ${ALL_PROVIDERS[*]} or all" >&2
  echo "" >&2
  echo "Usage: ./setup.sh <$provider_choices> [install|reinstall|uninstall] [skills|commands|all] [--global|--project] [name] [--target path] [--dry-run]" >&2
  exit 1
fi

shift

if [[ "$PROVIDER" == "all" ]]; then
  for p in "${ALL_PROVIDERS[@]}"; do
    echo "=== $p ==="
    "$0" "$p" "$@"
    echo ""
  done
  exit 0
fi
ACTION="${1:-menu}"
if [[ "$ACTION" == "install" || "$ACTION" == "reinstall" || "$ACTION" == "uninstall" ]]; then
  shift
elif [[ "$ACTION" != "menu" ]]; then
  echo "error: unknown action: $ACTION (expected install, reinstall, uninstall)" >&2
  exit 1
fi

if [[ "$PROVIDER" == "opencode" ]]; then
  GLOBAL_SKILLS_DIR="$HOME/.config/opencode/skills"
  GLOBAL_COMMANDS_DIR="$HOME/.config/opencode/commands"
  PROJECT_SKILLS_REL=".opencode/skills"
  PROJECT_COMMANDS_REL=".opencode/commands"
elif [[ "$PROVIDER" == "claude" ]]; then
  GLOBAL_SKILLS_DIR="$HOME/.claude/skills"
  GLOBAL_COMMANDS_DIR="$HOME/.claude/commands"
  PROJECT_SKILLS_REL=".claude/skills"
  PROJECT_COMMANDS_REL=".claude/commands"
elif [[ "$PROVIDER" == "agy" ]]; then
  GLOBAL_SKILLS_DIR="$HOME/.gemini/config/skills"
  GLOBAL_COMMANDS_DIR="$HOME/.gemini/config/skills"
  PROJECT_SKILLS_REL=".agents/skills"
  PROJECT_COMMANDS_REL=".agents/skills"
elif [[ "$PROVIDER" == "pi" ]]; then
  GLOBAL_SKILLS_DIR="$HOME/.agents/skills"
  GLOBAL_COMMANDS_DIR="$HOME/.pi/agent/prompts"
  PROJECT_SKILLS_REL=".agents/skills"
  PROJECT_COMMANDS_REL=".pi/prompts"
else
  GLOBAL_SKILLS_DIR="$HOME/.agents/skills"
  GLOBAL_COMMANDS_DIR="$HOME/.codex/prompts"
  PROJECT_SKILLS_REL=".agents/skills"
  PROJECT_COMMANDS_REL=".codex/prompts"
fi
PROJECT_SKILLS_DIR="$PROJECT_SKILLS_REL"
PROJECT_COMMANDS_DIR="$PROJECT_COMMANDS_REL"

# ── helpers ──────────────────────────────────────────────────────────────────

die() { echo "error: $*" >&2; exit 1; }

ensure_dir() {
  if [[ "$DRY_RUN" == true ]]; then
    echo "  dry-run mkdir -p $1"
  else
    mkdir -p "$1"
  fi
}

configure_project_target() {
  local target="${PROJECT_TARGET:-$(pwd)}"
  [[ -d "$target" ]] || die "--target must be an existing directory: $target"
  PROJECT_ROOT="$(cd "$target" && pwd)"
  PROJECT_SKILLS_DIR="$PROJECT_ROOT/$PROJECT_SKILLS_REL"
  PROJECT_COMMANDS_DIR="$PROJECT_ROOT/$PROJECT_COMMANDS_REL"
}

require_known_item() {
  local kind="$1" name="$2"
  shift 2
  contains_item "$name" "$@" && return 0
  die "unknown $kind: $name (available: $*)"
}

install_dir() {
  local src="$1" dest="$2"
  if [[ -e "$dest" ]]; then
    if diff -qr "$src" "$dest" >/dev/null; then
      echo "  already consistent: $dest"
      return 0
    fi
    die "already exists: $dest (use reinstall)"
  fi
  if [[ "$DRY_RUN" == true ]]; then
    echo "  dry-run install $src → $dest"
  else
    echo "  install $src → $dest"
    cp -R "$src" "$dest"
  fi
}

reinstall_dir() {
  local src="$1" dest="$2"
  if [[ "$DRY_RUN" == true ]]; then
    echo "  dry-run reinstall $src → $dest"
  else
    echo "  reinstall $src → $dest"
    rm -rf "$dest"
    cp -R "$src" "$dest"
  fi
}

uninstall_path() {
  local dest="$1"
  if [[ -e "$dest" || -L "$dest" ]]; then
    if [[ "$DRY_RUN" == true ]]; then
      echo "  dry-run uninstall $dest"
    else
      echo "  uninstall $dest"
      rm -rf "$dest"
    fi
  else
    echo "  skip missing $dest"
  fi
}

prune_retired_path() {
  local dest="$1"
  [[ -e "$dest" || -L "$dest" ]] || return 0
  if [[ "$DRY_RUN" == true ]]; then
    echo "  dry-run remove retired $dest"
  else
    echo "  remove retired $dest"
    rm -rf "$dest"
  fi
}

install_file() {
  local src="$1" dest="$2"
  if [[ -e "$dest" ]]; then
    if cmp -s "$src" "$dest"; then
      echo "  already consistent: $dest"
      return 0
    fi
    die "already exists: $dest (use reinstall)"
  fi
  if [[ "$DRY_RUN" == true ]]; then
    echo "  dry-run install $src → $dest"
  else
    echo "  install $src → $dest"
    cp -f "$src" "$dest"
  fi
}

render_command_skill() {
  awk -v name="$1" '{ print; if (NR == 1) print "name: " name }' "$2"
}

# Codex and agy share project packages. Mark generated files so a new command
# cannot replace a same-named personal skill during bulk reinstall.
command_policy() {
  printf '%s\n' '# Generated by agentic-coding setup.sh' 'policy:' '  allow_implicit_invocation: false'
}

setup_command_skill() {
  local action="$1" name="$2" src="$3" dir="$4"
  local entry="$dir/SKILL.md" policy="$dir/agents/openai.yaml"

  if [[ -e "$dir" || -L "$dir" ]]; then
    if [[ "$action" == install && -f "$entry" && -f "$policy" ]] &&
       cmp -s <(render_command_skill "$name" "$src") "$entry" &&
       cmp -s <(command_policy) "$policy"; then
      echo "  already consistent: $dir"
      return
    fi
    [[ "$action" != install ]] || die "already exists: $dir (use reinstall)"
    [[ ! -L "$dir" && ! -L "$entry" && ! -L "$dir/agents" && ! -L "$policy" ]] ||
      die "refusing to modify linked command: $dir"
    # Only agy (including its shared project directory) had unmarked packages.
    # Never claim a pre-existing global Codex skill based on its heading.
    if ! grep -Fqx '# Generated by agentic-coding setup.sh' "$policy" 2>/dev/null; then
      if [[ "$PROVIDER" == codex && "$dir" == "$GLOBAL_SKILLS_DIR/$name" ]] ||
         [[ -e "$policy" || ! -f "$entry" ]] ||
         ! grep -Fqx "name: $name" "$entry" ||
         ! grep -Fqx "# /$name" "$entry" ||
         ! grep -Fqx 'disable-model-invocation: true' "$entry"; then
        die "unmanaged skill at $dir, resolve the name conflict before reinstall"
      fi
    fi
  elif [[ "$action" == uninstall ]]; then
    return
  fi

  if [[ "$DRY_RUN" == true ]]; then
    echo "  dry-run $action $src → $entry + $policy"
  elif [[ "$action" == uninstall ]]; then
    echo "  uninstall $entry + $policy"
    rm -f "$entry" "$policy"
    rmdir "$dir/agents" "$dir" 2>/dev/null || true
  else
    echo "  $action $src → $entry + $policy"
    mkdir -p "$dir/agents"
    render_command_skill "$name" "$src" > "$entry"
    command_policy > "$policy"
  fi
}

reinstall_file() {
  local src="$1" dest="$2"
  if [[ "$DRY_RUN" == true ]]; then
    echo "  dry-run reinstall $src → $dest"
  else
    echo "  reinstall $src → $dest"
    rm -f "$dest"
    cp -f "$src" "$dest"
  fi
}

# ── skills ───────────────────────────────────────────────────────────────────

GLOBAL_SKILLS=(
  api-design
  benchmark-checklist
  blast-radius
  concurrency-review
  correct
  debugging-playbook
  elenchos
  handoff
  maintainable-code-review
  module-boundaries
  reflect
  testing-strategy
  why
  zoom-out
)

PROJECT_SKILLS=(
  animate
  feature-loop
  frontend-patterns
  js-ts-coding-standards
)

RETIRED_GLOBAL_SKILLS=(
  better-test-driven-development
  bro
  content-engine
  domain-driven-design-advisor
  edit-article
  frontend-slides
  grill-me
  grill-with-docs
  grilling
  in-your-own-words
  iterative-retrieval
  planning-with-files
  product-engineering-mvp
  project-structure-advisor
  repository-boundary-review
  super-google-search
  verification-harness
  write-a-prd
  write-a-skill
)

RETIRED_PROJECT_SKILLS=(
  better-useeffect
  database-migrations
  docker-patterns
  engineering-context
  frontend-robust-data-handling
  loop-build
  loop-feature
  loop-plan
  loop-verify
  pure-function-pattern
)

# Reads the `compatibility:` frontmatter field of a skill's SKILL.md.
# No field  -> compatible with every provider (the default).
# Field set -> compatible only with the listed providers. Accepts a bare value
#              (compatibility: codex) or a list (compatibility: [codex, claude]).
skill_compatible() {
  local source_dir="$1" name="$2"
  local skill_md="$SCRIPT_DIR/$source_dir/$name/SKILL.md"
  [[ -f "$skill_md" ]] || return 0
  local line
  line="$(grep -m1 '^compatibility:' "$skill_md" || true)"
  [[ -n "$line" ]] || return 0
  local raw="${line#compatibility:}"
  raw="${raw//[/ }"; raw="${raw//]/ }"; raw="${raw//,/ }"; raw="${raw//\"/ }"
  local p
  for p in $raw; do
    [[ "$p" == "$PROVIDER" ]] && return 0
  done
  return 1
}

install_one_skill() {
  local action="$1" source_dir="$2" dest_root="$3" name="$4"
  local src="$SCRIPT_DIR/$source_dir/$name" dest="$dest_root/$name"
  if [[ "$action" != "uninstall" ]] && ! skill_compatible "$source_dir" "$name"; then
    echo "  skip $name (not compatible with $PROVIDER)"
    return 0
  fi
  if [[ "$action" == "install" ]]; then
    install_dir "$src" "$dest"
  elif [[ "$action" == "reinstall" ]]; then
    reinstall_dir "$src" "$dest"
  else
    uninstall_path "$dest"
  fi
}

setup_skills() {
  local action="$1" scope="$2" name="$3"

  if [[ "$scope" == "--global" ]]; then
    [[ "$action" == "uninstall" ]] || ensure_dir "$GLOBAL_SKILLS_DIR"
    if [[ -n "$name" ]]; then
      require_known_item "global skill" "$name" "${GLOBAL_SKILLS[@]}"
      install_one_skill "$action" "global-skills" "$GLOBAL_SKILLS_DIR" "$name"
    else
      for s in "${GLOBAL_SKILLS[@]}"; do
        install_one_skill "$action" "global-skills" "$GLOBAL_SKILLS_DIR" "$s"
      done
      if [[ "$action" == "reinstall" ]]; then
        for s in "${RETIRED_GLOBAL_SKILLS[@]}"; do
          if [[ "$PROVIDER" == "agy" || "$PROVIDER" == "codex" ]] && contains_item "$s" "${COMMANDS[@]}"; then
            continue
          fi
          prune_retired_path "$GLOBAL_SKILLS_DIR/$s"
        done
      fi
    fi
  elif [[ "$scope" == "--project" ]]; then
    [[ "$action" == "uninstall" ]] || ensure_dir "$PROJECT_SKILLS_DIR"
    if [[ -n "$name" ]]; then
      require_known_item "project skill" "$name" "${PROJECT_SKILLS[@]}"
      install_one_skill "$action" "project-skills" "$PROJECT_SKILLS_DIR" "$name"
    else
      for s in "${PROJECT_SKILLS[@]}"; do
        install_one_skill "$action" "project-skills" "$PROJECT_SKILLS_DIR" "$s"
      done
      if [[ "$action" == "reinstall" ]]; then
        for s in "${RETIRED_PROJECT_SKILLS[@]}"; do
          if [[ "$PROVIDER" == "agy" || "$PROVIDER" == "codex" ]] && contains_item "$s" "${COMMANDS[@]}"; then
            continue
          fi
          prune_retired_path "$PROJECT_SKILLS_DIR/$s"
        done
      fi
    fi
  else
    die "skills requires --global or --project"
  fi
}

# ── commands ─────────────────────────────────────────────────────────────────

COMMANDS=(
  architecture-review
  bro
  code-review
  in-your-own-words
  qa
  skill-authoring
  to-spec
  update-codemaps
)

RETIRED_COMMANDS=(
  anthropic-skill-review
  build-fix
  content-to-skill
  ddd-fit-check
  debug-triage
  design-pattern-fit
  learn
  mock-or-not
  setup-agentic-coding-project
)

prune_retired_commands() {
  local dest_root="$1"
  local c
  if [[ "$PROVIDER" == "agy" ]]; then
    for c in "${RETIRED_COMMANDS[@]}"; do
      prune_retired_path "$dest_root/$c"
    done
    return 0
  fi
  for c in "${RETIRED_COMMANDS[@]}"; do
    prune_retired_path "$dest_root/$c.md"
  done
}

setup_one_command() {
  local action="$1" dest_root="$2" skills_root="$3" name="$4"
  local src="$SCRIPT_DIR/commands/$name.md" dest="$dest_root/$name.md"
  if [[ "$PROVIDER" == codex || "$PROVIDER" == agy ]]; then
    if [[ "$PROVIDER" == codex && "$action" == install && -e "$dest" ]] && ! cmp -s "$src" "$dest"; then
      die "already exists: $dest (use reinstall)"
    fi
    setup_command_skill "$action" "$name" "$src" "$skills_root/$name"
    [[ "$PROVIDER" != agy ]] || return 0
  fi
  if [[ "$action" == "install" ]]; then
    install_file "$src" "$dest"
  elif [[ "$action" == "reinstall" ]]; then
    reinstall_file "$src" "$dest"
  else
    uninstall_path "$dest"
  fi
}

setup_commands() {
  local action="$1" scope="$2" name="$3"

  if [[ "$scope" == "--global" ]]; then
    [[ "$action" == "uninstall" ]] || ensure_dir "$GLOBAL_COMMANDS_DIR"
    if [[ -n "$name" ]]; then
      require_known_item "command" "$name" "${COMMANDS[@]}"
      setup_one_command "$action" "$GLOBAL_COMMANDS_DIR" "$GLOBAL_SKILLS_DIR" "$name"
    else
      for c in "${COMMANDS[@]}"; do
        setup_one_command "$action" "$GLOBAL_COMMANDS_DIR" "$GLOBAL_SKILLS_DIR" "$c"
      done
      if [[ "$action" == "reinstall" ]]; then
        prune_retired_commands "$GLOBAL_COMMANDS_DIR"
      fi
    fi
  elif [[ "$scope" == "--project" ]]; then
    [[ "$action" == "uninstall" ]] || ensure_dir "$PROJECT_COMMANDS_DIR"
    if [[ -n "$name" ]]; then
      require_known_item "command" "$name" "${COMMANDS[@]}"
      setup_one_command "$action" "$PROJECT_COMMANDS_DIR" "$PROJECT_SKILLS_DIR" "$name"
    else
      for c in "${COMMANDS[@]}"; do
        setup_one_command "$action" "$PROJECT_COMMANDS_DIR" "$PROJECT_SKILLS_DIR" "$c"
      done
      if [[ "$action" == "reinstall" ]]; then
        prune_retired_commands "$PROJECT_COMMANDS_DIR"
      fi
    fi
  else
    die "commands requires --global or --project"
  fi
}

# ── interactive menu ─────────────────────────────────────────────────────────

menu() {
  echo "agentic-coding setup ($PROVIDER)"
  echo ""
  echo "  Skills (global):"
  for s in "${GLOBAL_SKILLS[@]}"; do echo "    $s"; done
  echo ""
  echo "  Skills (project):"
  for s in "${PROJECT_SKILLS[@]}"; do echo "    $s"; done
  echo ""
  echo "  Commands:"
  for c in "${COMMANDS[@]}"; do echo "    $c"; done
  echo ""
  echo "Run with arguments, e.g.:"
  echo "  ./setup.sh $PROVIDER install skills --global"
  echo "  ./setup.sh $PROVIDER reinstall skills --project frontend-patterns"
  echo "  ./setup.sh $PROVIDER install all --project --target /path/to/project"
  echo "  ./setup.sh $PROVIDER reinstall all --project --target /path/to/project --dry-run"
  echo "  ./setup.sh $PROVIDER uninstall commands --global qa"
  echo "  ./setup.sh $PROVIDER reinstall all --global"
  echo "  ./setup.sh all install all --global   # install for every agent at once"
  echo ""
  echo "Project target defaults to the current working directory."
}

# ── main ─────────────────────────────────────────────────────────────────────

case "${ACTION}" in
  menu)        menu ;;
  install | reinstall | uninstall)
    kind="${1:-}"
    [[ -n "$kind" ]] || die "$ACTION requires skills, commands, or all"
    shift

    scope=""
    name=""
    while [[ $# -gt 0 ]]; do
      case "$1" in
        --global | --project)
          [[ -z "$scope" ]] || die "scope already set: $scope"
          scope="$1"
          shift
          ;;
        --target)
          shift
          [[ $# -gt 0 ]] || die "--target requires a path"
          PROJECT_TARGET="$1"
          shift
          ;;
        --dry-run)
          DRY_RUN=true
          shift
          ;;
        --*)
          die "unknown option: $1"
          ;;
        *)
          [[ -z "$name" ]] || die "unexpected argument: $1"
          name="$1"
          shift
          ;;
      esac
    done

    [[ -n "$scope" ]] || die "$kind requires --global or --project"
    [[ -z "$PROJECT_TARGET" || "$scope" == "--project" ]] || die "--target can only be used with --project"
    [[ "$kind" != "all" || -z "$name" ]] || die "all does not accept an item name"

    if [[ "$scope" == "--project" ]]; then
      configure_project_target
      echo "Project target: $PROJECT_ROOT"
    else
      echo "Global target: ${GLOBAL_SKILLS_DIR%/skills}"
    fi
    [[ "$DRY_RUN" == true ]] && echo "Dry run: no files will be changed"

    case "$kind" in
      skills)    setup_skills "$ACTION" "$scope" "$name" ;;
      commands)  setup_commands "$ACTION" "$scope" "$name" ;;
      all)
        setup_skills "$ACTION" "$scope" ""
        setup_commands "$ACTION" "$scope" ""
        ;;
      *) die "$ACTION requires skills, commands, or all" ;;
    esac
    ;;
  *)           menu ;;
esac
