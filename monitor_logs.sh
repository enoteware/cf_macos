#!/bin/bash

# ClientFlow Log Monitor Script
# This script monitors both console output and log files in real-time

echo "🔍 ClientFlow Log Monitor"
echo "========================="
echo ""

# Function to find the latest log file
find_latest_log() {
    local log_dir="$HOME/Library/Application Support/ClientFlow/Logs"
    if [ -d "$log_dir" ]; then
        ls -t "$log_dir"/*.log 2>/dev/null | head -1
    fi
}

# Function to monitor console output (when Xcode is running)
monitor_console() {
    echo "📺 Monitoring Xcode console output..."
    echo "Note: Make sure Xcode console is visible and app is running"
    echo "Press Ctrl+C to stop monitoring"
    echo ""

    # This would typically require lldb or some Xcode integration
    # For now, we'll focus on file-based monitoring
    echo "💡 Tip: In Xcode, go to View → Debug Area → Show Debug Area"
    echo "   to see console output directly in Xcode"
    echo ""
}

# Function to monitor log files
monitor_logs() {
    local log_file=$(find_latest_log)

    if [ -z "$log_file" ]; then
        echo "⏳ Waiting for log files to be created..."
        echo "   (Run the ClientFlow app first to generate logs)"
        echo ""

        # Wait for log directory to exist
        while [ ! -d "$HOME/Library/Application Support/ClientFlow/Logs" ]; do
            sleep 2
        done

        echo "📁 Log directory found! Waiting for first log file..."
        while [ -z "$log_file" ]; do
            log_file=$(find_latest_log)
            sleep 1
        done
    fi

    echo "📄 Monitoring log file: $log_file"
    echo "Press Ctrl+C to stop monitoring"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""

    # Monitor the log file in real-time
    tail -f "$log_file" 2>/dev/null || echo "❌ Could not read log file. Check permissions."
}

# Function to show current logs
show_current_logs() {
    local log_file=$(find_latest_log)

    if [ -z "$log_file" ]; then
        echo "❌ No log files found."
        echo "   Run the ClientFlow app first to generate logs."
        return 1
    fi

    echo "📄 Current log file: $log_file"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""

    if [ -f "$log_file" ]; then
        cat "$log_file" 2>/dev/null || echo "❌ Could not read log file. Check permissions."
    else
        echo "❌ Log file not found: $log_file"
    fi
}

# Function to show log directory info
show_log_info() {
    local log_dir="$HOME/Library/Application Support/ClientFlow/Logs"

    echo "📂 Log Directory: $log_dir"
    echo ""

    if [ -d "$log_dir" ]; then
        echo "📄 Log files:"
        ls -la "$log_dir"/*.log 2>/dev/null || echo "   No log files found"
        echo ""
        echo "💾 Disk usage:"
        du -sh "$log_dir" 2>/dev/null || echo "   Could not check disk usage"
    else
        echo "❌ Log directory does not exist yet."
        echo "   It will be created when you first run the ClientFlow app."
    fi
    echo ""
}

# Main menu
case "${1:-}" in
    "monitor"|"-m")
        monitor_logs
        ;;
    "current"|"-c")
        show_current_logs
        ;;
    "info"|"-i")
        show_log_info
        ;;
    "console"|"-x")
        monitor_console
        ;;
    "help"|"-h"|"--help")
        echo "ClientFlow Log Monitor"
        echo "Usage: $0 [command]"
        echo ""
        echo "Commands:"
        echo "  monitor, -m    Monitor log files in real-time (default)"
        echo "  current, -c    Show current log file contents"
        echo "  info, -i       Show log directory information"
        echo "  console, -x    Show console monitoring instructions"
        echo "  help, -h       Show this help"
        echo ""
        echo "Examples:"
        echo "  $0              # Start monitoring logs"
        echo "  $0 current      # Show current logs"
        echo "  $0 info         # Show log directory info"
        ;;
    *)
        echo "🚀 Starting log monitoring..."
        echo ""
        monitor_logs
        ;;
esac