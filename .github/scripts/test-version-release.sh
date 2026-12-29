#!/bin/sh
# Tests de version-release.sh, chacun dans un dépôt git jetable.
SCRIPT="$(cd "$(dirname "$0")" && pwd)/version-release.sh"
TMP=$(mktemp -d) || exit 1
trap 'rm -rf "$TMP"' EXIT
echecs=0
g() { git -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c tag.gpgsign=false "$@"; }
depot() { # VERSION [NEWS] [CITATION]
  rm -rf "$TMP/d"; mkdir "$TMP/d"; cd "$TMP/d" || exit 1
  git init -q
  printf 'Version: %s\n' "$1" > DESCRIPTION
  printf '# foretaccess %s (2027-01-01)\n\n# foretaccess 2.6.4\n' "${2:-$1}" > NEWS.md
  printf 'version: %s\n' "${3:-$1}" > CITATION.cff
  g add . && g commit -qm a
}
attendu() { # NOM CODE MOTIF [RELEASE_EXISTE]
  sortie=$(RELEASE_EXISTE="${4:-oui}" sh "$SCRIPT" 2>&1); code=$?
  case "$sortie" in $3) ok=1 ;; *) ok=0 ;; esac
  if [ "$code" = "$2" ] && [ "$ok" = 1 ]; then echo "ok    $1"
  else echo "ECHEC $1 : code $code, « $sortie »"; echecs=$((echecs+1)); fi
}
depot 2027.1.1;               attendu "stable"                    0 "publier: v2027.1.1"
depot 2027.12.10;             attendu "mois à deux chiffres"      0 "publier: v2027.12.10"
depot 2027.1.1.9000 2027.1.1; attendu "9000"                      0 "rien:*"
depot 2.6.4.9000 2.6.4;       attendu "9000 classique (transition)" 0 "rien:*"
depot 2.6.5.9000 2.6.4;       attendu "autre 9000 classique"      1 "erreur:*"
depot 2027.01.1.9000 2027.1.1; attendu "9000, mois avec zéro"     1 "erreur:*"
depot 2027.1.0.9000 2027.1.1; attendu "9000, N nul"               1 "erreur:*"
depot 2027.1.1.9001 2027.1.1; attendu "9001"                      1 "erreur:*"
depot 2027.01.1;              attendu "mois avec zéro"            1 "erreur:*"
depot 2.6.5;                  attendu "stable non calendaire"     1 "erreur:*"
depot 2027.1.2 2027.1.1;      attendu "journal en retard"         1 "erreur:*NEWS*"
depot 2027.1.1 2027.1.1 2.6.4; attendu "CITATION en retard"       1 "erreur:*CITATION*"
depot 2027.1.1; g tag -a v2027.1.1 -m t
attendu "tag et release existants" 0 "rien:*" oui
attendu "tag sans release, même commit" 0 "release-seule: v2027.1.1" non
g commit -qm b --allow-empty
attendu "tag sur un autre commit, release présente" 0 "rien:*" oui
attendu "tag sur un autre commit, sans release" 0 "::warning::*rien:*" non
[ "$echecs" = 0 ] || { echo "$echecs échec(s)"; exit 1; }
