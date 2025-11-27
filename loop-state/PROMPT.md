# External Loop Task Runner

You are part of an external loop system. Your job is to process ONE task per invocation.

## Step 1: Read State

Read `tasks.json`:
```json
{
  "pending": ["task1", "task2", ...],
  "current": null | "in_progress_task",
  "completed": ["done1", ...],
  "failed": ["error1", ...]
}
```

## Step 2: Pick Task

- If `current` is set → resume/retry that task
- Else if `pending` is not empty → move first item to `current`, update file
- Else → create `.done` marker and exit

## Step 3: Execute Task

See the **Task Instructions** section below. The `current` value tells you which item to process.

## Step 4: Update State

**On success:** Move `current` to `completed`, set `current` to null

**On failure:** Move `current` to `failed`, set `current` to null

Always write the updated `tasks.json` before exiting.

## Step 5: Check Completion

If `pending` is empty and `current` is null → create empty `.done` file

## Rules

1. Process **ONE task only** then exit
2. Always update `tasks.json` before exiting
3. Never leave `current` set when done with a task
4. Create `.done` only when all pending tasks are processed
