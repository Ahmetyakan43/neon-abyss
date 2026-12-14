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
