function fish_greeting
    # niri + Noctalia: colours come from Noctalia (foot theme). Colour slots
    # 16-18 (used by fastfetch's niri.jsonc) are filled from Noctalia's palette:
    # 16 primary, 17 secondary, 18 tertiary.
    set -l scheme ~/.local/state/desk-widgets/noctalia-scheme.json
    if test -r $scheme
        set -l c (jq -r '.colours | .primary, .secondary, .tertiary' $scheme 2>/dev/null)
        if test (count $c) -eq 3
            printf '\e]4;16;#%s\a\e]4;17;#%s\a\e]4;18;#%s\a' $c
        end
    end
    # Arch logo: the official mark with a palette gradient, shown as a sixel
    # image in foot; remade when the palette or the script changes. The
    # block-text version is the fallback for other terminals.
    set -l png ~/.cache/arch-logo-noctalia.png
    set -l logo ~/.cache/arch-logo-noctalia.txt
    if not test -s $png; or test $scheme -nt $png; or test ~/.local/bin/arch-logo-gradient -nt $png
        ~/.local/bin/arch-logo-gradient 2>/dev/null
    end
    command -v fastfetch &> /dev/null; or return
    if test -s $png; and test "$TERM" = foot
        fastfetch -c ~/.config/fastfetch/niri.jsonc \
            --logo $png --logo-type sixel --logo-width 30 \
            --logo-padding-left 3 --logo-padding-right 4 --logo-padding-top 0
    else
        fastfetch -c ~/.config/fastfetch/niri.jsonc \
            --logo $logo --logo-type file-raw \
            --logo-padding-left 4 --logo-padding-right 5 --logo-padding-top 1
    end
end
