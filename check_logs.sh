#!/bin/bash

# Check ClientFlow logs from unified logging system

echo "🔍 ClientFlow Recent Logs"
echo "========================="
echo ""

# Get logs from the last 2 minutes
log show --predicate 'process == "ClientFlow"' --last 2m --style compact 2>/dev/null | grep -E "\[ProjectListView\]|\[ContentView\]|\[TaskListView\]|\[TaskListViewModel\]|ProjectListViewModel|fetchProjects|fetchTasks"

echo ""
echo "To monitor in real-time, run:"
echo "  log stream --predicate 'process == \"ClientFlow\"' --style compact"
