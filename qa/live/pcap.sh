#!/bin/bash

# Script to test live IDS capabilities for PCAP. Starts a ping, starts giftids,
# checks stats and alerts. Then issues a reload with a new rule file, checks stats and
# new alerts. Then shuts giftids down.

# Call with following argument:
# runmode string (single/autofp/workers)

#set -e
set -x

if [ $# -ne "1" ]; then
    echo "ERROR call with 1 args: runmode (single/autofp/workers)"
    exit 1;
fi

RUNMODE=$1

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

export PYTHONPATH=python/
# Get listen interface and "ping" target address
IFACE=$(ip r|grep default|awk '{print $5}')
echo $IFACE
GW=$(ip r|grep default|awk '{print $3}')
echo $GW

ping $GW &
PINGPID=$!

# set first rule file
cp qa/live/icmp.rules giftids.rules

# Start GiftIDS, SIGINT after 120 secords. Will close it earlier through
# the unix socket.
timeout --kill-after=240 --preserve-status 120 \
    ./src/giftids -c giftids.yaml -l ./ --pcap=$IFACE --set "pcap.bpf-filter=icmp" -v --set default-rule-path=. --runmode=$RUNMODE &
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

JSON=$(${GIFTIDSSC} -c "dataset-add ipv6-list ip 192.168.1.1" /var/run/giftids/giftids-command.socket)
echo $JSON
if [ "$(echo $JSON | jq -r .message)" != "data added" ]; then
    echo "ERROR unix socket dataset add failed"
    RES=1
fi

# look it up in IPv4 in IPv6 notation
JSON=$(${GIFTIDSSC} -c "dataset-lookup ipv6-list ip ::ffff:c0a8:0101" /var/run/giftids/giftids-command.socket)
echo $JSON
if [ "$(echo $JSON | jq -r .message)" != "item found in set" ]; then
    echo "ERROR unix socket dataset lookup failed"
    RES=1
fi

# fail to add junk
JSON=$(${GIFTIDSSC} -c "dataset-add ipv6-list ip ::ffff:c0a8:0z0z" /var/run/giftids/giftids-command.socket)
echo $JSON
if [ "$(echo $JSON | jq -r .message)" != "failed to add data" ]; then
    echo "ERROR unix socket dataset added junk"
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
if [ "$(echo $JSON | jq -r .message)" != "PCAP_DEV" ]; then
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
