function today
    if test -n "$argv"
        if test $argv -lt 0
            if test (uname) = Darwin
                date -v"$argv"d "+%Y%m%d"
            else
                date --date "$argv day" "+%Y%m%d"
            end
        end
    else
        date "+%Y%m%d"
    end
end
