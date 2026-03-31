#!/bin/bash

# Script to test live IDS capabilities for DPDK using DPDK's null interface.
# Connects over unix socket. Issues a reload. Then shuts giftids down.

#set -e
set -x

if [ $# -ne "1" ]; then
    echo "ERROR call with 1 args: path to yaml to use"
    exit 1;
fi

YAML=$1

# dump some info
uname -a

# remove eve.json from previous run
if [ -f eve.json ]; then
    rm eve.json
fi

if [ -e ./rust/target/release/giftidssc ]; then
    GIFTIDSSC=./rust/target/release/giftidssc
else
    GIFTIDSSC=./rust/target/debug/giftidssc
fi

RES=0

# set first rule file
cp qa/live/icmp.rules giftids.rules

# Start GiftIDS, SIGINT after 120 secords. Will close it earlier through
# the unix socket.
timeout --kill-after=240 --preserve-status 120 \
    ./src/giftids -c $YAML -l ./ --dpdk -v --set default-rule-path=. &
SURIPID=$!

sleep 15

# check stats and alerts
STATSCHECK=$(jq -c 'select(.event_type == "stats")' ./eve.json | tail -n1 | jq '.stats.capture.packets > 0')
if [ $STATSCHECK = false ]; then
    echo "ERROR no packets captured"
    RES=1
fi

echo "SURIPID $SURIPID"

# set second rule file for the reload
cp qa/live/icmp2.rules giftids.rules

# trigger the reload
${GIFTIDSSC} -c "reload-rules" /var/run/giftids/giftids-command.socket

sleep 15

# check stats and alerts
STATSCHECK=$(jq -c 'select(.event_type == "stats")' ./eve.json | tail -n1 | jq '.stats.capture.packets > 0')
if [ $STATSCHECK = false ]; then
    echo "ERROR no packets captured"
    RES=1
fi

${GIFTIDSSC} -c "shutdown" /var/run/giftids/giftids-command.socket
wait $SURIPID

echo "done: $RES"
exit $RES
