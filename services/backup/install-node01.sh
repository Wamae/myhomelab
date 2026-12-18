#!/bin/sh
# The backup drive and the NAS shares, on node-01. Safe to repeat.
#   - NFS (v4, TCP 2049): the drive's Proxmox folder, for this PC and node-02
#   - Proxmox storage "backup-drive" and the nightly backup job
#   - Samba: the Media share (/tank/media) and the TimeMachine share (on the drive), user "media"
#   - lab-backup, run on plug-in (udev) and by timers (snapshots, metrics)
#   - this PC's firewall rules
# The drive's encrypted pool is made once by hand, because that erases the disk (docs/storage-and-backups.md).
# Usage: install-node01.sh <node-01 address> <node-02 address> <home network, CIDR> <Telegram chat ID>
set -eu
self=$1 peer=$2 lan=$3 chat=$4
here=$(dirname "$0")

missing=""
command -v exportfs > /dev/null || missing="$missing nfs-kernel-server"
command -v smbd > /dev/null || missing="$missing samba"
command -v rsync > /dev/null || missing="$missing rsync"
if [ -n "$missing" ]; then
  # shellcheck disable=SC2086
  DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends $missing > /dev/null
fi

# NFS. "mp": exported only while the drive is mounted, so nothing ever lands on the PC's own disk
install -m 644 "$here/nfs.conf" /etc/nfs.conf.d/lab-backup.conf
mkdir -p /etc/exports.d
opts=rw,sync,no_subtree_check,no_root_squash,mp
echo "/mnt/backup/proxmox $self($opts) $peer($opts)" > /etc/exports.d/lab-backup.exports
systemctl enable -q nfs-server
systemctl restart nfs-server
exportfs -ra

# Firewall: this PC's own file (the shared cluster.fw is left alone)
fw=/etc/pve/nodes/$(hostname)/host.fw
sed -e "s#@NODE02@#$peer#" -e "s#@LAN@#$lan#" "$here/host.fw" > "$fw.new"
mv "$fw.new" "$fw"
pve-firewall compile > /dev/null

# Proxmox storage and the nightly job
if ! pvesm status --storage backup-drive > /dev/null 2>&1; then
  # soft: if the drive is away, a backup fails instead of hanging
  pvesm add nfs backup-drive --server "$self" --export /mnt/backup/proxmox --content backup \
    --options vers=4.2,soft,timeo=150,retrans=3 \
    --prune-backups keep-daily=7,keep-weekly=4,keep-monthly=6
fi
job() {
  pvesh "$@" --schedule 02:45 --all 1 --storage backup-drive --mode snapshot --compress zstd \
    --enabled 1 --notes-template '{{guestname}}' --comment lab-backup
}
if pvesh get /cluster/backup/lab-nightly > /dev/null 2>&1; then
  job set /cluster/backup/lab-nightly
else
  job create /cluster/backup --id lab-nightly
fi

# Samba user "media" owns the shared files. Its password: /etc/lab-backup/samba_password
install -d -m 700 /etc/lab-backup
id media > /dev/null 2>&1 || useradd --system --user-group --no-create-home --shell /usr/sbin/nologin media
if [ ! -s /etc/lab-backup/samba_password ]; then
  (umask 077; openssl rand -base64 18 | tr -d '\n/+=' > /etc/lab-backup/samba_password)
fi
pw=$(cat /etc/lab-backup/samba_password)
printf '%s\n%s\n' "$pw" "$pw" | smbpasswd -s -a media > /dev/null
chown -R media:media /tank/media
[ -d /mnt/backup/timemachine ] && chown media:media /mnt/backup/timemachine
install -m 644 "$here/smb.conf" /etc/samba/smb.conf
testparm -s > /dev/null 2>&1
systemctl enable -q smbd
systemctl restart smbd
systemctl disable -q --now nmbd 2> /dev/null || true

# lab-backup, its settings, the plug-in rule and the timers
install -m 755 "$here/lab-backup" /usr/local/sbin/lab-backup
printf 'TELEGRAM_CHAT_ID=%s\n' "$chat" > /etc/lab-backup.conf
install -m 644 "$here/media-README.md" /tank/media/README.md
install -m 644 "$here/90-lab-backup.rules" /etc/udev/rules.d/90-lab-backup.rules
udevadm control --reload
for u in lab-backup-attach.service lab-backup-snapshot.service lab-backup-snapshot.timer \
         lab-backup-metrics.service lab-backup-metrics.timer; do
  install -m 644 "$here/$u" "/etc/systemd/system/$u"
done
systemctl daemon-reload
systemctl enable -q --now lab-backup-snapshot.timer lab-backup-metrics.timer
/usr/local/sbin/lab-backup metrics
echo "backup: installed"
