function input
    set -l p (git rev-parse --show-toplevel)
    set -l clipboard
    if test (uname) = Darwin
        set clipboard (pbpaste | string trim)
    else
        set clipboard (powershell.exe -command 'Get-Clipboard' | string trim)
    end
    echo $clipboard > $p/input.txt
end
