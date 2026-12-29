#!/bin/sh
# Que faire de la version du commit courant ? Numéro AAAA.M.N (règle de nemeton).
# À lancer à la racine du dépôt. Sortie : « publier: vX », « release-seule: vX »
# (tag posé sur ce commit mais release manquante), « rien: … » (code 0),
# ou « erreur: … » (code 1). RELEASE_EXISTE=oui|non (défaut oui) dit si la
# release GitHub de vX existe.
VER=$(sed -n 's/^Version:[[:space:]]*//p' DESCRIPTION | tr -d '[:space:]')
erreur() { echo "erreur: $*"; exit 1; }

CAL='20[0-9]{2}\.([1-9]|1[0-2])\.[1-9][0-9]*'
# Développement : AAAA.M.N.9000 ; seul ancien numéro admis, 2.6.4.9000 (jusqu'à la première version calendaire).
if printf '%s\n' "$VER" | grep -Eq "^($CAL\.9000|2\.6\.4\.9000)\$"; then
  echo "rien: version de développement ($VER)"; exit 0
fi
printf '%s\n' "$VER" | grep -Eq "^$CAL\$" ||
  erreur "version « $VER » : attendu AAAA.M.N (mois sans zéro) ou AAAA.M.N.9000"

NEWS=$(sed -n 's/^# foretaccess \([0-9][0-9.]*\).*/\1/p' NEWS.md | head -n 1)
[ "$NEWS" = "$VER" ] || erreur "NEWS.md en tête « $NEWS », DESCRIPTION « $VER »"
CIT=$(sed -n 's/^version:[[:space:]]*//p' CITATION.cff | head -n 1 | tr -d "\"' \r")
[ "$CIT" = "$VER" ] || erreur "CITATION.cff « $CIT », DESCRIPTION « $VER »"

TAG="v$VER"
if ! COMMIT_TAG=$(git rev-parse -q --verify "refs/tags/$TAG^{commit}"); then
  echo "publier: $TAG"
elif [ "${RELEASE_EXISTE:-oui}" = non ] && [ "$COMMIT_TAG" = "$(git rev-parse HEAD)" ]; then
  echo "release-seule: $TAG"
else
  if [ "${RELEASE_EXISTE:-oui}" = non ]; then
    echo "::warning::$TAG est posé sur un autre commit et n'a pas de release : à vérifier à la main."
  fi
  echo "rien: $TAG déjà posé"
fi
