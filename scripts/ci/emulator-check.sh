#!/usr/bin/env bash
# Runs inside the emulator job. Installs the APK, gives the app a profile (so it skips onboarding), starts it, and checks that it handed the home screen widget its data
# without an error. Then it checks the prayer reminders: the app must have planned them, and when the emulator's clock is moved to the
# next one, the "Did you pray?" notification must appear with the app in the background. Everything it saw goes to ./report, and the
# job fails if either check fails.
set -u
APK="$1"
PKG=app.salah.prayertracker
mkdir -p report

adb install -r "$APK" > report/install.txt 2>&1 || { cat report/install.txt; exit 1; }
adb root > /dev/null; sleep 3
adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1

start() { adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1; }

# First start creates the storage file. Then the profile is written into it.
adb logcat -c
start; sleep 20
adb shell am force-stop "$PKG"; sleep 2
DB=/data/data/$PKG/databases/RKStorage
adb pull "$DB" report/RKStorage > /dev/null 2>&1
PROFILE='{"name":"CI","latitude":23.8103,"longitude":90.4125,"city":"Dhaka","country":"Bangladesh","calculationMethod":"Karachi","asrMethod":"hanafi"}'
sqlite3 report/RKStorage "INSERT OR REPLACE INTO catalystLocalStorage (key, value) VALUES ('salah.profile', '$PROFILE');"
adb push report/RKStorage "$DB" > /dev/null
OWNER=$(adb shell stat -c %u:%g "/data/data/$PKG")
adb shell chown "$OWNER" "$DB"; adb shell restorecon "$DB" > /dev/null 2>&1

# Second start has a profile, so the app reaches the screens that keep the widget up to date.
adb logcat -c
start; sleep 45
adb exec-out screencap -p > report/screen.png
adb logcat -d > report/logcat.txt
PREFS=/data/data/$PKG/shared_prefs/expo.modules.widgets.xml
adb shell cat "$PREFS" > report/widget-prefs.xml 2>&1
adb shell ls -la "/data/data/$PKG/files/ExpoWidgets" > report/widget-files.txt 2>&1

python3 - <<'PY' > report/widget-props.txt
import re
s = open('report/widget-prefs.xml').read()
m = re.search(r'name="__expo_widgets_SalahWidget_props">(.*?)</string>', s, re.S)
print(m.group(1) if m else 'NO PROPS')
PY
echo "=== widget props (first 1200 chars) ==="; head -c 1200 report/widget-props.txt; echo
echo "=== app errors in the log ==="
grep -E "AndroidRuntime|FATAL|ReactNativeJS.*(Error|error)|ExpoWidgets|SalahPrayerLog" report/logcat.txt | tail -40

STATUS=0
# Every picture the widget is given must be a drawable in the APK (a release build gives names, not files).
AAPT2=$(ls "$ANDROID_HOME"/build-tools/*/aapt2 2>/dev/null | tail -1)
if [ -n "$AAPT2" ]; then
  "$AAPT2" dump resources "$APK" > report/resources.txt 2>&1
  python3 - <<'PY' > report/pictures.txt
import re
props = open('report/widget-props.txt').read()
names = sorted(set(re.findall(r'(?:left|mid|right|center|tick|cross|fajr|dhuhr|asr|maghrib|isha)&quot;:&quot;([^&]+?)&quot;', props)))
resources = open('report/resources.txt').read()
for n in names:
    print(('ok      ' if re.search(r'drawable/' + re.escape(n) + r'\b', resources) else 'MISSING ') + n)
PY
  cat report/pictures.txt
  grep -q "^MISSING" report/pictures.txt && { echo "FAIL: the widget names a picture that is not in the APK"; STATUS=1; }
  [ -s report/pictures.txt ] || { echo "FAIL: no pictures found in the widget data"; STATUS=1; }
fi
if ! grep -q "__expo_widgets_SalahWidget_props" report/widget-prefs.xml; then echo "FAIL: the app never gave the widget any data"; STATUS=1
elif grep -q "&quot;error&quot;" report/widget-prefs.xml; then echo "FAIL: the widget was given an error instead of data"; STATUS=1
elif ! grep -q "queue" report/widget-prefs.xml; then echo "FAIL: the widget data has no queue"; STATUS=1
else echo "OK: the widget has its data"; fi

echo "=== reminders ==="
adb shell cat "/data/data/$PKG/shared_prefs/expo.modules.notifications.SharedPreferencesNotificationsStore.xml" > report/notification-store.xml 2>&1
adb shell dumpsys alarm > report/alarms.txt 2>&1
python3 - <<'PY2' > report/asks.txt
import re
ids = re.findall(r'name="notification_request-(ask-[^"]+)"', open('report/notification-store.xml').read())
times = sorted(int(i.rsplit('-', 1)[1]) for i in ids)
print(len(ids))
print(times[0] if times else 0)
print(sorted(set(i[4:14] for i in ids))[-1] if ids else 'none')
PY2
ASKS=$(sed -n 1p report/asks.txt); NEXT_MS=$(sed -n 2p report/asks.txt); LAST_DAY=$(sed -n 3p report/asks.txt)
echo "planned asks: $ASKS, last day: $LAST_DAY"
echo "app alarms registered with the system: $(grep -c "$PKG" report/alarms.txt)"
grep -A3 -i "next alarm clock" report/alarms.txt | head -8
if [ "$ASKS" -eq 0 ]; then echo "FAIL: the app planned no reminders"; STATUS=1
else
  # Leave the app in the background, then move the clock just past the next ask.
  adb shell input keyevent KEYCODE_HOME; sleep 3
  adb shell settings put global auto_time 0
  AT=$(( NEXT_MS / 1000 + 20 ))
  adb shell date -u "$(date -u -d "@$AT" +%m%d%H%M%Y.%S)" > /dev/null
  sleep 25
  adb shell dumpsys notification --noredact > report/notifications.txt 2>&1
  adb exec-out screencap -p > report/after-reminder.png
  if grep -A40 "pkg=$PKG" report/notifications.txt | grep -q "Time for"; then echo "OK: the reminder appeared at its time"
  else echo "FAIL: no reminder appeared when the clock reached the next ask"; STATUS=1; fi
fi
exit $STATUS
