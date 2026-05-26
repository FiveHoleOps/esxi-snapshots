# ESXi Snapshot Monitor

A shell script designed to run natively on VMware ESXi hosts. It checks all registered Virtual Machines for active snapshots and sends a push notification via [ntfy.sh](https://ntfy.sh) if any are found, including the size of the uncommitted delta disks.

## Features
* Runs natively on ESXi (BusyBox `/bin/sh`).
* Uses native `vim-cmd` to safely query VM states and snapshot trees.
* Calculates uncommitted disk space (snapshot size) in MB or GB.
* Sends push notifications using `wget` to ntfy.sh.

## Installation
1. Copy `config.sh.example` to `config.sh` and update it with your personal ntfy URL.
2. Transfer `check_snapshot.sh` and `config.sh` to a persistent VMFS datastore on your ESXi host using `scp` or the Datastore Browser.
   ```bash
   scp config.sh root@<ESXI_IP>:'/vmfs/volumes/<DATASTORE_NAME>/scripts/config.sh'
   scp check_snapshot.sh root@<ESXI_IP>:'/vmfs/volumes/<DATASTORE_NAME>/scripts/check_snapshot.sh'
   ```

## Persistence & Cron Scheduling
ESXi clears its cron configuration on reboot. To schedule this script to run daily (e.g., at Noon UTC) and survive reboots, add the following to `/etc/rc.local.d/local.sh` on your ESXi host just before `exit 0`:

```sh
# Re-create symlink to avoid path parsing errors in cron
ln -sf '/vmfs/volumes/<DATASTORE_NAME>/scripts/check_snapshot.sh' /tmp/check_snapshot.sh

# Inject cron job (Runs at 12:00 PM UTC daily)
/bin/kill $(cat /var/run/crond.pid)
/bin/echo "0 12 * * * /bin/sh /tmp/check_snapshot.sh" >> /var/spool/cron/crontabs/root
crond
```