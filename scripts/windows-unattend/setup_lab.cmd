@echo off
echo Starting Lab Post-Install Setup > C:\lab_setup.log
powercfg -h off
powercfg /change monitor-timeout-ac 0
powercfg /change standby-timeout-ac 0
netsh advfirewall firewall add rule name="Allow ICMPv4-In" protocol=icmpv4:8,any dir=in action=allow
netsh advfirewall firewall set rule group="remote desktop" new enable=Yes
for %%i in (D E F G) do (
  if exist %%i:\chrome.exe (
    echo Installing Chrome from %%i:\chrome.exe >> C:\lab_setup.log
    start /wait "" %%i:\chrome.exe /silent /install
  )
)
echo Setup Complete >> C:\lab_setup.log
shutdown /s /t 10 /c "Windows 10 Lab Image Ready"
