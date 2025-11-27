#!/bin/bash
set -e

# Configuration - User-facing files
TASK_FILE="task.md"
PERMISSIONS_FILE="permissions.json"
LOG_FILE="loop.log"

# Configuration - Loop state files
TASKS_FILE="loop-state/tasks.json"
PROMPT_FILE="loop-state/PROMPT.md"
COMBINED_PROMPT="loop-state/.prompt-combined.md"
DONE_MARKER="loop-state/.done"
LOCK_FILE="loop-state/.lock"

# Configuration - Loop settings
MAX_FAILURES=3  # Stop if this many consecutive failures

log() {
    local msg="[loop] [$(date '+%Y-%m-%d %H:%M:%S')] $1"
    echo "$msg" | tee -a "$LOG_FILE"
}

# Check dependencies
check_dependencies() {
    if ! command -v jq &> /dev/null; then
        echo "Error: jq is required but not installed."
        echo "Install with: brew install jq (macOS) or apt install jq (Linux)"
        exit 1
    fi

    if ! command -v claude &> /dev/null; then
        echo "Error: claude not found. Install Claude Code first."
        exit 1
    fi
}

# Acquire lock to prevent concurrent runs
acquire_lock() {
    if [ -f "$LOCK_FILE" ]; then
        local pid=$(cat "$LOCK_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            echo "Error: Another instance is running (PID: $pid)"
            exit 1
        else
            echo "Warning: Stale lock file found, removing"
            rm -f "$LOCK_FILE"
        fi
    fi
    echo $$ > "$LOCK_FILE"
    trap "rm -f $LOCK_FILE" EXIT
}

# Get counts from tasks.json
get_counts() {
    local pending=$(jq '.pending | length' "$TASKS_FILE")
    local completed=$(jq '.completed | length' "$TASKS_FILE")
    local failed=$(jq '.failed | length' "$TASKS_FILE")
    local current=$(jq -r '.current // "null"' "$TASKS_FILE")
    echo "$pending $completed $failed $current"
}

# Print status
print_status() {
    read -r pending completed failed current <<< "$(get_counts)"
    local total=$((pending + completed + failed))
    if [ "$current" != "null" ]; then
        total=$((total + 1))
    fi
    echo "Status: $completed completed, $pending pending, $failed failed (total: $total)"
    if [ "$current" != "null" ]; then
        echo "Current: $current"
    fi
}

# Main loop
main() {
    check_dependencies
    acquire_lock

    # Check required files exist
    if [ ! -f "$TASKS_FILE" ]; then
        echo "Error: $TASKS_FILE not found."
        echo "Create it with: echo '{\"pending\": [...], \"current\": null, \"completed\": [], \"failed\": []}' > loop-state/tasks.json"
        exit 1
    fi

    if [ ! -f "$PROMPT_FILE" ]; then
        echo "Error: $PROMPT_FILE not found."
        exit 1
    fi

    if [ ! -f "$TASK_FILE" ]; then
        echo "Error: $TASK_FILE not found. Create it with your task instructions."
        exit 1
    fi

    # Clean up any existing done marker
    rm -f "$DONE_MARKER"

    log "Starting external loop"
    print_status

    local consecutive_failures=0
    local iteration=0

    while [ ! -f "$DONE_MARKER" ]; do
        iteration=$((iteration + 1))
        log "━━━ Iteration $iteration ━━━"
        print_status

        # Check if there's work to do
        read -r pending completed failed current <<< "$(get_counts)"

        if [ "$pending" -eq 0 ] && [ "$current" = "null" ]; then
            log "All tasks completed!"
            touch "$DONE_MARKER"
            break
        fi

        # Build combined prompt: PROMPT.md + task.md
        log "Building prompt..."
        cat "$PROMPT_FILE" "$TASK_FILE" > "$COMBINED_PROMPT"

        # Run claude
        log "Running claude..."

        if cat "$COMBINED_PROMPT" | claude --print --settings "$PERMISSIONS_FILE" 2>&1 | tee -a "$LOG_FILE"; then
            log "Claude completed successfully"
            consecutive_failures=0
        else
            log "Claude exited with error"
            consecutive_failures=$((consecutive_failures + 1))

            if [ $consecutive_failures -ge $MAX_FAILURES ]; then
                log "Too many consecutive failures ($MAX_FAILURES), stopping"
                exit 1
            fi

            # Brief pause before retry
            sleep 2
        fi

        # Small delay between iterations
        sleep 1
    done

    log "━━━ Loop completed ━━━"
    print_status
}

main "$@"
