#!/bin/bash
# The word list and the fallback definitions come from Open English WordNet
# (CC-BY 4.0), so every listed word has a definition. Built on first run;
# delete $db to rebuild.

db=~/.local/share/dict/oewn.tsv   # word<TAB>part of speech<TAB>definition
words=~/.local/share/dict/words
url=https://en-word.net/static/english-wordnet-2025.zip

build() (
    tmp=$(mktemp -d) || exit 1
    trap 'rm -rf "$tmp"' EXIT
    set -o pipefail
    mkdir -p "${db%/*}" &&
    curl -sfL -o "$tmp/oewn.zip" "$url" &&
    unzip -qj "$tmp/oewn.zip" -d "$tmp" &&
    cd "$tmp" &&
    awk '
        /^  / { next }   # license header
        { pos = FILENAME; sub(/.*\./, "", pos) }
        FILENAME ~ /^data/ {
            gloss[pos, $1] = substr($0, index($0, " | ") + 3)
            n = strtonum("0x" $4)
            for (i = 0; i < n; i++) {
                w = $(5 + 2 * i)
                sub(/\([a-z]+\)$/, "", w)
                lw = tolower(w)
                if (!(lw in form) || w == lw) form[lw] = w
            }
            next
        }
        {   # index files list the offsets of each word, most common sense first
            w = ($1 in form) ? form[$1] : $1
            gsub(/_/, " ", w)
            for (i = NF - $3 + 1; i <= NF; i++) {
                g = gloss[pos, $i]
                sub(/ +$/, "", g)
                if (g != "") print w "\t" pos "\t" g
            }
        }
    ' data.{noun,verb,adj,adv} index.{noun,verb,adj,adv} > db.tsv &&
    cut -f1 db.tsv | sort -u > words &&
    [ -s words ] &&
    mv words "$words" &&
    mv db.tsv "$db"
)

if [ ! -s "$db" ] || [ ! -s "$words" ]; then
    notify-send "Dictionary" "Building the word list (first run only)"
    if ! build; then
        notify-send "Dictionary" "Could not build the word list"
        exit 1
    fi
fi

online() {
    local encoded
    encoded=$(printf '%s' "$1" | jq -sRr @uri)
    curl -sf --max-time 3 "https://api.dictionaryapi.dev/api/v2/entries/en/$encoded" | jq -r '
        .[0] |
        "Word: \(.word)  \(.phonetic // "")\n" +
        ([.meanings[] |
            "\n▸ \(.partOfSpeech):\n" +
            ([.definitions[:2][] |
                "  - \(.definition)" +
                (if .example then "\n    \"\(.example)\"" else "" end)
            ] | join("\n"))
        ] | join(""))
    ' 2>/dev/null
}

offline() {
    WORD=$1 awk -F'\t' '
        BEGIN {
            want = tolower(ENVIRON["WORD"])
            name["noun"] = "noun"; name["verb"] = "verb"
            name["adj"] = "adjective"; name["adv"] = "adverb"
        }
        tolower($1) != want { next }
        !found++ { print "Word: " $1 }
        ++count[$2] > 2 { next }
        count[$2] == 1 { print "\n▸ " name[$2] ":" }
        {
            def = $3; example = ""
            if (match(def, /; "/)) {
                example = substr(def, RSTART + 2)
                def = substr(def, 1, RSTART - 1)
                if (match(example, /"; "/)) example = substr(example, 1, RSTART)
            }
            print "  - " def
            if (example != "") print "    " example
        }
    ' "$db"
}

word=$(shuf "$words" | rofi -dmenu -p "Dictionary" -i -l 15)
[ -z "$word" ] && exit 0

printf '%s' "$word" | wl-copy

result=$(online "$word")
[ -z "$result" ] && result=$(offline "$word")

if [ -z "$result" ]; then
    notify-send "Dictionary" "No definition found for '$word'"
    exit 1
fi

# Enter opens the definition in less, Escape just closes it
echo "$result" | rofi -dmenu -p "Definition: $word" > /dev/null || exit 0

# Its own class, because hyprland.lua sends class "kitty" to workspace 3
kitty --class dictionary --title "Dictionary: $word" \
    sh -c 'printf "%s\n" "$1" | less --wordwrap' sh "$result"
