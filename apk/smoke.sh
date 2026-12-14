#!/bin/bash
# Emülatörde APK'nın tam turu. Hata olsa da devam eder; her adımın ekran görüntüsü shots/ altına kaydedilir.
# Girdiler: neon-abyss.apk (denenecek), old.apk (varsa: üstüne güncelleme denenir), TAPS (ek dokunuşlar)
PKG=com.neonabyss.game
ACT=$PKG/.MainActivity
mkdir -p shots
N=1
FAIL=0

note(){ echo; echo "=================== $* ==================="; }
shot(){ adb exec-out screencap -p > "shots/$(printf %02d $N)-$1.png"; echo "[ekran $N] $1"; N=$((N+1)); }
dump(){ adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml ui.xml >/dev/null 2>&1; }
key(){ adb shell input keyevent "$1"; }
alive(){ [ -n "$(adb shell pidof $PKG | tr -d '\r')" ]; }
# metne göre dokun (uiautomator ile). Bulamazsa FAIL sayar.
tap_t(){
  local q="$1" out="" tries=0
  while [ $tries -lt 3 ]; do
    dump
    out=$(python3 apk/tap_text.py "$q") && break
    tries=$((tries+1)); sleep 2
  done
  if [ $tries -ge 3 ]; then
    echo "!! '$q' bulunamadi ($out)"; FAIL=$((FAIL+1))
    cp ui.xml "shots/ui-yok-$N.xml" 2>/dev/null
    return 1
  fi
  local x=${out% *} y=${out#* }
  echo "-> dokun '$q' ($x,$y)"
  adb shell input tap "$x" "$y"
}
# parmağı arka planda basılı tutup sürükle (hareket çubuğu); $1..$4 = x1 y1 x2 y2, $5 = ms
hold_drag(){ adb shell input swipe "$1" "$2" "$3" "$4" "$5" & DRAG_PID=$!; }
diag(){ adb logcat -d | grep "NA_DIAG" | sed 's/^.*NA_DIAG/NA_DIAG/' | cut -c1-230 | tail -${1:-12}; }
cur_state(){ adb logcat -d | grep 'NA_DIAG state' | tail -1 | sed -E 's/.*"st":"([a-z]+)".*/\1/'; }
settle_levelup(){ # seviye atlama kartları açıksa bir kart seç
  if [ "$(cur_state)" = "levelup" ]; then shot "seviye-kartlari"; tap_t "yeni"; sleep 2; shot "kart-secildi"; fi
}

adb wait-for-device
adb logcat -G 16M >/dev/null 2>&1
adb shell wm size
adb shell wm density

note "1) KURULUM / GUNCELLEME"
if [ -f old.apk ]; then
  adb install -r old.apk && echo "eski surum kuruldu" || { echo "!! eski kurulamadi"; FAIL=$((FAIL+1)); }
  adb shell dumpsys package $PKG | grep -E "versionCode|versionName" | head -2
  adb shell am start -W -n $ACT > /dev/null; sleep 10; shot "eski-surum-acilis"
  adb shell am force-stop $PKG
  if adb install -r neon-abyss.apk; then echo "GUNCELLEME TAMAM (ustune kuruldu)"; else
    echo "!! GUNCELLEME BASARISIZ"; FAIL=$((FAIL+1)); adb uninstall $PKG; adb install -r neon-abyss.apk
  fi
else
  adb install -r neon-abyss.apk || { echo "!! KURULUM BASARISIZ"; exit 1; }
fi
adb shell dumpsys package $PKG | grep -E "versionCode|versionName" | head -2

note "2) CEVRIMDISI ACILIS (yazi tipi uygulamanin icinden gelmeli)"
adb shell svc wifi disable; adb shell svc data disable; sleep 3
adb logcat -c
adb shell am start -W -n $ACT | grep -E "Status|TotalTime"
sleep 14
shot "acilis"
tap_t "got it" && sleep 2
shot "menu"
diag 6

if [ -z "$QUICK" ]; then
note "3) MENULER: Hangar sekmeleri, Ayarlar, Nasil Oynanir (geri tusuyla kapanmali)"
tap_t "hangar" && sleep 4 && shot "hangar-ustte"
for tab in "gemiler" "gorunum" "basarimlar" "skorlar"; do
  tap_t "$tab" && sleep 3 && shot "hangar-$tab"
done
key KEYCODE_BACK; sleep 3; shot "hangar-geri-sonrasi-menu"
tap_t "ayarlar" && sleep 4 && shot "ayarlar"
key KEYCODE_BACK; sleep 2
tap_t "nasil oynanir" && sleep 4 && shot "nasil-oynanir"
key KEYCODE_BACK; sleep 3; shot "nasil-geri-sonrasi"

fi

note "4) OYUN: baslat, parmakla surukle, otomatik atis, seviye atlama"
tap_t "=oyna" && sleep 5
shot "oyun-basladi"
hold_drag 500 800 760 620 12000; sleep 4; shot "oyun-surukle"; wait $DRAG_PID
ROUNDS=4; [ -n "$QUICK" ] && ROUNDS=1
for i in $(seq $ROUNDS); do
  hold_drag 500 850 720 650 8000; sleep 7
  if [ "$(cur_state)" = "levelup" ]; then shot "seviye-kartlari"; else shot "oyun-$i"; fi
  wait $DRAG_PID
  settle_levelup
done
diag 8

note "5) GERI TUSU: oyunda -> duraklat, tekrar -> devam"
settle_levelup
key KEYCODE_BACK; sleep 2; shot "geri-1-duraklat"
echo "durum: $(cur_state)  (beklenen pause)"
key KEYCODE_BACK; sleep 2; shot "geri-2-devam"
echo "durum: $(cur_state)  (beklenen play)"

note "6) ANA EKRANA CIKIS (oyun kendiliginden durmali, ses susmali) ve DONUS"
key KEYCODE_HOME; sleep 4
echo "uygulama arka planda calisiyor mu: $(alive && echo EVET || echo HAYIR)"
diag 3
adb shell am start -n $ACT > /dev/null; sleep 4; shot "ana-ekran-donus"
diag 3

note "7) MENUYE DON, ARKADASINA GONDER (yerel paylasim penceresi)"
tap_t "menuye don" && sleep 3 && shot "menuye-donus"
tap_t "arkadasina gonder" && sleep 3 && shot "paylas-penceresi"
key KEYCODE_BACK; sleep 2; shot "paylas-sonrasi"

note "8) ANA MENUDE GERI: tek basis = ipucu (uygulama acik kalir), 2 hizli basis = cikis"
focus(){ adb shell dumpsys window | grep -E "mCurrentFocus" | head -1 | sed -E 's/^ *//' | cut -c1-170; }
echo "baslangic odagi: $(focus)"
key KEYCODE_BACK; sleep 1; shot "menude-geri-1-ipucu"
echo "1 basis sonrasi odak: $(focus)  (beklenen: $PKG hala odakta)"
sleep 3   # ipucu suresi dolsun
key KEYCODE_BACK; sleep 0.4; key KEYCODE_BACK; sleep 4
echo "2 hizli basis sonrasi odak: $(focus)  (beklenen: $PKG DISINDA, ornegin baslatici)"
shot "cikis-sonrasi"
if focus | grep -q "$PKG"; then echo "!! CIKIS CALISMADI"; FAIL=$((FAIL+1)); else echo "CIKIS TAMAM"; fi

note "9) EK DOKUNUSLAR (istege bagli)"
if [ -n "$TAPS" ]; then
  adb shell am start -n $ACT >/dev/null; sleep 8
  IFS=';' read -ra T <<< "$TAPS"
  for t in "${T[@]}"; do
    [ -z "$t" ] && continue
    if [[ "$t" == s:* ]]; then
      IFS=',' read -r x1 y1 x2 y2 ms <<< "${t#s:}"; hold_drag $x1 $y1 $x2 $y2 $ms; sleep 3; shot "ek-surukle"; wait $DRAG_PID
    else
      x=${t%,*}; y=${t#*,}; adb shell input tap "$x" "$y"; sleep 4; shot "ek-dokunus"
    fi
  done
fi

note "SONUC"
adb logcat -d > shots/logcat.txt
adb logcat -d | grep "NA_DIAG" | sed 's/^.*NA_DIAG/NA_DIAG/' > shots/na_diag.txt
echo "--- tum NA_DIAG satirlari ---"; cut -c1-260 shots/na_diag.txt
echo "--- cokme / hata satirlari ---"
grep -E "FATAL EXCEPTION|AndroidRuntime: |Process $PKG.*died|ANR in $PKG" shots/logcat.txt | head -20
echo "--- titresim ile ilgili ---"
grep -iE "vibrat" shots/logcat.txt | head -5
echo "bulunamayan dokunma sayisi (FAIL): $FAIL"
exit 0
