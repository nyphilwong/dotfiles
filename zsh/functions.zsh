# ~/.config/zsh/functions.zsh
#
# Shell functions. Sourced by init.zsh alongside aliases.zsh and paths.zsh, so
# anything here is defined in every interactive shell.

# App Store lookup by bundle id.
#
#   iapp com.example.app                  # US storefront (default)
#   iapp com.example.app -country JP      # also -c JP / --country JP / --country=JP
#   iapp a.b.c d.e.f -c GB                # flag may appear anywhere, before or after ids
#
# Failed ids are reported on stderr without aborting the remaining args; the
# return status is 1 if any lookup failed and 2 on a usage error. ITUNES_CC
# still seeds the default storefront, so the flag is only needed for one-offs.
iapp() {
  local cc="${ITUNES_CC:-us}" b json rc=0
  local -a ids
  while (( $# )); do
    case $1 in
      -c|-country|--country)
        if (( $# < 2 )); then
          print -u2 "iapp: $1 needs a value"
          return 2
        fi
        cc=$2; shift 2 ;;
      --country=*|-country=*)
        cc=${1#*=}; shift ;;
      -h|--help)
        print -u2 "usage: iapp [-c|--country CC] <bundle-id> [bundle-id...]"
        return 0 ;;
      --) shift; ids+=("$@"); break ;;
      -*) print -u2 "iapp: unknown option: $1"; return 2 ;;
      *) ids+=("$1"); shift ;;
    esac
  done
  cc="${(L)cc}"
  if (( ${#ids} == 0 )); then
    print -u2 "usage: iapp [-c|--country CC] <bundle-id> [bundle-id...]"
    return 2
  fi
  for b in "${ids[@]}"; do
    if ! json=$(curl -sfG "https://itunes.apple.com/lookup" \
        --data-urlencode "bundleId=$b" \
        --data-urlencode "country=$cc"); then
      print -u2 "iapp: $b: request failed (http error or no network)"
      rc=1
      continue
    fi
    print -r -- "$json" | jq -er --arg b "$b" --arg cc "${(U)cc}" '
      if (.resultCount // 0) == 0 then
        error("\($b): NOT FOUND on \($cc)")
      else
        .results[0]
        | "App Name: \(.trackName)\nApp ID: \(.trackId)\nBundle ID: \(.bundleId)\nVersion: \(.version)\nURL: \(.trackViewUrl)"
      end' || rc=1
    print
  done
  return $rc
}
