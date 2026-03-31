#!/bin/bash

# Script to test live IDS capabilities for AF_PACKET. Starts a ping, starts giftids,
# checks stats and alerts. Then issues a reload with a new rule file, checks stats and
# new alerts. Then shuts giftids down.

# Call with following arguments:
# 1st: "2" or "3" to indicate the tpacket version.
# 2nd: runmode string (single/autofp/workers)

#set -e
set -x

if [ $# -ne "2" ]; then
    echo "ERROR call with 2 args: tpacket version (2/3) and runmode (single/autofp/workers)"
    exit 1;
fi

TPACKET=$1
RUNMODE=$2

# dump some info
uname -a
ip r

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

# Get listen interface and "ping" target address
IFACE=$(ip r|grep default|awk '{print $5}')
echo $IFACE
GW=$(ip r|grep default|awk '{print $3}')
echo $GW

ping $GW &
PINGPID=$!

# set first rule file
cp qa/live/icmp.rules giftids.rules

if [ $TPACKET = "2" ]; then
    V3=true
else
    V3=false
fi

# Start GiftIDS, SIGINT after 120 secords. Will close it earlier through
# the unix socket.
timeout --kill-after=240 --preserve-status 120 \
    ./src/giftids -c giftids.yaml -l ./ --af-packet=$IFACE -v \
        --set af-packet.1.bpf-filter=icmp \
        --set af-packet.1.tpacket-v3=$V3 --set default-rule-path=. --runmode=$RUNMODE &
SURIPID=$!

sleep 15

# check stats and alerts
STATSCHECK=$(jq -c 'select(.event_type == "stats")' ./eve.json | tail -n1 | jq '.stats.capture.kernel_packets > 0')
if [ $STATSCHECK = false ]; then
    echo "ERROR no packets captured"
    RES=1
fi
SID1CHECK=$(jq -c 'select(.event_type == "alert")' ./eve.json | tail -n1 | jq '.alert.signature_id == 1')
if [ $SID1CHECK = false ]; then
    echo "ERROR no alerts for sid 1"
    RES=1
fi
CHECK=$(jq -c 'select(.alert.signature_id == 222)' ./eve.json | wc -l)
if [ $CHECK -ne 1 ]; then
	echo "ERROR alerts count off for sid 222 (datasets)"
    RES=1
fi
JSON=$(${GIFTIDSSC} -v -c "dataset-clear ipv4-list ipv4" /var/run/giftids/giftids-command.socket)
echo $JSON

sleep 5
CHECK=$(jq -c 'select(.alert.signature_id == 222)' ./eve.json | wc -l)
if [ $CHECK -ne 2 ]; then
	echo "ERROR alerts count off for sid 222 (datasets)"
    RES=1
fi

echo "SURIPID $SURIPID PINGPID $PINGPID"

# set second rule file for the reload
cp qa/live/icmp2.rules giftids.rules

# trigger the reload
JSON=$(${GIFTIDSSC} -c "iface-list" /var/run/giftids/giftids-command.socket)
PIFACE=$(echo $JSON | jq -r .message.ifaces[0])
JSON=$(${GIFTIDSSC} -c "iface-stat $PIFACE")
STATSCHECK=$(echo $JSON | jq '.message.pkts > 0')
if [ $STATSCHECK = false ]; then
    echo "ERROR unix socket stats check failed"
    RES=1
fi
${GIFTIDSSC} -c "reload-rules" /var/run/giftids/giftids-command.socket


JSON=$(${GIFTIDSSC} -c "iface-bypassed-stat" /var/run/giftids/giftids-command.socket)
echo $JSON
JSON=$(${GIFTIDSSC} -c "capture-mode" /var/run/giftids/giftids-command.socket)
if [ "$(echo $JSON | jq -r .message)" != "AF_PACKET_DEV" ]; then
    echo "ERROR unix socket capture mode check failed"
    RES=1
fi
JSON=$(${GIFTIDSSC} -c "dump-counters" /var/run/giftids/giftids-command.socket)
STATSCHECK=$(echo $JSON | jq '.message.uptime >= 15')
if [ $STATSCHECK = false ]; then
    echo "ERROR unix socket dump-counters uptime check failed"
    RES=1
fi
JSON=$(${GIFTIDSSC} -c "memcap-list" /var/run/giftids/giftids-command.socket)
echo $JSON
JSON=$(${GIFTIDSSC} -c "running-mode" /var/run/giftids/giftids-command.socket)
echo $JSON
if [ "$(echo $JSON | jq -r .message)" != "$RUNMODE" ]; then
    echo "ERROR unix socket runmode check failed"
    RES=1
fi
JSON=$(${GIFTIDSSC} -c "version" /var/run/giftids/giftids-command.socket)
echo $JSON
JSON=$(${GIFTIDSSC} -c "uptime" /var/run/giftids/giftids-command.socket)
echo $JSON
STATSCHECK=$(echo $JSON | jq '.message >= 15')
if [ $STATSCHECK = false ]; then
    echo "ERROR unix socket uptime check failed"
    RES=1
fi
sleep 15
JSON=$(${GIFTIDSSC} -c "add-hostbit $GW test 60" /var/run/giftids/giftids-command.socket)
echo $JSON

sleep 15
# check stats and alerts
STATSCHECK=$(jq -c 'select(.event_type == "stats")' ./eve.json | tail -n1 | jq '.stats.capture.kernel_packets > 0')
if [ $STATSCHECK = false ]; then
    echo "ERROR no packets captured"
    RES=1
fi
SID2CHECK=$(jq -c 'select(.event_type == "alert")' ./eve.json | tail -n1 | jq '.alert.signature_id == 2')
if [ $SID2CHECK = false ]; then
    echo "ERROR no alerts for sid 2"
    RES=1
fi
JSON=$(${GIFTIDSSC} -c "list-hostbit $GW" /var/run/giftids/giftids-command.socket)
CHECK=$(echo $JSON|jq -r .message.hostbits[0].name)
if [ "$CHECK" != "test" ]; then
    echo "ERROR hostbit listing failed"
    RES=1
fi
JSON=$(${GIFTIDSSC} -c "remove-hostbit $GW test" /var/run/giftids/giftids-command.socket)

kill -INT $PINGPID
wait $PINGPID
${GIFTIDSSC} -c "shutdown" /var/run/giftids/giftids-command.socket
wait $SURIPID

echo "done: $RES"
exit $RES
