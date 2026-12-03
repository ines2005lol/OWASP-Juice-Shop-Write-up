@echo off
REM Launches a dedicated Chrome that routes ALL traffic (including localhost)
REM through Burp's proxy on 127.0.0.1:8080, using a separate profile so your
REM main Chrome is untouched. The "<-loopback>" bypass is what forces
REM localhost/127.0.0.1 through Burp (browsers skip the proxy for loopback by default).
REM First run only: click "Rester deconnecte" / "Stay signed out" on the Chrome welcome.

start "" "C:\Program Files\Google\Chrome\Application\chrome.exe" ^
  --proxy-server=127.0.0.1:8080 ^
  --proxy-bypass-list="<-loopback>" ^
  --user-data-dir="%TEMP%\chrome-burp" ^
  --no-first-run ^
  --no-default-browser-check ^
  http://localhost:3001/#/
