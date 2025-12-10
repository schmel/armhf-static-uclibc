#!/bin/sh

# Эта версия требует ffmpeg

# telegram cred
channel=-4----------8
token=1---------8:A---------------------------------

sleep 120

rec_dir=/var/run/sdcard/1/DCIM
tmp_dir=/var/run/sdcard/1/tmp
conf_file="/tmp/etc/config/ipcam.conf"

if [ ! -d $rec_dir ] ; then
    exit
fi

export PATH=/var/run/sdcard/1/bin:$PATH

rm -f /bin/touch
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/find
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/sort
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/touch
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/basename
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/date
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/cut

SCRIPT_START=$(date +%s)

# start if record mode = alarm

if [ -f "$conf_file" ]; then
    mode=$(grep -E "^record_mode=" "$conf_file" | cut -d "=" -f 2)
else
    echo "Config file not found: $conf_file"
    exit 1
fi

if [ "$mode" != "2" ]; then
    echo "record_mode=$mode - is not alarm mode"
    exit 0
fi

mkdir -p $tmp_dir
rm -rf $tmp_dir/*.*

sent_state="/tmp/sent_video_folders.list"
[ -f "$sent_state" ] || touch "$sent_state"

send_video_folders() {
    find "$rec_dir" -type d | while read folder; do
        base="$(basename "$folder")"

        case "$base" in
            *_*) ;;
            *) continue ;;
        esac

        start_ts=$(echo "$base" | cut -d "_" -f 1)

        [ "$start_ts" -lt "$SCRIPT_START" ] && continue

        grep -qx "$base" "$sent_state" && continue

        ls "$folder"/*.media >/dev/null 2>&1 || continue

        TMP="${tmp_dir}/full_$$"
        FULL_MEDIA="$TMP.media"
        FULL_MP4="$TMP.mp4"

        rm -f "$FULL_MEDIA" "$FULL_MP4"

        for f in $(ls "$folder"/*.media | sort); do
            cat "$f" >> "$FULL_MEDIA"
        done

        ffmpeg -y -i "$FULL_MEDIA" -c copy "$FULL_MP4" >/dev/null 2>&1

        if [ -f "$FULL_MP4" ]; then
            curl -s -k -F video=@"$FULL_MP4" \
                "https://api.telegram.org/bot${token}/sendVideo?chat_id=${channel}" >/dev/null 2>&1
        fi
        echo "$base" >> "$sent_state"
        rm -f "$FULL_MEDIA" "$FULL_MP4"
        sleep 30
    done
}

while true; do
    send_video_folders
    sleep 30
done
