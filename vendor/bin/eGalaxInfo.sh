#!/vendor/bin/sh
TAG="VM1-USB-Touch"

decrypt=$(getprop vold.decrypt)
if [ "$decrypt" != "trigger_restart_framework" ]; then
    log -p v -t "$TAG" "vold.decrypt= $decrypt, wait system more stable"
    exit 0
fi

fw=$(getprop ro.vendor.hon.touch.ver.fw)
if [ "$fw" != "" ]; then
    exit 0
fi

if ! cd "/data/vendor/eGTouch"; then
    log -p e -t "$TAG" "Failed to cd to /data/vendor/eGTouch"
    exit 1
fi

# Read controller information (Retry mechanism)
retry=0
while [ $retry -lt 5 ]
do
    retry=$(( retry + 1 ))

    rm -f "eGalaxInfo.txt"
    /vendor/bin/eGalaxInfo
    
    if [ $? -eq 0 ] && [ -f "eGalaxInfo.txt" ]; then
        # FW Type
        TYPE_ORIG=$(grep -o "FW Type: [^ ]* Series" "eGalaxInfo.txt" | sed 's/FW Type: //')

        # FW Model
        MODEL_VAL=$(grep -o "FW Model: [^ ]*" "eGalaxInfo.txt" | sed 's/FW Model: //')

        # FW Version
        VERSION_VAL=$(grep -o "FW Version: [^ ]*" "eGalaxInfo.txt" | sed 's/FW Version: //')

        if [ -n "$VERSION_VAL" ]; then
            if [ "$TYPE_ORIG" != "BootLoader" ]; then
                setprop ro.vendor.hon.touch.usb.type "$TYPE_ORIG"
                log -p v -t "$TAG" "Set USB Type: $TYPE_ORIG"
            fi

            setprop ro.vendor.hon.touch.usb.model "$MODEL_VAL"
            log -p v -t "$TAG" "Set USB Model: $MODEL_VAL"

            setprop ro.vendor.hon.touch.ver.fw "$VERSION_VAL"
            setprop ro.hon.touch.ver.fw "$VERSION_VAL"
            log -p v -t "$TAG" "TP Controller FW : $VERSION_VAL"

            break
        fi
    fi
    
    log -p v -t "$TAG" "Retry checking Controller FW (Attempt $retry)"
    
    if [ $retry -eq 5 ]; then
        log -p e -t "$TAG" "eGalaxInfo parsing failed after 5 attempts"
        exit 1
    fi
    
    sleep 0.2
done

rm -f "eGalaxInfo.txt"
