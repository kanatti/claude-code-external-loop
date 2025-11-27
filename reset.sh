#!/bin/bash
set -e

# Clean up generated files and reset state
rm -f loop-state/.done loop-state/.lock loop-state/.prompt-combined.md loop.log

# Reset tasks.json
echo "Resetting loop-state/tasks.json..."
cat > loop-state/tasks.json <<'EOF'
{
  "pending": [
    "demo/project-a",
    "demo/project-b",
    "demo/project-c"
  ],
  "current": null,
  "completed": [],
  "failed": []
}
EOF

echo "Reset complete!"
