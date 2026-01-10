#!/bin/bash

# Monitor ClientFlow console output in real-time

echo "🔍 Monitoring ClientFlow Console Output"
echo "========================================"
echo ""
echo "Watching /tmp/clientflow_console.log"
echo "Press Ctrl+C to stop"
echo ""

# Create log file if it doesn't exist
touch /tmp/clientflow_console.log

# Monitor the log file
tail -f /tmp/clientflow_console.log
