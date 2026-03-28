#!/bin/bash

# file names
file="services.txt"
logfile="/var/log/health_monitor.log"

dry_run=false

# check for dry run flag
if [ "$1" == "--dry-run" ]; then
    dry_run=true
    echo "Running in dry run mode..."
fi

# counters
total=0
ok=0
recovered=0
failed=0

# check file exists
if [ ! -f "$file" ]; then
    echo "services.txt not found!"
    exit 1
fi

# check empty file
if [ ! -s "$file" ]; then
    echo "services.txt is empty!"
    exit 0
fi

# function for logging
log_msg() {
    time=$(date "+%Y-%m-%d %H:%M:%S")
    echo "$time [$1] $2 - $3" >> "$logfile"
}

# read file line by line
while read service
do
    # skip blank lines
    if [ -z "$service" ]; then
        continue
    fi

    total=$((total+1))

    status=$(systemctl is-active "$service" 2>/dev/null)

    if [ "$status" == "active" ]; then
        ok=$((ok+1))
    else
        echo "$service is not running..."

        if [ "$dry_run" = true ]; then
            echo "would restart $service"
            log_msg "INFO" "$service" "dry run restart"
            recovered=$((recovered+1))
            continue
        fi

        # try restart
        systemctl restart "$service"
        sleep 5

        new_status=$(systemctl is-active "$service" 2>/dev/null)

        if [ "$new_status" == "active" ]; then
            echo "$service recovered"
            log_msg "INFO" "$service" "RECOVERED"
            recovered=$((recovered+1))
        else
            echo "$service failed to restart"
            log_msg "ERROR" "$service" "FAILED"
            failed=$((failed+1))
        fi
    fi

done < "$file"

# =====================
# summary
# =====================

echo ""
echo "User: $(whoami)"
echo "Host: $(hostname)"

echo "------------------------------"
echo "Health Monitor Report"
echo "------------------------------"

echo "Total checked : $total"
echo "Healthy       : $ok"
echo "Recovered     : $recovered"
echo "Failed        : $failed"

echo "------------------------------"
