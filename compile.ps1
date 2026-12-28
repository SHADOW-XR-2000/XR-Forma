cmd /c '"D:\DISK\progs\VS2022\VC\Auxiliary\Build\vcvars64.bat" && set' | ForEach-Object { if ($_ -match '^(.*?)=(.*)$') { Set-Item "env:$($matches[1])" $matches[2] } }
where.exe link
cargo run -p max-app --release