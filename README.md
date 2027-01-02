# Project Prompt

`project-prompt.sh` is a Bash prompt helper that shows project details and Git
information while you work inside the project containing the script.

<img width="934" height="190" alt="Screenshot 2027-01-01 181516" src="https://github.com/user-attachments/assets/5c37de55-d293-422a-8377-6ae3796ce43b" />

## Usage

Source the script into an interactive Bash shell:

```bash
source /path/to/project-prompt/project-prompt.sh
```

To load it for every Bash session, add that `source` command to `~/.bashrc`.
The script finds the nearest supported project manifest or Git root above its
own location and enables the custom prompt only inside that directory tree.
When you leave the tree, it restores the prompt that was in use before the
script was sourced.

## What the prompt shows

- The current working directory.
- The detected project language: JavaScript, Python, Rust, Go, or PHP.
- For JavaScript projects, the first detected framework among Vue, React, Next,
  Nuxt, Angular, and Svelte, plus Firebase or Supabase when present.
- For JavaScript projects, the Node.js runtime version.
- For Git repositories, the current branch (or detached commit) and the number
  of local branches.

Language detection uses `package.json`, `pyproject.toml`, `Cargo.toml`,
`go.mod`, or `composer.json`. Git information is shown when the current
directory is inside a Git working tree. 

## Showcase

https://github.com/user-attachments/assets/4d53ef4a-413d-446d-8963-cee54b8b4673

## Requirements

- Bash, since the script uses Bash-specific prompt and shell features.
- Git is optional; it is needed only to show Git details.
- Node.js is optional; it is needed to show JavaScript framework, client, and
  runtime details.

## Visual indicators

- Language icons identify JavaScript, Python, Rust, Go, and PHP projects.
- Frameworks use 🟩, clients use 🔥, and JavaScript runtime details use 👟.
- Git branch and local-branch information uses 🌿.

## Donations

- CashApp: `$JHeroGR`

## License

- GNU GPLv3 
