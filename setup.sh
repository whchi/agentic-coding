#!/usr/bin/env bash
#
# setup.sh - Manage skills, commands, hooks and global rules.
#
# Usage:
#   ./setup.sh codex                                # menu
#   ./setup.sh claude install skills --global       # install all global skills
#   ./setup.sh codex install rules --global         # install ~/.codex/AGENTS.md
#   ./setup.sh codex reinstall all --global         # reinstall all global assets
#   ./setup.sh claude install all --project --target /path/to/project
#   ./setup.sh codex install flow --project        # breakdown, ticket, feature-loop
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
  echo "Usage: ./setup.sh <$provider_choices> [install|reinstall|uninstall] [skills|commands|hooks|rules|all] [--global|--project] [name] [--target path] [--dry-run]" >&2
  echo "       ./setup.sh <$provider_choices> install|reinstall flow --project [--target path] [--dry-run]" >&2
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

if [[ "$PROVIDER" == "claude" ]]; then
  GLOBAL_SKILLS_DIR="$HOME/.claude/skills"
  GLOBAL_COMMANDS_DIR="$HOME/.claude/commands"
  GLOBAL_RULES_FILE="$HOME/.claude/CLAUDE.md"
  PROJECT_SKILLS_REL=".claude/skills"
  PROJECT_COMMANDS_REL=".claude/commands"
elif [[ "$PROVIDER" == "agy" ]]; then
  GLOBAL_SKILLS_DIR="$HOME/.gemini/config/skills"
  GLOBAL_COMMANDS_DIR="$HOME/.gemini/config/skills"
  GLOBAL_RULES_FILE="$HOME/.gemini/GEMINI.md"
  PROJECT_SKILLS_REL=".agents/skills"
  PROJECT_COMMANDS_REL=".agents/skills"
else
  GLOBAL_SKILLS_DIR="$HOME/.agents/skills"
  GLOBAL_COMMANDS_DIR="$HOME/.codex/prompts"
  GLOBAL_RULES_FILE="$HOME/.codex/AGENTS.md"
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

check_install_dir() {
  local src="$1" dest="$2"
  [[ ! -e "$dest" && ! -L "$dest" ]] || diff -qr "$src" "$dest" >/dev/null ||
    die "already exists: $dest (use reinstall)"
}

install_dir() {
  local src="$1" dest="$2"
  check_install_dir "$src" "$dest"
  if [[ -e "$dest" ]]; then
    echo "  already consistent: $dest"
    return 0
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

# Codex and agy share project packages. Mark generated files so a new command
# cannot replace a same-named personal skill during bulk reinstall.
render_command_skill() {
  awk -v name="$1" '{ print; if (NR == 1) { print "# Generated by agentic-coding setup.sh"; print "name: " name } }' "$2"
}

generated_command_skill() {
  grep -Fqx '# Generated by agentic-coding setup.sh' "$1/SKILL.md" 2>/dev/null ||
    grep -Fqx '# Generated by agentic-coding setup.sh' "$1/agents/openai.yaml" 2>/dev/null
}

setup_command_skill() {
  local action="$1" name="$2" src="$3" dir="$4"
  local entry="$dir/SKILL.md" legacy_policy="$dir/agents/openai.yaml"

  if [[ -e "$dir" || -L "$dir" ]]; then
    if [[ "$action" == install && -f "$entry" && ! -e "$legacy_policy" && ! -L "$legacy_policy" ]] &&
       cmp -s <(render_command_skill "$name" "$src") "$entry"; then
      echo "  already consistent: $dir"
      return
    fi
    [[ "$action" != install ]] || die "already exists: $dir (use reinstall)"
    [[ ! -L "$dir" && ! -L "$entry" && ! -L "$dir/agents" && ! -L "$legacy_policy" ]] ||
      die "refusing to modify linked command: $dir"
    # Only agy (including its shared project directory) had unmarked packages.
    # Never claim a pre-existing global Codex skill based on its heading.
    if ! generated_command_skill "$dir" &&
       ! [[ "$action" == reinstall && -f "$entry" && ! -s "$entry" ]]; then
      if [[ "$PROVIDER" == codex && "$dir" == "$GLOBAL_SKILLS_DIR/$name" ]] ||
         [[ -e "$legacy_policy" || ! -f "$entry" ]] ||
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
    echo "  dry-run $action $src → $entry"
  elif [[ "$action" == uninstall ]]; then
    echo "  uninstall $entry"
    rm -f "$entry" "$legacy_policy"
    rmdir "$dir/agents" "$dir" 2>/dev/null || true
  else
    echo "  $action $src → $entry"
    mkdir -p "$dir"
    render_command_skill "$name" "$src" > "$entry"
    if grep -Fqx '# Generated by agentic-coding setup.sh' "$legacy_policy" 2>/dev/null; then
      rm -f "$legacy_policy"
      rmdir "$dir/agents" 2>/dev/null || true
    fi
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

setup_rules() {
  local action="$1" src="$SCRIPT_DIR/AGENTS.md" dest="$GLOBAL_RULES_FILE"
  [[ -f "$src" ]] || die "missing rules file: $src"
  [[ ! -L "$dest" && ( ! -e "$dest" || -f "$dest" ) ]] ||
    die "expected a regular rules file: $dest"

  case "$action" in
    install)
      ensure_dir "${dest%/*}"
      install_file "$src" "$dest"
      ;;
    reinstall)
      ensure_dir "${dest%/*}"
      reinstall_file "$src" "$dest"
      ;;
    uninstall)
      [[ ! -f "$dest" ]] || cmp -s "$src" "$dest" ||
        die "refusing to uninstall differing rules: $dest"
      uninstall_path "$dest"
      ;;
  esac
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
  mos-briefback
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
  requirement-breakdown
  requirement-to-ticket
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

