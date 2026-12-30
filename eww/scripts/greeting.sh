#!/bin/bash
# Greeting widget (top right): one quiet line that changes with the time of day
name=$(getent passwd "$USER" | cut -d: -f5 | cut -d, -f1 | awk '{print $1}')
name=${name:-$USER}
h=$(date +%-H)
if   [ "$h" -lt 5 ];  then echo "rest well, $name"
elif [ "$h" -lt 12 ]; then echo "good morning, $name"
elif [ "$h" -lt 18 ]; then echo "good afternoon, $name"
else                       echo "good evening, $name"
fi
