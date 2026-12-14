#!/bin/bash
# Emülatörde APK'yı kurar, açar, ekran görüntüsü alır. İsteğe bağlı: TAPS="x,y;x,y" ile dokunuş gönderir.
PKG=com.neonabyss.game
mkdir -p shots
adb install -r neon-abyss.apk || { echo "KURULUM BASARISIZ"; exit 1; }
adb logcat -c
adb shell am start -W -n $PKG/.MainActivity
sleep 25
adb shell wm size
adb shell dumpsys window | grep -m3 -iE "mCurrentRotation|mRotation" || true
echo "pid: $(adb shell pidof $PKG)"
adb exec-out screencap -p > shots/01-acilis.png

n=2
IFS=';' read -ra T <<< "$TAPS"
for t in "${T[@]}"; do
  [ -z "$t" ] && continue
  if [[ "$t" == s:* ]]; then
    # surukle: s:x1,y1,x2,y2,ms  (arka planda basili tutar, 3 sn sonra goruntu alir)
    IFS=',' read -r x1 y1 x2 y2 ms <<< "${t#s:}"
    echo "surukle: $x1 $y1 -> $x2 $y2 ($ms ms)"
    adb shell input swipe "$x1" "$y1" "$x2" "$y2" "$ms" &
    SW=$!
    sleep 3
    adb exec-out screencap -p > "shots/$(printf %02d $n)-surukle.png"
    wait $SW
    n=$((n+1))
    continue
  fi
  x=${t%,*}; y=${t#*,}
  echo "dokun: $x $y"
  adb shell input tap "$x" "$y"
  sleep 6
  adb exec-out screencap -p > "shots/$(printf %02d $n)-dokunus.png"
  n=$((n+1))
done

echo "pid sonda: $(adb shell pidof $PKG)"
adb logcat -d > shots/logcat.txt
echo "--- cokme / hata satirlari ---"
grep -E "FATAL EXCEPTION|AndroidRuntime|Process $PKG.*died|ANR in $PKG|Console|chromium.*(Uncaught|Error)" shots/logcat.txt | head -40
echo "--- bitti ---"
[ -n "$(adb shell pidof $PKG)" ] && echo "UYGULAMA CALISIYOR" || { echo "UYGULAMA KAPANMIS"; exit 1; }