setup_hooks() {
  python3 "$SCRIPT_DIR/scripts/feature-loop-hooks.py" "$PROJECT_ROOT" "$PROVIDER" "$ACTION" "$DRY_RUN"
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
          # In shared directories, command upgrades own their generated files.
          if [[ "$PROVIDER" == "agy" || "$PROVIDER" == "codex" ]] &&
             contains_item "$s" "${COMMANDS[@]}" "${RETIRED_COMMANDS[@]}"; then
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

setup_flow() {
  local action="$1" package
  local packages=(requirement-breakdown requirement-to-ticket feature-loop)

  # Check the whole bundle before copying or replacing any package.
  for package in "${packages[@]}"; do
    [[ -f "$SCRIPT_DIR/project-skills/$package/SKILL.md" ]] || die "missing flow skill: $package"
    if [[ "$action" == install ]]; then
      check_install_dir "$SCRIPT_DIR/project-skills/$package" "$PROJECT_SKILLS_DIR/$package"
    fi
  done
  ensure_dir "$PROJECT_SKILLS_DIR"
  for package in "${packages[@]}"; do
    install_one_skill "$action" "project-skills" "$PROJECT_SKILLS_DIR" "$package"
  done
}

# ── commands ─────────────────────────────────────────────────────────────────

COMMANDS=(
  architecture-review
  code-review
  qa
  skill-authoring
  to-spec
  update-codemaps
)

RETIRED_COMMANDS=(
  anthropic-skill-review
  bro
  build-fix
  content-to-skill
  ddd-fit-check
  debug-triage
  design-pattern-fit
  in-your-own-words
  learn
  mock-or-not
  setup-agentic-coding-project
)

prune_retired_commands() {
  local dest_root="$1" skills_root="$2" c
  for c in "${RETIRED_COMMANDS[@]}"; do
    if [[ "$PROVIDER" != agy ]]; then
      prune_retired_path "$dest_root/$c.md"
    fi
    if [[ "$PROVIDER" != claude ]] && generated_command_skill "$skills_root/$c"; then
      setup_command_skill uninstall "$c" "$SCRIPT_DIR/commands/$c.md" "$skills_root/$c"
    elif [[ "$PROVIDER" == agy ]] && ! contains_item "$c" "${RETIRED_GLOBAL_SKILLS[@]}"; then
      # Legacy agy-only commands predate the generated package marker.
      prune_retired_path "$skills_root/$c"
    fi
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
        prune_retired_commands "$GLOBAL_COMMANDS_DIR" "$GLOBAL_SKILLS_DIR"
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
        prune_retired_commands "$PROJECT_COMMANDS_DIR" "$PROJECT_SKILLS_DIR"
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
  echo "  ./setup.sh $PROVIDER install rules --global   # $GLOBAL_RULES_FILE"
  echo "  ./setup.sh $PROVIDER install hooks --project"
  echo "  ./setup.sh $PROVIDER reinstall skills --project frontend-patterns"
  echo "  ./setup.sh $PROVIDER install all --project --target /path/to/project"
  echo "  ./setup.sh $PROVIDER install flow --project   # requirement-breakdown, requirement-to-ticket, feature-loop"
  echo "  ./setup.sh $PROVIDER reinstall flow --project --dry-run   # preview replacing all three"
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
    [[ -n "$kind" ]] || die "$ACTION requires skills, commands, hooks, rules, all, or flow"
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
    if [[ "$kind" == rules ]]; then
      [[ "$scope" == --global ]] || die "rules requires --global"
      [[ -z "$name" ]] || die "rules does not accept an item name"
    fi
    if [[ "$kind" == hooks ]]; then
      [[ "$scope" == --project ]] || die "hooks requires --project"
      [[ -z "$name" ]] || die "hooks does not accept an item name"
    fi
    if [[ "$kind" == flow ]]; then
      [[ "$scope" == --project ]] || die "flow requires --project"
      [[ -z "$name" ]] || die "flow does not accept an item name"
      [[ "$ACTION" != uninstall ]] || die "uninstall flow is unsupported because feature-loop may be installed separately"
    fi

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
      hooks)     setup_hooks ;;
      rules)     setup_rules "$ACTION" ;;
      flow)      setup_flow "$ACTION" ;;
      all)
        if [[ "$scope" == --global ]]; then setup_rules "$ACTION"; fi
        setup_skills "$ACTION" "$scope" ""
        setup_commands "$ACTION" "$scope" ""
        if [[ "$scope" == --project ]]; then setup_hooks; fi
        ;;
      *) die "$ACTION requires skills, commands, hooks, rules, all, or flow" ;;
    esac
    ;;
  *)           menu ;;
esac
