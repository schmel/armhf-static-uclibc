#!/bin/sh

# telegram cred
channel=-4----------8
token=1---------8:A---------------------------------

sleep 60

rec_dir=/var/run/sdcard/1/DCIM

if [ ! -d $rec_dir ] ; then
exit
fi

export PATH=/var/run/sdcard/1/bin:$PATH

rm -f /bin/touch
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/find
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/sort
ln -s /var/run/sdcard/1/bin/busybox /usr/bin/touch


send_video() {
    state="/tmp/last_video.marker"

    [[ -f "$state" ]] || touch "$state"

    find "${rec_dir}" -type f -name '*.media' -newer "$state" |
    sort | while read file; do

        curl -s -k -F document=@"$file" \
            "https://api.telegram.org/bot${token}/sendDocument?chat_id=${channel}"

        touch -r "$file" "$state"
    done
}

send_snapshot() {
    state="/tmp/last_snapshot.marker"

    [[ -f "$state" ]] || touch "$state"

    find "${rec_dir}" -type f -name '*.jpg' -newer "$state" |
    sort | while read snapshot; do

        curl -s -k -X POST \
            "https://api.telegram.org/bot${token}/sendPhoto?chat_id=${channel}" \
            -H "Content-Type: multipart/form-data" \
            -F "photo=@${snapshot}" \
            -F "caption=${hostname}, $(date +"%F %T")"

        touch -r "$snapshot" "$state"

        sleep 1
    done
}

while true; do
    send_snapshot
    send_video
    sleep 5
done

