# FRR Crypto Routes GNS3 Image

This build context creates an Ubuntu 24.04 image that compiles the patched FRR
source inside the container and installs the resulting binaries into a smaller
runtime stage.

Build:

```sh
docker build -t frr-crypto-routes:gns3 /tmp/frr-gns3-context-crypto
```

Smoke tests:

```sh
docker run --rm frr-crypto-routes:gns3 /usr/lib/frr/bgpd --version
docker run --rm frr-crypto-routes:gns3 /usr/lib/frr/bgpd -C -S -p 0 -Z -f /usr/share/frr/crypto-routes-smoke.conf
```

For GNS3, use `frr-crypto-routes:gns3` as the Docker image and keep the default
command. Configure the console command as `/usr/bin/vtysh` if you want the FRR
CLI directly.
