#!/bin/bash
set -e

echo "Resetting demo to original state..."

# Rename .md files back to .txt in all demo directories
echo "Renaming .md files back to .txt..."

for dir in demo/project-a demo/project-b demo/project-c; do
    if [ -d "$dir" ]; then
        echo "  Processing $dir..."
        for file in "$dir"/*.md; do
            if [ -f "$file" ]; then
                base="${file%.md}"
                mv "$file" "${base}.txt"
                echo "    Renamed $(basename "$file") → $(basename "${base}.txt")"
            fi
        done
    fi
done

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

# Remove .done marker if it exists
if [ -f loop-state/.done ]; then
    echo "Removing .done marker..."
    rm loop-state/.done
fi

# Remove combined prompt if it exists
if [ -f loop-state/.prompt-combined.md ]; then
    echo "Removing combined prompt..."
    rm loop-state/.prompt-combined.md
fi

echo "Demo reset complete!"
echo ""
echo "Demo directories now contain .txt files:"
echo "  demo/project-a: readme.txt, notes.txt"
echo "  demo/project-b: todo.txt, changelog.txt, ideas.txt"
echo "  demo/project-c: spec.txt"
echo ""

read -p "Press Enter to start loop.sh (or Ctrl+C to cancel)..."

./loop.sh
