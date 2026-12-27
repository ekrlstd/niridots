# "doas nvim FILE" edits with your own nvim config, like "sudoedit" does:
# nvim runs as you on a temporary copy, and only the save uses root.
# Everything else goes straight to the real doas.
function doas --wraps doas --description 'doas, but "doas nvim" uses your own nvim config'
    if test "$argv[1]" != nvim; or test (count $argv) -ne 2; or string match -qr '^[-+]' -- $argv[2]
        command doas $argv
        return
    end

    set -l file (path resolve -- $argv[2])

    # No root needed: folders, files you can edit, new files in your own folders
    if test -d "$file"; or test -w "$file"; or begin
            not test -e "$file"; and test -w (path dirname -- "$file")
        end
        command nvim -- "$file"
        return
    end

    command doas true; or return
    set -l dir (mktemp -d); or return
    set -l tmp $dir/(path basename -- "$file")

    if command doas test -e "$file"
        if not command doas cat -- "$file" >$tmp
            rm -rf -- $dir
            return 1
        end
    else
        touch -- $tmp
    end
    cp -- $tmp $dir/.original

    command nvim -- $tmp

    if cmp -s -- $tmp $dir/.original
        echo "No changes to $file"
    else if command doas tee -- "$file" <$tmp >/dev/null
        echo "Saved $file"
    else
        echo "Could not save $file. Your edit is still in $tmp" >&2
        return 1
    end
    rm -rf -- $dir
end
