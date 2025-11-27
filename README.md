# Claude Code External Loop

Run repetitive tasks with Claude Code in a headless loop, keeping context clean between iterations.

## Problem

Running many repetitive tasks in a single AI session causes:
- Context bloat → slower responses, higher costs
- Lost progress if session crashes
- Hard to parallelize or resume

## Solution

External loop with persistent state:

```
loop.sh ──► Claude ──► Edit files
   ↑           │
   │           ▼
   └─── loop-state/tasks.json
        { pending: [...],
          current: "task-x",
          completed: [...] }
```

**How it works:**
1. `loop.sh` runs Claude with fresh context each iteration
2. Claude picks a task from `tasks.json`, completes it, updates state
3. Loop continues until all tasks done (`.done` marker created)

## Structure

```
task.md              # Your task instructions (edit this)
permissions.json     # Claude permissions config
loop.sh             # Main loop script
reset.sh            # Reset state to retry tasks
demo.sh             # Run demo

loop-state/         # Internal state (managed by loop)
├── tasks.json      # Task queue and status
├── PROMPT.md       # Loop mechanics prompt
├── .done           # Created when all tasks complete
├── .lock           # Prevents concurrent runs
└── .prompt-combined.md  # Generated combined prompt
```

## Quick Start

**1. Set up permissions** (permissions.json):
```json
{
  "permissions": {
    "additionalDirectories": ["/path/to/your/repo"],
    "allow": [
      "Edit(/path/to/your/repo/**/*)",
      "Write(/path/to/your/repo/**/*)"
    ]
  }
}
```

**2. Define tasks** (loop-state/tasks.json):
```json
{
  "pending": ["demo/project-a", "demo/project-b"],
  "current": null,
  "completed": [],
  "failed": []
}
```

**3. Define task instructions** (task.md):
```markdown
**Task type:** directory path

**What to do:**
1. Find all .txt files in the current task directory
2. Rename each to .md extension
```

**4. Run:**
```bash
./loop.sh
```

**5. Monitor progress:**
```bash
tail -f loop.log
# or
watch cat loop-state/tasks.json
```

## Task Lifecycle

```
pending → current → completed
                 ↘ failed (on error)
```

## Demo

Run the included demo (renames .txt → .md in demo directories):
```bash
./demo.sh  # Resets demo + runs loop automatically
```

## Common Use Cases

- Rename/migrate files across many directories
- Add headers/update imports across codebase
- Generate per-module documentation
- Refactor code directory by directory
