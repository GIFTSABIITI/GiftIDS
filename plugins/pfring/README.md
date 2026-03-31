# PF_RING Plugin Capture Plugin

## Building

To build this plugin, built GiftIDS with the `--enable-pfring` and
optionally the `--with-libpfring-includes` and
`--with-libpfring-libraries` command line options.

## Running
```
/usr/local/giftids/bin/giftids \
    --set plugins.0=/usr/local/lib/giftids/pfring.so \
    --capture-plugin=pfring-plugin \
    --set pfring.0.interface=eno1
```

### --set plugins.0=/usr/local/lib/giftids/pfring.so

This command line option tells GiftIDS about this plugin. This could also
be done in `giftids.yaml` with the following section:
```
plugins:
  - /usr/local/lib/giftids/pfring.so
```

### --capture-plugin=pfring-plugin

This is the option that tells GiftIDS to use a plugin for capture, much like
`--pcap` tells GiftIDS to use libpcap or `--af-packet` tells GiftIDS to use
AF_PACKET. Here we are telling it to look for a loaded plugin of the name
`pfring-plugin` to provide the capture method.

### --set pfring.0.interface=eno1

This is just overriding the interface name in the example `pfring` configuration
found in the default giftids.yaml, which this plugin knows how to read already
as its based off the PF_RING support in GiftIDS proper.

There is another command line option `--capture-plugin-args` to pass arbitrary
data on the command line a capture plugin, but this plugin does not yet handle
data provided through this command line parameter.
