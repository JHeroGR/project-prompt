#!/usr/bin/env bash

# Find the nearest project manifest or Git root, starting at the given directory.
__project_prompt_find_root() {
  local dir="${1:-$PWD}"

  while :; do
    if [[ -f "$dir/package.json" || -f "$dir/pyproject.toml" || -f "$dir/Cargo.toml" || -f "$dir/go.mod" || -f "$dir/composer.json" ]]; then
      printf '%s\n' "$dir"
      return
    fi
    if [[ -d "$dir/.git" || -f "$dir/.git" ]]; then
      printf '%s\n' "$dir"
      return
    fi
    [[ "$dir" == / ]] && break
    dir="${dir%/*}"
    [[ -z "$dir" ]] && dir=/
  done
}

__project_prompt_read_node_metadata() {
  # Read package details with Node so the hook does not need a JSON CLI dependency.
  node - "$1/package.json" "$1/package-lock.json" <<'NODE'
const fs = require("node:fs");
const [manifestPath, lockPath] = process.argv.slice(2);
const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
const dependencies = {
  ...manifest.dependencies,
  ...manifest.devDependencies,
};
const lock = fs.existsSync(lockPath)
  ? JSON.parse(fs.readFileSync(lockPath, "utf8"))
  : null;

function dependencyVersion(name) {
  return lock?.packages?.[`node_modules/${name}`]?.version ?? dependencies[name] ?? "";
}

const frameworks = ["vue", "react", "next", "nuxt", "@angular/core", "svelte"];
const clients = ["firebase", "@supabase/supabase-js"];
const framework = frameworks.find((name) => dependencies[name]);
const client = clients.find((name) => dependencies[name]);

process.stdout.write([
  "JavaScript",
  framework ? `${framework === "@angular/core" ? "Angular" : framework[0].toUpperCase() + framework.slice(1)} ${dependencyVersion(framework)}` : "",
  client ? `${client === "@supabase/supabase-js" ? "Supabase" : "Firebase"} ${dependencyVersion(client)}` : "",
  `Node ${process.version}`,
].join("|"));
NODE
}

__project_prompt_restore_original_if_outside() {
  local current_dir

  current_dir="$(pwd -P)"
  # Keep the custom prompt scoped to the project tree that contains this script.
  if [[ "$__project_prompt_target_root" != / &&
        "$current_dir" != "$__project_prompt_target_root" &&
        "$current_dir" != "$__project_prompt_target_root/"* ]]; then
    __project_prompt_in_target=0
    PS1="$__project_prompt_original_ps1"
  else
    __project_prompt_in_target=1
  fi
}

__project_prompt_update() {
  local project_root git_root language framework client runtime
  local project_segment="" git_segment="" branch branch_count language_icon

  [[ "${__project_prompt_in_target-0}" == 1 ]] || return 0

  project_root="$(__project_prompt_find_root)"
  # Project metadata is stable while the shell stays in the same project root.
  if [[ "$project_root" != "${__project_prompt_cached_root-}" ]]; then
    __project_prompt_cached_root="$project_root"
    __project_prompt_cached_metadata=""
    if [[ -n "$project_root" && -f "$project_root/package.json" ]]; then
      if command -v node >/dev/null 2>&1; then
        __project_prompt_cached_metadata="$(__project_prompt_read_node_metadata "$project_root")"
      else
        __project_prompt_cached_metadata="JavaScript|||Node unavailable"
      fi
    elif [[ -n "$project_root" ]]; then
      if [[ -f "$project_root/pyproject.toml" ]]; then
        __project_prompt_cached_metadata="Python|||"
      elif [[ -f "$project_root/Cargo.toml" ]]; then
        __project_prompt_cached_metadata="Rust|||"
      elif [[ -f "$project_root/go.mod" ]]; then
        __project_prompt_cached_metadata="Go|||"
      elif [[ -f "$project_root/composer.json" ]]; then
        __project_prompt_cached_metadata="PHP|||"
      fi
    fi
  fi

  if [[ -n "${__project_prompt_cached_metadata-}" ]]; then
    IFS='|' read -r language framework client runtime <<< "$__project_prompt_cached_metadata"
    case "$language" in
      JavaScript) language_icon="🟨" ;;
      Python) language_icon="🐍" ;;
      Ruby) language_icon="🔴";;
      Rust) language_icon="🦀" ;;
      Go) language_icon="🐹" ;;
      PHP) language_icon="🐘" ;;
      *) language_icon="📦" ;;
    esac
    project_segment=" \[\033[38;5;214m\]${language_icon} ${language}"
    [[ -n "$framework" ]] && project_segment+=" · 🟩 ${framework}"
    [[ -n "$client" ]] && project_segment+=" · 🔥 ${client}"
    [[ -n "$runtime" ]] && project_segment+=" · 👟 ${runtime}"
    project_segment+="\[\033[0m\]"
  fi

  if git_root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
    branch="$(git -C "$git_root" branch --show-current)"
    if [[ -z "$branch" ]]; then
      if branch="$(git -C "$git_root" rev-parse --short HEAD 2>/dev/null)"; then
        [[ -n "$branch" ]] && branch="detached@${branch}"
      fi
    fi
    branch_count="$(git -C "$git_root" branch --format='%(refname:short)' | wc -l)"
    branch_count="${branch_count//[[:space:]]/}"
    git_segment=" \[\033[38;5;141m\]🌿 ${branch:-no branch} (${branch_count} local branches)\[\033[0m\]"
  fi

  PS1="\[\033[38;5;39m\]\w\[\033[0m\]${project_segment}${git_segment}\n\[\033[38;5;82m\]❯ \[\033[0m\]"
}

__project_prompt_upgrade_previous="${__project_prompt_original_ps1_saved-}"
if [[ -z "${__project_prompt_original_ps1_saved-}" ]]; then
  __project_prompt_original_ps1="${PS1-}"
  __project_prompt_original_ps1_saved=1
  __project_prompt_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
  __project_prompt_target_root="$(__project_prompt_find_root "$__project_prompt_script_dir")"
fi

# Chain the prompt updater with any existing PROMPT_COMMAND (including arrays).
if [[ -z "${__project_prompt_hook_version-}" ]]; then
  if [[ -n "$__project_prompt_upgrade_previous" ]]; then
    if [[ "${PROMPT_COMMAND-}" == "__project_prompt_update" ]]; then
      PROMPT_COMMAND=""
    elif [[ "${PROMPT_COMMAND-}" == *"; __project_prompt_update" ]]; then
      PROMPT_COMMAND="${PROMPT_COMMAND%; __project_prompt_update}"
    fi
  fi
  if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a "* ]]; then
    PROMPT_COMMAND=(__project_prompt_restore_original_if_outside "${PROMPT_COMMAND[@]}" __project_prompt_update)
  else
    PROMPT_COMMAND="__project_prompt_restore_original_if_outside${PROMPT_COMMAND:+; ${PROMPT_COMMAND}}; __project_prompt_update"
  fi
  __project_prompt_hook_version=2
fi
unset __project_prompt_upgrade_previous

__project_prompt_restore_original_if_outside
__project_prompt_update
