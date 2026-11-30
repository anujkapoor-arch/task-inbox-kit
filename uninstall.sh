#!/bin/bash
# Stops the schedule. Leaves your data, config and .env in place.
LABEL="com.task-inbox.collector"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null && echo "Schedule stopped." || echo "Schedule was not running."
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
echo "To remove everything, delete this folder."
