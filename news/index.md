# Changelog

## foretaccess 2.6.4 (2026-12-29)

> **Numérotation.** Après la 2.6.4, les versions sont calendaires
> (`AAAA.M.N`, comme `nemeton`) ; `DESCRIPTION` reste `2.6.4.9000`
> jusqu’à la première. `2026.x` est supérieur à `2.6.4` : les exigences
> `foretaccess (>= 2.6.4)` restent satisfaites. Les anciens tags sont
> conservés ; chacun porte le numéro de son `DESCRIPTION`, sauf
> `v0.0.1`, antérieur au paquet (pas de `DESCRIPTION`).

Version **corrective** : un tronçon sans volume connu est annoncé au
lieu de disparaître du typage, et le relief le plus clair du CVAT n’est
plus un trou.

### typer_desserte() : un flux NA n’est plus classe en silence

Verifie :
[`calculer_flux()`](https://pobsteta.github.io/foretaccess/reference/calculer_flux.md)
ne produit jamais de `NA` par defaut de calcul (troncon non relie ou
composante isolee = flux 0). Un `NA` n’y entre que par un **volume de
parcelle manquant**, qui se propage a tout l’aval.
[`typer_desserte()`](https://pobsteta.github.io/foretaccess/reference/typer_desserte.md)
laissait alors un type `NA` que le recapitulatif ecartait sans rien
dire. Desormais le troncon reste **non type** (`type = NA`, jamais range
en tertiaire), un avertissement `cli` donne leur nombre, et `recap`
ajoute en dernier une ligne `type = "indetermine"` (meme libelle que
[`recapituler()`](https://pobsteta.github.io/foretaccess/reference/recapituler.md))
avec leur longueur ; dans `troncons$type` ils restent `NA`. Sans `NA`,
la sortie est inchangee. Un graphe a 0 troncon rend desormais un `recap`
vide au lieu d’une erreur.

### CVAT precalcule : le relief maximal n’est plus un trou

[`build_cvat_precomputed()`](https://pobsteta.github.io/foretaccess/reference/build_cvat_precomputed.md)
code desormais le relief valide de **0 a 254** et reserve **255 au
nodata**, declare explicitement dans le GeoTIFF (`NAflag = 255`). Avant,
le relief le plus clair (v \>= 0,996) valait 255, comme le nodata : il
devenait un trou dans le `cvat.tif` des projets QField. Prix : un pixel
de relief maximal perd un niveau de gris sur 255 (254 au lieu de 255),
invisible a l’ecran.

`vat_combined(as_byte = TRUE)` est **inchange** : il reste fidele au
`byte_scale` du plugin QGIS RVT (`0..255`, `NA` -\> 255). Un fichier
deja en cache n’est pas reecrit ; il le sera au prochain
`overwrite = TRUE` ou pour un nouveau projet.

## foretaccess 2.6.3 (2026-11-21)

Version **corrective** : une couche amputée d’une tuile WFS n’est plus
mise en cache, donc plus resservie en silence.

### Une couche incomplète n’entre pas dans le cache

Depuis la `2.6.2`, une tuile n’est perdue qu’après trois tentatives, et
on l’annonce. Mais
[`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md)
écrivait quand même la couche amputée dans son cache. Au run suivant,
sur la même emprise, le cache était servi : la couche restait
incomplète, et l’avertissement ne se déclenchait plus. L’app ne pouvait
signaler la perte qu’au premier run.

Désormais,
[`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md),
[`acquire_foret()`](https://pobsteta.github.io/foretaccess/reference/acquire_foret.md),
[`acquire_cadastre()`](https://pobsteta.github.io/foretaccess/reference/acquire_cadastre.md)
et
[`acquire_obstacles_bdtopo()`](https://pobsteta.github.io/foretaccess/reference/acquire_obstacles_bdtopo.md)
**n’écrivent pas leur cache** quand une tuile a été perdue, et retirent
tout cache antérieur au même chemin. Le prochain appel retente donc
l’IGN, y compris sous `politique_cache = "ignorer"`. Une couche complète
est mise en cache comme avant. Pour la desserte, une perte sur la couche
liée des routes nommées compte aussi : elle fausse la classe.

### Plus de fausse alarme quand toutes les tuiles échouent

Quand **toutes** les tuiles échouaient, `.fetch_wfs()` émettait
l’alerte, puis retentait l’emprise entière. Si cette dernière tentative
passait, la couche était complète mais l’alerte était déjà partie. Elle
n’est désormais émise que si la couche rendue est réellement amputée ;
si l’emprise entière échoue aussi, l’erreur remonte, comme avant.

### Une classe de condition pour l’alerte

L’avertissement « N tuiles WFS en échec » porte la classe
**`foretaccess_tuiles_perdues`**. Un appelant peut l’intercepter par sa
classe (`withCallingHandlers(foretaccess_tuiles_perdues = …)`) au lieu
de lire son texte, qui reste inchangé.

## foretaccess 2.6.2 (2026-11-21)

Version **corrective** : une erreur **passagère** de la Géoplateforme
IGN ne coûte plus une tuile entière du réseau.

### Les requêtes IGN sont retentées

Sur « Parc de la colombière », l’alerte « 1 tuile WFS sur 4 en échec »
de la `2.6.1` se déclenchait dès la première vérification. L’IGN
répondait en `text/plain` au lieu de XML, et la même requête passait
juste après. Chaque tuile n’étant demandée qu’une fois, le réseau rendu
perdait une tuile entière, avec ce que cela fabrique de composantes
orphelines et de surfaces inaccessibles à tort. Sur une emprise d’une
seule tuile, c’était pire : l’acquisition échouait.

Toute requête IGN (`get_wfs()` pour les couches vectorielles,
`get_wms_raster()` pour le MNT et le LiDAR) est désormais tentée **3
fois**, avec une pause de 1 s puis 3 s. Toute erreur est retentée, sans
chercher à reconnaître le message ; une erreur durable ne coûte que
quelques secondes de plus. Les pauses se règlent par l’option
`foretaccess.wfs_pause`.

### L’alerte de tuile perdue porte l’erreur

L’avertissement « N tuiles WFS en échec » n’est émis **qu’après** les
nouvelles tentatives, et il joint désormais le dernier message d’erreur,
pour que l’aval puisse le relayer.

## foretaccess 2.6.1 (2026-11-21)

Version **corrective** :
[`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md)
échouait sur **toute** emprise de plus d’une tuile WFS (2 km), avec un
message
(`charToDate(x) : character string is not in a standard unambiguous format`)
qui orientait l’app vers une panne réseau.

### Les tuiles WFS ne rendent pas les mêmes types

[`happign::get_wfs()`](https://paul-carteron.github.io/happign/reference/get_wfs.html)
type une colonne d’après les valeurs qu’il rencontre. Sur
`BDTOPO_V3:troncon_de_route` près de Dijon, `date_de_confirmation`
sortait en `Date` sur deux tuiles et en **texte de jours depuis 1970**
(`"14791"`) sur les deux autres ; `restriction_de_poids_total` en
`character` tout NA d’un côté, en `numeric` de l’autre. Le
[`rbind()`](https://rdrr.io/r/base/cbind.html) des tuiles tentait
`as.Date("14791")` et plantait.

Les tuiles sont désormais **alignées colonne par colonne** avant
assemblage : une colonne de même classe partout n’est pas touchée ; un
morceau entièrement NA ne compte pas ; un `Date`/`POSIXct` présent
impose son type (nombres et texte de chiffres lus depuis 1970, texte ISO
parsé) ; nombres seuls → `numeric` ; tout autre mélange → `character`.
Une valeur qui ne se convertit pas fait **replier la colonne entière sur
le texte** — on n’invente pas de NA. Vaut pour toutes les couches
tuilées
([`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md),
[`acquire_foret()`](https://pobsteta.github.io/foretaccess/reference/acquire_foret.md),
obstacles, DFCI…).

### Pente nulle sur un plat, quelle que soit la compilation de terra

Avec terra 1.9-60 compilée sur la CI (Ubuntu), un MNT parfaitement plat
ne rendait plus une pente exactement nulle :
[`calculer_terrain()`](https://pobsteta.github.io/foretaccess/reference/calculer_terrain.md)
laissait alors une exposition sur des cellules plates. Une pente
inférieure à 1e-9 rad (1e-7 %) est désormais ramenée à 0 ; aucune pente
réelle n’est touchée.

### Une tuile perdue n’est plus silencieuse

Une tuile en erreur était retirée sans bruit, alors qu’un réseau amputé
fabrique des composantes orphelines et des surfaces inaccessibles à
tort. `.fetch_wfs()` émet désormais un avertissement qui compte les
tuiles perdues.

## foretaccess 2.6.0 (2026-08-16)

Version **mineure**, additive : les deux couches hors corridor de
[`comparer_desserte_osm()`](https://pobsteta.github.io/foretaccess/reference/comparer_desserte_osm.md)
portent enfin leur **dénominateur**.

### `long_m` sur `$osm_hors_corridor` et `$bdtopo_hors_corridor`

La `2.4.0` livrait les géométries clippées avec `hors_m` seul, `long_m`
étant écartée comme « colonne de travail ». C’était une erreur
d’appréciation : `hors_m` ne se lit pas sans la longueur du tronçon
d’origine. **170 m hors corridor ne dit pas la même chose sur un tronçon
de 200 m que sur un tronçon de 2 km** — dans le premier cas la voie est
massivement absente de la BD TOPO, dans le second c’est une amorce.
C’est cette part que l’aval affiche en infobulle.

`long_m` mesure donc le tronçon **entier, avant clip** ; `hors_m` reste
la part hors corridor, et la géométrie rendue reste celle de `hors_m`.
Les trois tables (`osm`, `bdtopo`, `resume`), `corridor_m`, la classe
`foretaccess_osm_compare` et le coût de calcul sont **inchangés** — un
test de non-régression les fige.

### La réserve suit les géométries

Le `@return` des deux couches redit désormais, mot pour mot, ce que dit
déjà le [`print()`](https://rdrr.io/r/base/print.html) : un linéaire
hors corridor est un **gisement à instruire**, pas une desserte
manquante prouvée. Une carte affirme plus qu’un tableau — un tronçon
dessiné sur un fond satellite se lit comme un constat, là où « 2,4 km
hors corridor » se lit comme un indicateur. Un aval qui cartographie ces
couches doit porter ce texte à l’écran, pas une reformulation.

## foretaccess 2.5.0 (2026-08-15)

Version **mineure** : la règle « aucun tronçon candidat n’entre dans le
réseau existant sans qualification » devient une **erreur** (CA-28.4,
specs 026 et 028).

### Un invariant, plus une consigne

[`reseau_desserte()`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md)
et
[`optimiser_reseau()`](https://pobsteta.github.io/foretaccess/reference/optimiser_reseau.md)
refusent désormais une `desserte_existante` portant `source` `"osm"`
(\[[`acquire_desserte_osm()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_osm.md)\])
ou `"detectee"`
(\[[`detecter_desserte()`](https://pobsteta.github.io/foretaccess/reference/detecter_desserte.md)\])
dont les lignes ne sont pas marquées `qualifiee`. La règle était écrite
dans la doc des deux specs et tenue par la seule discipline de
l’appelant ; rien dans le code ne l’empêchait. Un candidat n’a ni
largeur, ni état, ni portance mesurés : le laisser entrer, c’est ajouter
du réseau fantôme à un modèle qu’on vient de rendre conforme à
ACCESSFOR.

Le contrôle est posé dans `.reseau_preparer()`, le passage commun des
deux fonctions — l’invariant ne se contourne pas en passant par
l’optimisation.

### `qualifier_desserte()` marque aussi en colonne

La marque `qualifiee` était un **attribut de couche**, que `sf` perd au
premier sous-ensemble et à la première fusion. Or le flux réel est une
fusion : on empile le candidat qualifié sur la BD TOPO.
[`qualifier_desserte()`](https://pobsteta.github.io/foretaccess/reference/qualifier_desserte.md)
pose donc désormais `qualifiee` **en colonne** en plus de l’attribut, et
c’est la colonne que le contrôle lit en priorité. L’attribut reste
accepté.

### Ce qui ne change pas

Une desserte BD TOPO pure n’a **pas** de colonne `source` : le contrôle
sort immédiatement, sans effet sur les appels existants — un test le
vérifie explicitement. **Limite assumée** : on vérifie que le tronçon
est *passé par*
[`qualifier_desserte()`](https://pobsteta.github.io/foretaccess/reference/qualifier_desserte.md),
pas que la mesure a abouti (sans LiDAR, NDP 0, cette fonction rend la
couche telle quelle en la marquant qualifiée). La porte fermée ici est
celle du candidat **brut** ; `preprocess(desserte = )` n’est pas gardée.

**Spec 028 : tous les critères d’acceptation sont soldés.**

## foretaccess 2.4.0 (2026-08-14)

Version **mineure**, purement additive :
[`comparer_desserte_osm()`](https://pobsteta.github.io/foretaccess/reference/comparer_desserte_osm.md)
rend enfin la **géométrie** hors corridor, qu’elle calculait déjà et
jetait.

### Deux couches de plus, aucun calcul de plus

La valeur de retour gagne `$osm_hors_corridor` et
`$bdtopo_hors_corridor`, deux `sf`. Les trois tables (`osm`, `bdtopo`,
`resume`), la classe `foretaccess_osm_compare` et le coût de calcul sont
**inchangés** — la différence géométrique servait déjà à mesurer le
linéaire, on n’en jetait que le résultat le plus utile.

- **Géométrie clippée**, pas le tronçon entier : un tronçon à moitié
  dans le corridor n’est rendu que pour sa moitié hors corridor. Sans
  clip, on présenterait comme « absent de la BD TOPO » un linéaire qui y
  figure.
- **Attributs d’origine conservés** (`highway`, `source`, `tracktype`,
  `surface`, `access` côté OSM ; `classe` côté BD TOPO) plus une colonne
  `hors_m`. Les colonnes de travail (`long_m`) restent internes.
- **Type de géométrie homogène** : `st_difference()` rend un
  `LINESTRING` quand rien n’est coupé et un `MULTILINESTRING` quand le
  corridor coupe le tronçon en deux ; sans le cast, la couche partirait
  en GeoPackage avec deux types.
- **CRS conservé** ; couche vide rendue comme `sf` à 0 ligne, jamais
  `NULL`.
- Fonction toujours **purement locale** : aucun accès réseau.

### Pourquoi maintenant

Le juge de paix CA-28.5 de la spec 028 a été tranché le 2026-07-31 par
annotation sur ortho IGN (24 tronçons `track` hors corridor, 13,41 km) :
**92,9 % du linéaire est de la desserte forestière réelle absente de la
BD TOPO**, pour 4,4 % de faux positifs avérés. La réserve du §1.1 — *un
linéaire hors corridor n’est pas une desserte manquante prouvée* — reste
juste sur le principe et le
[`print()`](https://rdrr.io/r/base/print.html) la répète mot pour mot,
mais le taux mesuré la borne à moins d’un vingtième. Faute de géométrie,
l’aval ne pouvait cartographier que la couche OSM **brute**, doublons de
la BD TOPO compris — soit tout autre chose que ce que l’utilisateur
demande.

Aucun argument pour désactiver : le volume est borné par celui des
entrées et le calcul est déjà payé. Si une mesure sur une très grande
AOI montrait un problème de mémoire, l’argument sera ajouté après, en
`TRUE` par défaut.

## foretaccess 2.3.0 (2026-08-14)

Version **mineure** : deux fonctions exportées de plus, aucune rupture.
Le profil en travers d’un tronçon **au clic**, et le classement des
linéaires détectés qui solde une dette de dépendance de l’application.

### `profil_travers()` — la coupe, points compris

Un point, un réseau, un nuage, un MNT : la coupe transversale du tronçon
le plus proche. Ce que le paquet ne savait pas faire, et qu’aucun moteur
ne fournissait : `dessertR::dsr_profils()` échantillonne le **MNT**,
donc une surface interpolée, et `dsr_layers_pc()` ne rend du nuage que
des **rasters**. Rendre les **points** — un par écho, avec classe et
intensité — demandait une extraction. C’est le seul vrai développement
du lot ; le reste est de la géométrie.

**Coût d’un clic** : on lit un rectangle de `epaisseur_m` ×
2·`demi_largeur`, après avoir écarté les dalles par leur en-tête. Mesuré
sur la dalle d’exemple dessertR (200 m × 200 m, 4,5 M points) : **0,42 s
à froid**, 0,08 s en cache, ~550 points par coupe.

**Cinq familles de bords, emboîtées par construction** —
`drivable ⊆ road ⊆ rescue ⊆ right_of_way`, plus les deux accotements.
L’ordre n’est pas espéré : `drivable` est écrêté par `road`, `rescue`
part de `road`, `right_of_way` est une union avec `road`. Sur la dalle
réelle, `road` tombe à **3,58 m** — la valeur exacte de `dsr_measure()`
au même endroit.

**Le point de conception qui a changé après mesure** : l’emprise se lit
sur la bande de **troncs** (0,5–5 m), pas sur le couvert. La définition
intuitive (« plage sans écho à plus de 2 m ») rend une emprise
**strictement égale à la plateforme** sous futaie fermée — les houppiers
se referment au-dessus d’une piste de 3,6 m. Les troncs, eux, s’écartent
: 23 m au même endroit. Un test de non-régression tient cette décision.

Le référentiel vertical est le sol **à l’axe**, jamais le sol sous
chaque point : normaliser point par point aplatirait le bombement, or
c’est lui que la parabole ajuste.

Dégradés — pas de tronçon dans `tolerance_m`, pas de `rlas`, pas de
dalle sous la station, coupe vide — tous rendus par `NULL` franc et un
message qui dit lequel. Aucun graphique : le tracé appartient à
l’appelant.

### `classer_desserte()` — une dette de dépendance soldée

`nemetonshiny` appelait `dessertR::dsr_classer()` **directement**, alors
que `dessertR` n’est déclaré nulle part dans son `DESCRIPTION`, l’appel
étant enveloppé dans un `tryCatch(error = function(e) NULL)` : sur un
poste sans dessertR, le classement des tronçons détectés **disparaissait
sans le dire**.

Le sens des dépendances est : l’app dépend de `foretaccess`, jamais de
son moteur.
[`classer_desserte()`](https://pobsteta.github.io/foretaccess/reference/classer_desserte.md)
enveloppe donc `dsr_classer()`, fait le recast `LINESTRING` une fois
pour toutes, et rend l’indisponibilité **visible** — avertissement,
colonnes présentes à `NA`, attribut `disponible = FALSE`. Un `NA` de
classe signifie *non classé*, jamais *rien trouvé*.

Détails : `specs/030`.

## foretaccess 2.2.0 (2026-08-13)

Version **mineure** : deux fonctions exportées de plus, aucune rupture.
Elle publie un client OpenStreetMap unifié et **le résultat de deux
campagnes d’annotation terrain** — les premières du projet, et elles ont
réfuté trois conclusions successives que la mesure seule avait
produites.

### Un client Overpass qui termine

[`osm_overpass()`](https://pobsteta.github.io/foretaccess/reference/osm_overpass.md)
remplace deux implémentations divergentes (ADR-010), en prenant le bon
de chacune. Auparavant, une instance Overpass bridée faisait boucler
`osmdata` en backoff de 60 s **sans plafond** : 16 reprises mesurées, 16
minutes d’attente pure. Et une instance saturée renvoyait un XML *bien
formé*, HTTP 200, avec un `<remark>` — lu naïvement, cela disait « rien
ici ». C’est l’erreur qui avait masqué l’absence de DFCI pendant une
journée.

**Trois issues, désormais jamais confondues** : données, vide légitime,
refus. Un refus ne devient jamais une couche vide. Et la durée est
**bornée** par `timeout × serveurs × (1 + reprises)`, écrit dans la doc.

Au passage,
[`acquire_obstacles()`](https://pobsteta.github.io/foretaccess/reference/acquire_obstacles.md)
passe de **5 requêtes à 1** et
[`acquire_dfci()`](https://pobsteta.github.io/foretaccess/reference/acquire_dfci.md)
de **3 à 1**, par union de filtres — Overpass plafonne le nombre de
requêtes, pas la surface. `osmdata` sort des `Suggests`, `curl` entre en
`Imports`.

### Détection : un veto annulait tout

Deux campagnes d’annotation sur le terrain (`wsfi`, montagne ; `ltcp`,
plaine) ont établi que le détecteur avait un **rappel de 0 %** — et
pourquoi.

`dsr_detecter()` fusionne ses termes en **moyenne géométrique
pondérée**, donc dominée par le plus petit : un poids n’y dose pas une
contribution, **il arme un veto**. `vesselness` y pesait 1 et entrait
par une rampe démarrant à 0,3, alors que c’est un détecteur de crêtes
creux — 1,62 % des cellules l’atteignent sur `wsfi`, **0,00 %** sur
`ltcp`, où son maximum (0,1729) est sous le seuil. Et il était **compté
deux fois**, la seconde avec une rampe 4 à 250 fois au-dessus de sa
propre borne calibrée.

[`detecter_desserte()`](https://pobsteta.github.io/foretaccess/reference/detecter_desserte.md)
ne le repasse plus en veto quand il est déjà un canal, et expose `poids`
et `seuil_vessel` pour le neutraliser au besoin.

**Résultat, mesuré et validé en leave-one-out sur les deux blocs :
rappel 0 % → 75–78 %.**

### Ce que les campagnes disent aussi, et qui est moins agréable

**La précision plafonne à 23–36 %.** Sur les deux terrains, deux tiers
des détections ne sont pas des dessertes, et **les limites parcellaires
annotées sont détectées à chaque fois** — le mode de faux positif que la
spec 026 annonçait, confirmé sur vérité terrain et total. Une relecture
humaine reste indispensable ; c’est désormais chiffré plutôt que
supposé.

**Les bornes ne se transportent pas.** Calibrées en montagne, elles
saturent en plaine (`svf` 99 %, `openness_pos` 98 %). `specs = "auto"`
n’y est pas une option.

### Divers

- `.dalles_utiles()` : ne lire que les dalles LiDAR qui touchent la
  grille — 25 → 7 sur `ltcp`, et une détection qui passe de « plus de 46
  min sans aboutir » à 846 s ;
- le générateur de campagne est paramétré par bloc, et **détecte qu’une
  stratification par pente n’a aucun sens sur une plaine** (étendue de
  1,9°) ;
- `a_numeriser` est une vraie couche polyligne — sans type explicite,
  QGIS refusait d’y numériser.

## foretaccess 2.1.0 (2026-08-12)

Version **mineure** : trois fonctions exportées de plus, aucune rupture.
Elle publie deux chantiers menés en parallèle — le **coût de
terrassement** (spec 029) et la **desserte détectée / diagnostiquée** —
plus deux défauts silencieux corrigés. Le fil commun est celui-là :
**rendre visible ce qui se taisait**.

### Trois silences rompus

**`pondere_cout = FALSE` jetait la surface de coût sans le dire.** Le
défaut (parité SylvaRoad) n’utilise de `cout` que le masque
`franchissable` : la surface €/m était calculée, payée, et jetée. Un
appelant qui construit une surface de coût ne le fait pourtant pas pour
son masque. Le défaut **ne change pas** — basculer casserait la parité
du Lot 15 — mais il **avertit** désormais, sauf si
`pondere_cout = FALSE` est passé explicitement.

**[`verifier_integrite_desserte()`](https://pobsteta.github.io/foretaccess/reference/verifier_integrite_desserte.md)
rendait un verdict vide qui se lisait comme un bon bulletin de santé.**
Sans `dessertR`/`igraph`, le résumé sortait tout en `NA` — et
`n_infractions = NA` affiché dans une interface se lit « aucune
infraction ». L’objet porte maintenant `disponible` et `raison`,
[`print()`](https://rdrr.io/r/base/print.html) affiche « Diagnostic
**NON EFFECTUÉ** », et un **avertissement** remplace le message
informatif. Un second chemin, plus discret encore (`dessertR` présent
mais `dsr_reseau()` en échec), ne disait rien du tout : il avertit
aussi.

**[`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
gravait une sentinelle sur les cellules de jonction** — corrigé en
2.0.1, confronté ici au cache DABO réel : 0 sentinelle, invariance sur
les cinq couches.

### Coût de terrassement (spec 029) — écrit, testé, **non activé**

[`cout_terrassement()`](https://pobsteta.github.io/foretaccess/reference/cout_terrassement.md)
remplace le barème de pente en escalier par un coût de déblai/remblai au
m³, **continu** et sensible à la largeur de plateforme (le volume croît
comme son carré). Accessible via
`surface_cout_construction(methode_pente = "terrassement", largeur_m = )`.

**Le défaut reste `"bareme"`**, et le banc sur massif réel dit pourquoi
(§7 de la spec) : le terrassement rend franchissables **32 865 cellules
que le barème interdit** (4,45 % de DABO, entre 60 % et 100 % de pente),
et **déplace la moitié du tracé** pour des agrégats qui se ressemblent.
Basculer ne re-tarife pas un ensemble de tracés : **il l’agrandit**.

D’où le troisième argument, `pente_max_pct` : le **plafond de
constructibilité** est désormais séparé de la **méthode de
tarification**. Par défaut il reprend le plafond implicite du barème, de
sorte que changer de méthode ne change *que* la tarification.

### Détection : la calibration locale peut enfin atteindre la détection

`dessertR` conseille de recalibrer quand ses bornes saturent — et la
voie était fermée à qui arrive par `foretaccess`, les deux paquets
appelant « specs » deux choses de forme différente.
`detecter_desserte(specs =)` accepte maintenant **quatre formes** : les
bornes figées, `"auto"` (calibre sur place, exige `reference`), la
sortie plate de `dsr_calibrer_specs()` reconnue à sa forme, et `NULL`.
[`specs_depuis_calibration()`](https://pobsteta.github.io/foretaccess/reference/specs_depuis_calibration.md)
expose la conversion et documente ce qui ne s’y transporte pas.

### Enveloppes de coût

Cinq fonctions sans indication de coût en ont une :
[`acquire_desserte_osm()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_osm.md)
(5,9 s à froid, **mais \> 10 min sous bride Overpass**),
[`comparer_desserte_osm()`](https://pobsteta.github.io/foretaccess/reference/comparer_desserte_osm.md)
(104 s),
[`detecter_desserte()`](https://pobsteta.github.io/foretaccess/reference/detecter_desserte.md)
(**729 s et \> 8 Go sur 1 855 ha**),
[`detecter_desserte_balayage()`](https://pobsteta.github.io/foretaccess/reference/detecter_desserte_balayage.md),
[`tracer_desserte()`](https://pobsteta.github.io/foretaccess/reference/tracer_desserte.md).
Avec un point que la mesure établit et qui n’était écrit nulle part :
**dégrader la résolution ne fait pas gagner du temps, cela fait perdre
le signal** — la seule variable d’ajustement est l’emprise.

### Ce qui n’est pas fait, et pourquoi

- **`dessertR` n’est toujours pas déclaré en `Suggests`.** Il en dépend
  `rlas`, **archivé sur le CRAN** : la déclaration a fait échouer les
  quatre jobs de CI en 90 secondes. Un `Remotes` vers un paquet dont une
  dépendance dure est introuvable casse l’installation pour *tous*, y
  compris ceux qui n’utilisent jamais `dessertR`. À redéclarer le jour
  où `rlas` revient.
- **Les prix au m³ du terrassement ne sont pas un relevé de devis** :
  ils sont calés par inversion d’un plafond de subvention. Le modèle est
  mieux formé, pas mieux calé.
- **Personne n’a jugé lequel des deux jeux de tracés est le plus
  plausible** sur le terrain. C’est un avis de gestionnaire, pas une
  propriété du modèle.

## foretaccess 2.0.2 (2026-08-11)

Version de **documentation** : aucun changement de code fonctionnel
depuis la `2.0.1`. Elle fige deux traces qui méritaient d’être citables
à une version.

### Le correctif `hors_desserte` confronté aux données réelles

La `2.0.1` était validée sur le jeu jouet. Elle l’est désormais sur le
cache **DABO** (MNT 5 m, emprise de 741 312 cellules), sur les **trois**
couches de desserte — brute (1032 tronçons, 320 `hors_desserte`),
corrigée LiDAR NDP 1 (710) et origine (1032) :

|  | correctif naïf | correctif livré |
|----|---:|---:|
| cellules à la sentinelle `-2147483648` | 10 812 | **0** |
| cellules valides écrasées | **450** / 24 228 (1,86 %) | **0** |
| [`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md) de bout en bout | — | **OK**, invariance sur les 5 couches |

Les chiffres du hand-off d’origine (440 / 24 259) sont reproduits à ~2 %
près — un écart de grille, pas de nature. La répartition des classes est
identique.

### Où passent les minutes de `reseau_desserte()`

`docs/brief-nemetonshiny-skidding-desserte.md` documente une mesure qui
vaut au-delà de son destinataire : le moteur glouton reçoit **toutes les
cellules de parcelle** comme sources (309 726 sur DABO, pour 4
parcelles), et à `skidding_m = 0` — le **défaut** — chacune hors route
déclenche son propre tracé A\*. Le `@section Performance` de
[`reseau_desserte()`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md)
le disait déjà ; la mesure le chiffre :

| `skidding_m` |                  durée | routes tracées |
|-------------:|-----------------------:|---------------:|
|   0 (défaut) | \> 22 min, jamais fini |              — |
|        100 m |                  174 s |             39 |
|        300 m |                   70 s |              0 |
|        500 m |                  115 s |              0 |

Pour référence, la table de voisinage seule coûte **38,4 s** sur cette
emprise. **Renseigner `skidding_m` n’est pas un réglage de performance**
: c’est un paramètre métier qui change le résultat, pas seulement la
durée.

## foretaccess 2.0.1 (2026-08-10)

Correctif :
[`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md)
**rejetait** les tronçons `hors_desserte` que
[`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md)
produit désormais par défaut. Les deux moitiés de la v2.0.0 étaient
incompatibles — **aucun appelant ne pouvait consommer le nouveau
défaut**, et tout onglet ou script enchaînant
[`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md)
→
[`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md)
échouait immédiatement.

### Le piège du correctif évident

Relâcher le validateur ne suffisait **pas**, et l’échec aurait été
silencieux. `terra::rasterize(field = ...)` grave la sentinelle entière
`-2147483648` dans les cellules atteintes par une géométrie dont le
champ vaut `NA`, au lieu de les laisser vides — et cette sentinelle
**écrase la classe valide** d’une cellule partagée, **malgré
`fun = "max"`**. Se reposer sur le `NA` de
[`match()`](https://rdrr.io/r/base/match.html) aurait donc amputé le
réseau **à ses jonctions**, précisément là où un sentier rejoint une
route : mesuré sur DABO à 5 m, 440 cellules sur 24 259 (1,8 %), et 95
cellules à la sentinelle sur le seul jeu jouet. Une erreur bruyante
serait devenue une amputation silencieuse, dans le sens inverse de
l’intention.

Le correctif **filtre en amont**, il ne se contente pas de tolérer.

### Changements

- `.valider_desserte()` accepte `hors_desserte` comme valeur **connue**
  (`.classes_desserte_connues()`, distincte du vocabulaire de
  **débardage** `.classes_desserte()`), et continue de rejeter tout le
  reste.
- `.rasteriser_desserte()` retire les tronçons hors débardage **avant**
  [`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
  (`.sans_hors_desserte()`). Une desserte entièrement `hors_desserte`
  donne un raster vide typé, plus une erreur.
- `.rasteriser_dfci_source()` applique la même règle : sans quoi un
  `CL_SVAC = 0` apparié à une piste DFCI par
  [`flag_dfci()`](https://pobsteta.github.io/foretaccess/reference/flag_dfci.md)
  (voie OSM) aurait ouvert une cellule-source du camion sur une
  non-desserte.
- [`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)
  n’échantillonne plus de candidate sur un `hors_desserte` — un sentier
  n’est pas une place de dépôt. Sans rapport avec le critère d’accès
  écarté sur ColduPre, qui portait sur `classe == "piste"` /
  `dfci == 0`.

**Invariant garanti et testé** : les sorties de
[`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md)
sont désormais **identiques** avec et sans `garder_hors_desserte`. Ce
paramètre ne change plus que ce que voit le diagnostic d’intégrité.

### Où les `hors_desserte` servent réellement

La doc de la v2.0.0 affirmait qu’ils étaient conservés « pour la
topologie » sans nommer le consommateur. C’est
[`verifier_integrite_desserte()`](https://pobsteta.github.io/foretaccess/reference/verifier_integrite_desserte.md)
(spec 025), qui construit son graphe sur la couche `sf` **sans filtrer
`classe`** : ces tronçons y soudent les composantes, en amont de toute
rasterisation. La doc
d’[`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md)
le dit maintenant explicitement.

## foretaccess 2.0.0 (2026-07-31)

Deuxième version **majeure**. Le sens du bump n’est pas « périmètre
atteint » mais **« les résultats antérieurs ne sont plus reproductibles
»** — dans la tradition de `v1.0.0`, qui signifiait « validée contre le
vrai moteur ». Deux défauts d’acquisition, chacun capable de fausser un
banc entier sans rien signaler, sont corrigés. **Tout cache antérieur
est invalide, et tout chiffre publié avec est suspect.**

### Les deux ruptures

**Le WFS perdait des tronçons sur les grandes emprises.** Mesure sur
l’AOI oracle : une requête unique sur un buffer de 1 600 m rendait 1 380
features dont **86 seulement** touchaient l’AOI stricte — contre **245**
en découpant la même emprise en quadrants. Autrement dit, **élargir
l’emprise faisait disparaître 110 tronçons intérieurs**. La perte n’est
pas aléatoire : le WFS rend les features dans son ordre interne, pas
spatial, et rien ne le signale. Un réseau amputé produit des composantes
orphelines fictives et des surfaces déclarées inaccessibles à tort.
Corrigé par pavage + déduplication. Portée : desserte, obstacles, forêt,
cadastre — toute acquisition WFS sur une AOI de plus de ~2 km.

**Le RGE ALTI par WMS est banni.** Il rendait un MNT *blocky* dont la
médiane de pente tombait à 18,89 % (maximum 382 %) contre 40,99 % pour
le LiDAR HD sur la même AOI. Il a fait tourner le banc oracle **deux
semaines sur un terrain fictif**. Remplacé par les dalles
départementales
([`acquire_mnt_rgealti()`](https://pobsteta.github.io/foretaccess/reference/acquire_mnt_rgealti.md)),
dont la distribution de pente est quasi identique au LiDAR HD (39,96 %
contre 40,99 %).

### Provenance des caches (spec 027)

**La spec 027 existe à cause des deux ruptures ci-dessus.** Un cache est
nommé d’après ce qu’il *contient*, jamais d’après ce qui l’a *produit* :
toute correction du code est donc annulée en silence pour quiconque
possède déjà un cache. Cinq incidents en deux jours, tous de cette
cause.

Chaque fonction `acquire_*` écrit désormais un **sidecar de provenance**
et contrôle à la relecture ; `politique_cache` décide (`"reacquerir"`
par défaut, `"avertir"`, `"echouer"` pour les bancs, `"ignorer"`). Un
cache **sans** sidecar est traité comme divergent — la migration se fait
d’elle-même, sans rien détruire.

Le CA-27.1 a d’abord été déclaré tenu **à tort** :
[`acquire_mnt_rgealti()`](https://pobsteta.github.io/foretaccess/reference/acquire_mnt_rgealti.md)
et
[`acquire_cadastre()`](https://pobsteta.github.io/foretaccess/reference/acquire_cadastre.md)
servaient leur cache sans aucun contrôle — dont, ironie, celle écrite
*en réponse* à l’incident du MNT. La cause n’était pas l’oubli mais la
forme du test, qui vérifiait **quelques** fonctions ; il les **énumère**
désormais.

### Desserte OSM, gisement validé (spec 028)

[`acquire_desserte_osm()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_osm.md)
complète la BD TOPO par les `track` OSM hors corridor. **CA-28.5
atteint** par annotation sur ortho IGN actuelle **et historique**, 24
tronçons, 13,41 km :

| verdict     |   n |    km | % du linéaire |
|-------------|----:|------:|--------------:|
| `piste`     |  20 | 12,46 |    **92,9 %** |
| `non_piste` |   2 |  0,59 |         4,4 % |
| `doute`     |   2 |  0,36 |         2,7 % |

### Intégrité du réseau (spec 025)

Les deux contraintes d’ACCESSFOR — classe 1 connectée à 2 ou 3, classe 2
connectée à 3 — sont vérifiables, et les infractions **réelles**
écartables sur option (CA-25.6).

### Desserte détectée sur MNT — partielle et assumée (spec 026)

[`detecter_desserte()`](https://pobsteta.github.io/foretaccess/reference/detecter_desserte.md)
est livrée, **l’injection dans
[`reseau_desserte()`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md)
ne l’est pas** : elle attend le CA-26.5, faute de quoi on ajouterait du
réseau fantôme à un modèle qu’on vient de rendre conforme à ACCESSFOR.

**La détection ne dépend plus de l’emprise qu’on lui passe.** Elle
rendait des résultats différents pour le même terrain selon l’étendue
soumise — la même fenêtre de 0,25 km² rendait **116 m** analysée seule
et **0 m** analysée dans 4 km². Le `seuil` n’était pas une quantité
absolue mais un **rang dans l’emprise**. Deux mécanismes indépendants,
aucun suffisant seul : bornes d’appartenance dérivées des quantiles de
la donnée reçue, et `c` de Frangi dérivé du maximum de norme de Hessien
**de l’image**, en amont des bornes donc hors de leur portée. **Corrigé
en amont dans dessertR 1.1.0** à la suite de cet audit ;
[`specs_desserte_calibrees()`](https://pobsteta.github.io/foretaccess/reference/specs_desserte_calibrees.md)
porte une calibration de référence figée.

**Le CA-26.5 n’est pas tranché**, et son protocole a été **réécrit** :
l’ancien balayait `seuil` en tenant l’emprise pour neutre, il mesurait
un artefact. Le nouveau publie six préconditions **avant** ses chiffres
et porte un seuil de recevabilité chiffré avec condition de rejet.
Première mesure conforme sur `wsfi` : **0,078 km/km² contre 0,5 exigé**,
il manque un facteur 6,4.

**Dépendance** : `dessertR >= 1.1.0` pour l’ancrage (`c_vessel`). En
deçà, la détection reste relative à l’emprise et le paquet **avertit**
au lieu de replier en silence.

## foretaccess 1.28.0 (2026-07-29)

### Desserte : la classification suit la règle ACCESSFOR **publiée** (spec 024)

Le rapport final ACCESSFOR
(`docs/rapport_final_accessfor_vf_fev2025.pdf`) a été versé au dépôt.
Son **annexe p. 51** publie la table `NATURE` → CL_SVAC que la spec 022
§3.4 croyait non publiée et avait calée empiriquement.

- **`acquire_desserte(classification = "accessfor")` est le nouveau
  défaut** : « Route à 1 ou 2 chaussées » → **`reseau_public`**
  (barrière/terminus), « Route empierrée » → `route`, « Chemin » →
  `piste`, **tout le reste** (dont « Sentier », « Rond-point ») → **hors
  desserte**. La table se lit sur `nature` **seul** : `importance` n’y
  figure pas.
- **Sur l’AOI oracle, 108 tronçons sur 256 (42 %) changent de classe.**
  Les 49 « Route à 1 chaussée » passent de route forestière à **réseau
  public** — notre ancien `reseau_public` piloté par `importance ≤ 3`
  n’en attrapait aucun (importances 4 et 5). Les 59 « Sentier » quittent
  la desserte.
- **Routes forestières nommées** : récupérées sur la couche liée
  `route_numerotee_ou_nommee` (attribut `type_de_route`), jointe via
  `liens_vers_route_nommee`. Couche absente ou vide → aucun
  reclassement, sans erreur.
- **Les tronçons hors desserte sont retirés** de la couche rendue, comme
  dans la couche Sylvaccess d’ACCESSFOR qui ne contient que les classes
  1/2/3. `garder_hors_desserte = TRUE` pour inspecter ce qui a été
  écarté — ne pas passer une telle couche à
  [`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md).
- **Rétro-compatibilité** : `classification = "clsvac"` (calage
  empirique de la v1.20.0) et `"heuristique"` (historique) restent
  accessibles, inchangées. D’où un bump **mineur** et non majeur.

**Écarts assumés, non corrigés** (décision) : le MNT reste le **LiDAR
HD** (et non le RGE Alti 5 m d’ACCESSFOR — le rapport p. 16 annonce
lui-même ce remplacement), et les zonages réglementaires restent lus sur
l’**INPN/Patrinat** avec APB et réserve intégrale de parc national,
conformément au corps §2.3.4 du rapport plutôt qu’à son annexe.

**Non couvert** : les deux contraintes d’intégrité du réseau (classe 1
connectée à 2 ou 3, classe 2 connectée à 3) font l’objet de la **spec
025**.

## foretaccess 1.27.0 (2026-07-29)

### Phase C (spec 023, ADR-009) : **ALSroads retiré**

La Phase B ayant validé l’adaptateur dessertR (v1.26.1, 21/21
invariants), le moteur de transition est retiré comme prévu par
l’ADR-009.

- **`ALSroads` et `lidR` ne sont plus utilisés du tout.** Le chemin NDP
  1 ALSroads (~160 lignes : `.lidar_catalogue()`, `.mnt_alsroads()`,
  `.decimer_ctg()`, `.couverture_dalles()`, `.desserte_lidar_mesurer()`,
  `.fusionner_mesure()`) et le garde `.alsroads_dispo()` disparaissent,
  ainsi que le banc `data-raw/validation_desserte_lidar.R` (remplacé par
  `data-raw/phaseB_dessertr.R`). ALSroads avait été le moteur de la
  v1.16.0 à la v1.26.x, puis un repli déprécié.
- **`moteur` reste dans la signature** de
  [`acquire_desserte_lidar()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_lidar.md)
  et
  [`qualifier_desserte()`](https://pobsteta.github.io/foretaccess/reference/qualifier_desserte.md),
  avec `c("auto", "dessertr")` — les deux valeurs convergent. La surface
  d’API est stable si un autre moteur arrive un jour.
  **`moteur = "alsroads"` est désormais une erreur** de
  [`match.arg()`](https://rdrr.io/r/base/match.arg.html).
- **Le repli NDP 0 est inchangé** : sans dessertR, la desserte BD TOPO
  est renvoyée telle quelle, colonnes LiDAR à `NA`, sans jamais planter.
  C’est toujours le seul chemin exercé en CI.
- **Conséquence pratique** : plus de dérivation automatique d’un MNT 1 m
  depuis les points sol — cette béquille servait à rattraper un MNT trop
  grossier pour ALSroads. **Fournir un MNT à 1 m ou plus fin** (le MNT
  LiDAR HD de l’IGN convient), sans quoi les largeurs sortent `NA`.

## foretaccess 1.26.1 (2026-07-29)

### Phase B (spec 023) : trois défauts d’intégration dessertR corrigés

Banc Phase B joué sur la dalle du protocole spec 020 §6bis
(`LHD_FXX_0737_6385`, Chastel-Nouvel, 44,6 M points, MNT 1 m) — script
reproductible `data-raw/phaseB_dessertr.R`. Le volet largeur passait
déjà (**39/44 tronçons mesurés, 0 échec**) mais **trois colonnes
sortaient entièrement `NA`** :

- **`apte_grumier` / `motif_inaptitude` (0/44)** —
  `dsr_trafficability()` rend `list(stations, resume)` ; l’adaptateur
  lisait `traf$APTE_GRUMIER` au premier niveau, toujours `NULL`. La
  trafficabilité grumier (point 4 du §7 de la spec
  23. n’était donc **pas** branchée. Corrigé : lecture dans
      `traf$stations`. Les motifs sont aussi rescindés avant
      déduplication (plus de `largeur+largeur+pente`).
- **`score_lidar` (0/44)** — `CONFIANCE_MNT` n’est émis par
  `dsr_measure()` que si on lui passe l’argument optionnel `confiance`,
  jamais fourni. Corrigé : `densite_sol` de `dsr_layers_pc()` (la source
  recommandée par `?dsr_measure`) est désormais transmis ; il était déjà
  calculé puis jeté. **Sémantique changée** : `score_lidar` n’est plus
  un score 0-100 façon ALSroads mais une **densité de points sol**
  (pts/m², ici 2-34) — à comparer entre tronçons.
- **`etat_classe` / `etat_dessertr` (0/44)** — `.echantillonner_etat()`
  indexait `terra::extract(...)[, 2]`, or sur une **matrice de
  coordonnées** `extract()` ne rend pas de colonne `ID` : l’erreur «
  undefined columns selected » était avalée par un `tryCatch` et rendait
  `NA` partout. Second défaut latent : le raster de `dsr_etat()` est
  **catégoriel**, l’extraction sort le libellé. Corrigé : dernière
  colonne + remappage par la table des niveaux.

**Phase B verte : 21/21 invariants**, dont 9 de **complétude** — la
première série (9/9) était verte avec trois colonnes vides, un invariant
de domaine (« `etat_classe` dans 1:4 ») passant à vide sur du tout-`NA`.
Matrice d’état publiée : 23 `en_service`, 13 `trouee_sans_route`, 6
`hors_route`, 2 `abandonnee` ; `apte_grumier` 1 apte / 38 inaptes
(motifs : largeur, pente, rayon). Largeurs inchangées (1,68-7,66 m,
médiane 2,83).

- **Doc** : l’installation annoncée
  `install.packages("dessertR", repos = "https://r-lidar.r-universe.dev")`
  échouait — dessertR n’y est pas publié. Remplacée par
  `remotes::install_github("pobsteta/dessertR")`.

## foretaccess 1.26.0 (2026-07-28)

### Desserte LiDAR : `dessertR` remplace `ALSroads` (spec 023, ADR-009)

- **Moteur LiDAR par défaut : `dessertR`** (`pobsteta/dessertR`, GPL-3,
  noyau Rust) — réimplémentation **française** **maintenue** de la
  méthode d’ALSroads (Roussel et al. 2022), calibrée BD TOPO / IGN LiDAR
  HD. `ALSroads` (POC non maintenu, calibré Québec) devient un **repli
  de transition déprécié**.
- **[`acquire_desserte_lidar()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_lidar.md)**
  gagne les arguments `mnh` (canal de surface), `moteur`
  (`"auto"`/`"dessertr"`/`"alsroads"`) et `deviation_max` (recalage
  contraint, BD TOPO autoritaire). **Contrat de colonnes préservé**
  (`largeur_carrossable_m`, `largeur_plateforme_m`, `pente_pct`,
  `etat_classe`, `score_lidar`) + **colonnes bonus dessertR** :
  `etat_dessertr`, `devers`, `fosses`, `rayon_courbure_p05`,
  `apte_grumier`, `motif_inaptitude`. Attribut `moteur` sur la sortie ;
  repli NDP 0 inchangé (ne plante jamais).
- **[`qualifier_desserte()`](https://pobsteta.github.io/foretaccess/reference/qualifier_desserte.md)**
  : critère de disparition par **libellé d’état dessertR**
  (`etats_disparus = c("abandonnee", "hors_route")`, repli seuil entier
  pour ALSroads), plus **branchement de la trafficabilité** grumier
  (`retirer_inaptes_grumier`).
- Dépendance **optionnelle non déclarée** (accès dynamique, comme
  ALSroads) :
  `install.packages("dessertR", repos = "https://r-lidar.r-universe.dev")`.
  La CI n’exerce que le repli NDP 0 ; le chemin dessertR est validé hors
  CI (Phase B).

## foretaccess 1.25.0 (2026-07-26)

### Pré-calcul du CVAT sur emprise AOI + buffer (spec 021)

- **[`build_cvat_precomputed()`](https://pobsteta.github.io/foretaccess/reference/build_cvat_precomputed.md)**
  — matérialise le **CVAT** (\[vat_combined()\]) en GeoTIFF 8 bits
  couvrant l’**emprise de travail (AOI élargie de `buffer_m`)**.
  Garantit la couverture : si le MNT fourni (`mnt_existant`, p. ex. une
  mosaïque LiDAR native) **couvre** l’emprise (étendue englobante **et**
  ≥ `seuil` de cellules finies), il est réutilisé ; sinon (mosaïque trop
  courte, dalles LiDAR HD manquantes) le MNT LiDAR HD est **ré-acquis
  sur l’emprise** via \[acquire_mnt()\] (WMS, couvre la bbox demandée)
  **puis le CVAT recalculé**.
- Évite qu’un CVAT calculé sur une mosaïque partielle laisse des trous
  ou un relief tronqué. foretaccess ne télécharge pas de dalles
  `.copc.laz` (acquisition WMS) : la ré-acquisition couvre l’emprise par
  construction.

## foretaccess 1.24.0 (2026-07-25)

### Composite CVAT — VAT combiné du plugin QGIS RVT (spec 021)

- **[`vat_combined()`](https://pobsteta.github.io/foretaccess/reference/vat_combined.md)
  et
  [`cvat_terrain_params()`](https://pobsteta.github.io/foretaccess/reference/cvat_terrain_params.md)**
  — reproduisent le **CVAT** (Combined Visualization for Archaeological
  Topography), la combinaison **par défaut** du plugin QGIS RVT (sortie
  `*_CVAT_8bit.tif`) : `CVAT = 0,5·VAT_general + 0,5·VAT_flat`, mélange
  terrain-adaptatif de deux \[vat_archeo()\]-VAT calculés avec les
  presets `general` (SVF r=10, soleil 35°) et `flat` (SVF r=20 bruité,
  pentes/openness serrés, soleil rasant 15°).
- **Fidélité RVT** : SVF/openness du noyau Rust validé (rayons en
  **pixels**) ; **pente, ombrage et conversion 8 bits portés au mot
  près** de `rvt/vis.py` (`slope_aspect`, `hillshade`, `byte_scale` —
  différences centrales 2-cellules
  - edge padding, `roll_fill_nans` pour les bords NoData ; **pas** le
    Horn de `terra`). Transcrit du wrapper CVAT de `qrvt.py` +
    `default_terrains_settings.json`.
- **Validé pixel à pixel** contre le plugin RVT : oracle synthétique **8
  bits identique à 100 %** (`data-raw/oracle_rvt.R` →
  `fixtures/cvat_oracle.rds`) ; sur un MNT LiDAR HD réel (4000×4000, 0,5
  m), **99,998 % de pixels identiques**, \|Δ\| ≤ 1 sur 100 % (résidu
  float32 RVT vs float64, sans biais).

## foretaccess 1.23.0 (2026-07-25)

### Composite VAT archéo — fusion RVT en R (spec 021)

- **[`vat_archeo()`](https://pobsteta.github.io/foretaccess/reference/vat_archeo.md),
  [`blend_rvt()`](https://pobsteta.github.io/foretaccess/reference/blend_rvt.md)
  et
  [`vat_default_layers()`](https://pobsteta.github.io/foretaccess/reference/vat_default_layers.md)**
  — construisent le composite **VAT** (Visualization for Archaeological
  Topography, Kokalj & Somrak
  2019. à partir d’un MNT : dérivation des 4 canaux (sky-view factor et
        openness+ via le noyau Rust
        [`micro_relief()`](https://pobsteta.github.io/foretaccess/reference/micro_relief.md),
        pente et ombrage via `terra`) puis fusion en une image de
        micro-relief unique. Idéal sur le MNT LiDAR HD IGN à 0,5 m.
- **[`blend_rvt()`](https://pobsteta.github.io/foretaccess/reference/blend_rvt.md)**
  porte la mécanique de fusion de la Relief Visualization Toolbox
  (normalisation, modes
  `normal`/`multiply`/`screen`/`overlay`/`soft_light`/ `luminosity`,
  opacité, repli haut→bas) — transcrite **au mot près** de
  `rvt/blend_func.py`, **y compris** la neutralisation d’opacité
  d’`overlay`/ `soft_light` (mutation de `background` en place), pour un
  rendu identique à RVT.
- **Défauts épinglés** au preset livré `settings/blender_VAT.json` («
  VAT - Archaeological ») et **validés pixel à pixel** contre RVT_py via
  un oracle (`data-raw/oracle_rvt.R` →
  `tests/testthat/fixtures/vat_oracle.rds`, écart ~1,6e-7).

## foretaccess 1.22.0 (2026-07-24)

### Porteur : iso-paramètre avec ACCESSFOR (`pente_descente_max_pct` 40 → 25)

- Le seul paramètre machine qui divergeait d’ACCESSFOR est aligné : la
  **pente max en descente chargée** du porteur passe de **40 % à 25 %**.
  C’est la valeur que retiennent les **deux références réelles** — le
  scénario de test officiel ColduPre (`Tab_Param_test.csv`) **et** le
  produit national ACCESSFOR (rapport final 2025 §2.2) ; le 40 n’était
  que le `def_value` théorique de `dic_AllParam.json`, que ces deux
  références surchargent. Corrige aussi une incohérence code/doc (le
  roxygen documentait déjà 25). Divergence assumée de
  `dic_AllParam.json`, justifiée en commentaire (`config$porteur`).
- **Effet** : le porteur devient (légèrement) plus restrictif sur les
  fortes pentes en descente, comme ACCESSFOR. Surchargeable :
  `foretaccess_config(porteur = list(pente_descente_max_pct = 40))`
  retrouve l’ancien comportement.
- Avec les skidder (déjà iso) et cette correction, **tous les paramètres
  machine sont désormais identiques à ACCESSFOR** (skidder + porteur).

## foretaccess 1.21.0 (2026-07-24)

### Obstacles conformes ACCESSFOR (spec 022 volet B)

- **[`acquire_obstacles_bdtopo()`](https://pobsteta.github.io/foretaccess/reference/acquire_obstacles_bdtopo.md)**
  assemble la **couche obstacles qu’utilise ACCESSFOR** (rapport 2025
  §2.3.4) en un `sf` prêt pour `preprocess(obstacles_complets = )` :
  obstacles **BD Topo** (cours d’eau, surfaces hydro, voies ferrées,
  bâtis, routes principales) **plus** les exclusions réglementaires
  **INPN/MNHN** (famille Patrinat via happign) — arrêtés de protection
  de biotope, réserves naturelles nationales/régionales, réserves
  biologiques, et la **réserve intégrale** des parcs nationaux (filtrée
  sur `zone` — jamais le parc entier). Les lignes sont tamponnées, les
  couches vides ignorées. Distincte
  d’[`acquire_obstacles()`](https://pobsteta.github.io/foretaccess/reference/acquire_obstacles.md)
  (source OpenStreetMap).
- **Effet mesuré (Chastel-Nouvel)** : accord agrégé ACCESSFOR **+1,6
  pt** (81,5 % → 83,1 %), le flip dominant « nous accessible / eux
  inaccessible » réduit. Ici les zonages réglementaires sont absents
  (Lozère rurale) : l’apport vient des cours d’eau/bâtis et serait plus
  fort sur un massif à réserves (Bauges, Morvan).

## foretaccess 1.20.0 (2026-07-24)

### Desserte : classification CL_SVAC alignée ACCESSFOR (spec 022 volet A)

Diagnostic de la divergence
[`classes_debardage()`](https://pobsteta.github.io/foretaccess/reference/classes_debardage.md)
vs la couche **ACCESSFOR** de l’IGN (rapport final 2025) : paramètres
skidder **identiques**, MNT **identique** (RGE Alti 5 m) — le driver
était **la classification de la desserte**.

- **`acquire_desserte(classification = "clsvac")`** (nouveau défaut)
  classe la BD Topo `troncon_de_route` en trois catégories façon
  Sylvaccess CL_SVAC : `piste` (chemins/sentiers, on y traîne), `route`
  (route forestière **carrossable = terminus** du traînage) et
  `reseau_public` (grands axes, barrière). L’ancienne heuristique
  rangeait à tort la **« Route empierrée »** (carrossable) en `piste`,
  ce qui forçait le traînage le long et **gonflait la distance de
  débardage**.
- **Effet mesuré (Chastel-Nouvel)** : accord 9-classes ACCESSFOR **30 %
  → 77 %**, biais de distance **+1,26 → +0,02 bande** (supprimé). Le
  débardage colle désormais à ACCESSFOR sans biais systématique.
- Rétro-compat : `classification = "heuristique"` reproduit bit-pour-bit
  l’ancienne sortie deux classes.

Suite (spec 022 volet B, non implémenté) : couche **obstacles + zonages
réglementaires** conforme ACCESSFOR (BD Topo + Patrinat via happign),
pour les flips accessible↔︎inaccessible résiduels.

## foretaccess 1.19.1 (2026-07-23)

### `qualifier_desserte()` ne segfaulte plus sur une desserte de projet (fix bloquant)

Sur une desserte de projet complète (Chastel-Nouvel, 806 km / 3 299
tronçons) pour seulement 4 dalles LiDAR HD,
[`qualifier_desserte()`](https://pobsteta.github.io/foretaccess/reference/qualifier_desserte.md)
**segfaultait** (~1 h de calcul puis crash mémoire C++, **non
rattrapable par `tryCatch`** — il tuait le worker `future` de l’app).
Cause : après le fix géométrie de 1.19.0, `measure_road` était
réellement appelé sur les **milliers de tronçons hors couverture**
(desserte 806 km ≫ emprise des dalles) ; lidR/ALSroads finit par déraper
sur cette masse de régions sans points.

- **Pré-filtre de couverture (le fix).** L’emprise des dalles (union des
  empreintes du `LAScatalog`) est calculée **une fois** ; tout tronçon
  **hors couverture** retourne `NA` **sans jamais appeler
  `measure_road`**. Plus de crash, et le temps s’effondre (seuls les
  tronçons **sous une dalle** sont mesurés). Validé sur donnée réelle :
  44/256 tronçons couverts attaqués, 212 écartés proprement, en 0,02 s.
- **Bilan enrichi.** L’attribut `bilan` distingue désormais
  **`hors_couverture`** de `echec` (ALSroads) : `mesure` / `trop_court`
  / `hors_couverture` / `geometrie` / `echec` / `total`. L’app peut
  afficher honnêtement « N/3 299 mesurés » (dont la part hors
  couverture), comme le badge `raccorde`.

## foretaccess 1.19.0 (2026-07-23)

### Desserte LiDAR sur une desserte de projet réelle (débloque la chaîne câble)

Mesuré côté app (nemetonshiny) sur une desserte de projet complète
(Chastel-Nouvel, 806 km / 3 299 tronçons, 4 dalles LiDAR HD),
[`qualifier_desserte()`](https://pobsteta.github.io/foretaccess/reference/qualifier_desserte.md)
mesurait **0/3 299** largeurs — alors que la Phase B (1.16) donnait
22/22 sur des routes **triées à la main**. Trois causes, corrigées :

- **Géométrie (la cause du 0/N).** `measure_road` **exige une
  `LINESTRING`** et *échoue* sur la `MULTILINESTRING` de BD TOPO
  `troncon_de_route` (« Expecting LINESTRING geometry… »). Chaque
  tronçon est désormais **ramené à une `LINESTRING` unique** (parties
  contiguës fusionnées, sinon la plus longue) avant mesure. Le 22/22
  marchait parce qu’il castait en LINESTRING ; l’app passait le MULTI
  brut.
- **Tronçons trop courts.** Nouveau paramètre `long_min_m` (défaut 40) :
  [`acquire_desserte_lidar()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_lidar.md)
  **saute** sans appeler ALSroads les tronçons plus courts (instables
  sous son buffer). Une desserte BD TOPO en compte des milliers.
- **Bilan et attentes.** Le message et l’attribut `bilan` du résultat
  décomposent l’issue (mesuré / trop court / hors couverture des dalles
  / géométrie). **Sur une desserte de projet complète, l’essentiel reste
  `NA`** : seuls les tronçons longs **et** sous une dalle se mesurent —
  comportement désormais documenté.

### Composition `qualifier_desserte()` → `places_depot()` (mismatch de colonnes)

- [`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)
  lit la largeur via `.largeur_desserte`, qui ne connaissait que
  `largeur` / `largeur_de_chaussee`, alors que la mesure LiDAR sort
  **`largeur_carrossable_m`** — les deux ne composaient pas.
  `.largeur_desserte` **reconnaît désormais `largeur_carrossable_m` en
  priorité**, et
  [`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)
  gagne un paramètre **`largeur_champ`** pour nommer explicitement la
  colonne.

### Sortie vecteur propre du réseau conçu (`contracter_lignes()`)

- [`reseau_desserte()`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md)
  renvoie `$lignes` au **pas de la grille** (des milliers de
  micro-segments en escalier), lourd à afficher.
  **`contracter_lignes(reseau)`** applique la **même contraction
  topologique** que
  [`vectoriser_reseau()`](https://pobsteta.github.io/foretaccess/reference/vectoriser_reseau.md)
  (chaînes de degré 2 fusionnées en tronçons entre
  jonctions/feuilles/exutoires) et rend un `sf` LINESTRING **propre**,
  sans monter le graphe de flux complet. Prêt à afficher ou à passer au
  typage.

### Performance du glouton — domaine de validité clarifié

- Le speedup annoncé en 1.12 (« ~11,5 min → dizaines de secondes ») est
  **conditionnel** : il suppose un `skidding_m` **réaliste** (\> 0). À
  `skidding_m = 0` avec des parcelles éloignées du réseau, chaque
  cellule de parcelle engendre son propre tracé A\* et le glouton reste
  en **minutes** (~17 min mesurées sur Chastel-Nouvel) — le bornage au
  couloir n’y change rien. Domaine de validité documenté dans la section
  *Performance* de
  [`?reseau_desserte`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md).
  `skidding_m` n’est pas un réglage optionnel.

## foretaccess 1.18.0 (2026-07-23)

### Micro-relief LiDAR — portage RVT en Rust (spec 021, J3)

- **[`rvt_svf_opns()`](https://pobsteta.github.io/foretaccess/reference/rvt_svf_opns.md)
  (noyau Rust) et
  [`micro_relief()`](https://pobsteta.github.io/foretaccess/reference/micro_relief.md)
  (enveloppe terra)** — portent les canaux de micro-relief de la
  **Relief Visualization Toolbox** (RVT, Apache 2.0) : **sky-view
  factor** et **openness** (positive et négative). Ces canaux révèlent
  la plateforme et les talus d’une piste sous couvert bien mieux que le
  MNT brut — entrées de la qualification de desserte (spec 021) et
  utiles à tous les moteurs (places de retournement DFCI, filtrage des
  ancrages câble).
- **Translittéré au mot près** de `horizon_shift_vector` +
  `sky_view_factor_compute` de `rvt/vis.py` (pas réimplémenté depuis les
  articles) : balayage d’horizon `roll`+`fmax` parallélisé par pixel
  (**Rayon**), sémantique NoData reproduite (réflexion de bord =
  `np.pad(reflect)`, `f64::max` = `np.fmax`). SVF (hémisphère) et
  openness (sphère) sortent du **même** balayage ; l’openness négative
  est l’openness du MNT inversé.
- **Non-régression pixel à pixel contre RVT_py** (oracle gelé,
  `data-raw/oracle_rvt.R`) : écart **~2·10⁻⁶ (SVF), ~2·10⁻⁴ °
  (openness)** — le résiduel du float32 interne de RVT. Le test tourne
  en CI **sans Python**.
- Portée : SVF + openness ± seulement. LRM, pente (déjà via
  [`terra::terrain`](https://rspatial.github.io/terra/reference/terrain.html))
  et la gestion des **halos** au raccord de tuiles restent à câbler avec
  le prétraitement du CNN (spec 021, J4) — jalon de recherche
  conditionné à la vérité terrain DESSOPT.

## foretaccess 1.17.0 (2026-07-23)

### Qualification de la desserte par LiDAR (spec 021, Lot 19 — étape 1)

- **[`qualifier_desserte()`](https://pobsteta.github.io/foretaccess/reference/qualifier_desserte.md)**
  — transforme une desserte **déclarée** (BD TOPO, dont les erreurs de
  position pluri-métriques et la largeur vide se propagent aux quatre
  moteurs) en desserte **qualifiée** : géométrie **relocalisée** sur
  l’axe détecté par ALSroads et **`largeur` renseignée** depuis la
  largeur carrossable mesurée. Enveloppe déterministe sur
  \[acquire_desserte_lidar()\] (spec 020) ; sortie conforme au contrat
  d’entrée de
  [`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md)
  → **moteurs et non-régression Sylvaccess inchangés**. Repli **NDP 0**
  gracieux (desserte rendue telle quelle) sans lidR/ ALSroads, testé en
  CI.
- La **qualification d’existence** (retrait des tronçons « disparus »,
  option `retirer_disparues`) est **désactivée par défaut** : sur la
  donnée française les classes d’état les plus basses correspondent à
  des pistes **dégradées mais réelles**, la sémantique n’étant pas
  encore recoupée à une vérité terrain (rôle du projet DESSOPT). Un
  tronçon non mesuré n’est jamais retiré.
- **Étape 1 seulement.** La détection IA des pistes absentes de la BD
  TOPO (CNN) et le portage des canaux de micro-relief RVT en Rust
  restent des **jalons de recherche** (spec 021 §5–7, J3–J5),
  conditionnés à la vérité terrain DESSOPT.

### Documentation

- Statuts des specs 014–018 (épic conception de desserte) rafraîchis de
  « proposé » à **« implémenté »** (fonctions livrées et testées).

## foretaccess 1.16.0 (2026-07-23)

### Desserte LiDAR (spec 020, chantier 4) — Phase B validée sur donnée française

- **ALSroads mesure bien les pistes forestières françaises** — le 0/6 de
  la v1.15.0 était un **faux négatif** dû à un MNT trop grossier (grille
  d’accessibilité à 5 m), pas à un défaut de calibrage Québec. Le guide
  utilisateur d’ALSroads exige un **MNT ≥ 1 m** (profils à 0,5 m). Sur
  Chastel-Nouvel, avec un MNT 1 m : **22/22 pistes mesurées** (largeurs
  carrossables 2,7–8,1 m, classes d’état 1–2). Verdict spec 020 :
  **NÉGATIF → POSITIF**, GO expérimental.
- **[`acquire_desserte_lidar()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_lidar.md)
  garantit la condition MNT.** Quand le MNT fourni est plus grossier que
  1,5 m, la fonction **dérive un MNT à `dtm_res` m** (nouveau paramètre,
  défaut 1) depuis les points sol (classe ASPRS 2) de la dalle
  (`lidR::rasterize_terrain(tin())`). Elle **décime** aussi le nuage
  au-delà de ~15 pts/m² vers ~10 (recommandation du guide) : mesure
  stable, forte accélération. Fournir le MNT LiDAR HD IGN à 0,5 m évite
  la dérivation.

## foretaccess 1.15.0 (2026-07-23)

### Performance

- **Tracé A\* borné au couloir aussi pour `solve` (single-cible).** Le
  bornage introduit en 1.12.0 pour le glouton s’applique désormais à
  chaque **segment** de \[tracer_desserte()\] et aux tracés
  parcelle↔︎parcelle de Steiner : la recherche est restreinte à la boîte
  entre les deux extrémités du segment (marge proportionnelle), avec
  repli plein-emprise. **Résultat bit-identique** (suite inchangée).
  Gain net quand les extrémités sont proches ; Steiner reste ~`N²`
  (mesuré **~650 s pour 4 parcelles**, contre ~860 s) car ses segments
  traversent toute l’emprise — toujours réservé aux petits nombres de
  parcelles.

### Documentation

- **Chantier 4 Phase B — validation française d’ALSroads : résultat
  NÉGATIF.**
  [`acquire_desserte_lidar()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_lidar.md)
  a été exécutée sur donnée réelle (Chastel-Nouvel, dalle LiDAR HD IGN,
  6 routes forestières longues et bien couvertes) : **0/6 mesurées**. Le
  pipeline tourne (CRS, catalogue, `measure_road`), mais ALSroads —
  calibré Québec — **ne détecte pas** les routes françaises avec ses
  paramètres par défaut (l’exemple québécois, lui, se mesure sans
  peine). **No-go production sans recalibrage.**
  [`acquire_desserte_lidar()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_lidar.md)
  reste livrée et utile sur donnée québécoise / après recalibrage.
  Détail et protocole reproductible : `specs/020` §6bis,
  `data-raw/validation_desserte_lidar.R`.

### Interne

- Chemin NDP 1
  d’[`acquire_desserte_lidar()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_lidar.md)
  (code ALSroads-only, non exécutable en
  101. marqué `# nocov` — il est validé hors CI (exemple ALSroads +
       donnée réelle), pas non testé.

## foretaccess 1.14.0 (2026-07-22)

### Nouveautés

- **[`acquire_desserte_lidar()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte_lidar.md)
  — desserte enrichie/corrigée par LiDAR aérien (chantier 4 du brief,
  NDP 1, spec 020).** Enveloppe fine d’**ALSroads** (`measure_road`) :
  depuis un nuage LiDAR HD, recalcule une **géométrie recalée** et, par
  tronçon, la **largeur carrossable** (`largeur_carrossable_m`), la
  largeur de plateforme, la pente en long et l’**état en 4 classes**
  (`etat_classe`). La largeur carrossable est le discriminant d’accès
  camion qui manque à \[places_depot()\] sur la BD TOPO brute (sans
  largeur mesurée, son critère d’accès ne rejette rien). Sortie au
  format d’\[acquire_desserte()\] + ces colonnes, directement
  consommable par
  [`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)/[`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md).
  - **Optionnel, expérimental.** lidR + ALSroads sont accédés
    **dynamiquement** (POC hors CRAN, non déclarés en dépendance) : sans
    eux, **repli NDP 0** — la desserte est rendue inchangée, colonnes
    LiDAR à `NA`, jamais d’échec.
  - **Réserve de calibrage.** ALSroads est calibré Québec (MFFP), **pas
    encore validé sur donnée française** (spec 020, Phase B) : largeurs
    expérimentales jusqu’à validation locale.
  - Le chemin NDP 1 a été **exécuté de bout en bout** sur les données
    d’exemple d’ALSroads (mapping des colonnes vérifié sur la sortie
    réelle). Voir `specs/020-desserte-lidar-alsroads.md`.

## foretaccess 1.13.0 (2026-07-22)

### Corrections

- **Mode Steiner (`reseau_desserte(mode = "steiner")`) : plantage latent
  corrigé.** Le lookback des épingles et de l’anti-croisement
  (`basic_calc`, noyau Rust) remontait la chaîne `came_from` jusqu’à la
  source (`-1`) et indexait **hors bornes**
  (`index out of bounds ... usize::MAX`) — un crash jamais vu car
  Steiner n’avait jamais tourné à l’échelle réelle (chantier 1 du brief
  : « estimé \> 5 h, non mesuré »). Gardes `came_from >= 0` ajoutés :
  près de la source la double-épingle et l’anti-croisement s’arrêtent
  proprement au lieu de planter. Comportement inchangé partout ailleurs
  (suite bit-pour-bit identique). Test de non-régression ajouté.

### Documentation

- **Bornes des optimiseurs
  ([`optimiser_reseau()`](https://pobsteta.github.io/foretaccess/reference/optimiser_reseau.md))
  — chantier 1 volet 2 du brief.** Mesuré sur Chastel-Nouvel après le
  bornage du glouton (1.12.0) : chaque essai réutilise **une** table de
  voisinage et les essais tournent en **parallèle** (`rayon`) →
  **`n_start = 16` en ~10,5 s** (à peine plus qu’un seul glouton).
  Défauts exposables raisonnables : `n_start` 8-32, `n_iter` 100-300,
  sans cap dur. Le levier dominant reste `skidding_m`. Nouvelle section
  *Performance* de
  [`?optimiser_reseau`](https://pobsteta.github.io/foretaccess/reference/optimiser_reseau.md).
  Steiner reste en **N² tracés** (mesuré : 4 parcelles en 859 s) →
  réservé aux petits nombres de parcelles.

## foretaccess 1.12.0 (2026-07-22)

### Performance

- **Moteur glouton de desserte (`reseau_desserte(mode = "glouton")`) :
  de ~11,5 min à quelques dizaines de secondes** (chantier 1 du brief).
  Profilage sur Chastel-Nouvel : le coût était **un tracé A\* par
  cellule-source explorant toute l’emprise** (~200 s/tracé). Deux
  corrections :
  - **A\* borné au couloir de raccordement** (noyau Rust `solver.rs`) :
    chaque parcelle se raccorde au réseau **le plus proche**, donc
    l’optimum vit dans une boîte autour du segment parcelle → réseau ;
    l’A\* y est restreint (marge proportionnelle à la distance directe),
    avec **repli sur l’emprise entière** si aucune connexion n’y est
    trouvée. Un tracé passe de **~200 s à ~20 ms**, résultat
    **identique** (suite de tests bit-pour-bit inchangée) : le tracé
    reste un vrai alignement routier optimal, dans le couloir.
  - **`skidding_m` documenté comme le levier dominant** : le nombre de
    tracés = nombre de cellules-source qui construisent une route. À
    `skidding_m = 0` (défaut) chaque cellule d’une parcelle en génère un
    ; réglé sur la **distance de débardage réelle**, une parcelle
    entière est desservie par **un seul** tracé (mesuré : 6 parcelles en
    7,7 s au lieu de centaines de secondes). Nouvelle section
    *Performance* de
    [`?reseau_desserte`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md).
    `mode = "steiner"` reste en `N²` tracés, réservé aux petits nombres
    de parcelles.

## foretaccess 1.11.0 (2026-07-22)

### Nouveautés

- **[`reseau_desserte()`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md)
  : nouveau booléen `raccorde` + sémantique de `connexe` clarifiée
  (chantier 2 du brief desserte).** Sur une desserte réelle, `connexe`
  (une seule composante 8-connexe pour *existant ∪ créé*) vaut presque
  toujours `FALSE` — dominé par la **fragmentation du réseau existant**
  (des milliers de tronçons qui ne se touchent pas à la résolution de la
  grille), **pas** par un défaut de raccordement. Le nouveau
  **`raccorde`** répond à la vraie question (« toutes les routes créées
  sont-elles rattachées ? ») : `TRUE` ssi les routes créées n’ajoutent
  **aucune** composante par rapport à l’existant seul. C’est le booléen
  à afficher comme indicateur de qualité. Doc
  [`?reseau_desserte`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md)
  (section *Connectivity*) et `print` mis à jour.

### Performance

- **[`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)
  ~40× plus rapide** (chantier 3 du brief). Le balayage passait par
  [`sf::st_line_sample`](https://r-spatial.github.io/sf/reference/st_line_sample.html)
  **une fois par point** (et par ligne), chaque appel re-parsant le CRS
  (`CPL_crs_parameters` = 73 % du temps, profilé sur une desserte
  réelle). Réécrit en **interpolation de coordonnées** (sommets extraits
  une fois par ligne, un seul
  [`terra::extract`](https://rspatial.github.io/terra/reference/extract.html))
  : **19,3 s → 0,47 s** sur 60 km, **sortie bit-identique**. À l’échelle
  départementale, la fonction repasse sous la seconde.

### Documentation

- **[`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)**
  — nouvelle section *Performance et sélectivité* : recette d’entrées
  pour ramener le nombre de départs à un ordre exploitable (couche
  `retournements`, largeur mesurée, `espacement_min_m`/`pente_max_pct`
  resserrés).
- **[`potentiel_cable()`](https://pobsteta.github.io/foretaccess/reference/potentiel_cable.md)**
  — nouvelle section *Performance* : coût ∝ départs × azimuts ; le pas
  de balayage est gouverné par `config$cable$precision`, **pas** par
  `config$cable$pas_angulaire_deg` qui est **inerte** (validé mais non
  lu par le noyau) — clarification d’un malentendu signalé par l’app.

## foretaccess 1.10.0 (2026-07-22)

### Nouveautés

- **[`comparer_accessfor()`](https://pobsteta.github.io/foretaccess/reference/comparer_accessfor.md)
  — matrice de confusion contre la couche ACCESSFOR de l’IGN (livrable
  §5 du brief).** Confronte un raster \[classes_debardage()\] à la
  référence ACCESSFOR (skidder ou porteur) : rasterisation en **plus
  proche voisin** (un code de classe ne s’interpole jamais, avec
  vérification anti-classe-fantôme), traduction via
  \[accessfor_correspondance()\], et cross-tabulation **sur la seule
  intersection des masques forêt** (les surfaces hors intersection sont
  rapportées à part). Rend l’**accord global** (9 classes), l’**accord
  agrégé** accessible/non-accessible (le chiffre robuste), la matrice en
  ha, et un `print` concis. Confronté sur l’AOI Chastel-Nouvel (~610 ha)
  : accord agrégé **81 % (skidder)** / **86 % (porteur)**, quasi
  insensible à la variante de masque (défaut vs `MASQUE-FORETV3`, \< 1
  pt). Le désaccord fin plus marqué du skidder est un décalage de bande
  (desserte de référence différente), pas un flip d’accessibilité.
  Détail : `docs/comparaison-accessfor.md` ; chiffres reproductibles :
  `data-raw/accessfor_compare.R`.

## foretaccess 1.9.0 (2026-07-22)

### Nouveautés

- **[`accessfor_correspondance()`](https://pobsteta.github.io/foretaccess/reference/accessfor_correspondance.md)
  — crosswalk vers la couche ACCESSFOR de l’IGN.** Premier jalon de la
  validation des moteurs terrestres contre une **référence externe
  officielle** : la cartographie nationale d’accessibilité forestière de
  l’IGN (projet **ACCESSFOR**, WFS, édition 2025-01-01), dont les bandes
  de débardage descendent de la même filiation Sylvaccess que les
  nôtres. La fonction fige la table de correspondance `class` ACCESSFOR
  ↔︎ valeur de \[classes_debardage()\], à joindre sur l’**entier**
  (jamais sur le libellé). Le domaine réel a été vérifié au WFS sur le
  département cible (48) — 8 classes, identiques terme pour terme aux
  nôtres, **y compris** la bande ouverte `> 2000 m` et la classe «
  inexploitable (pente) » : `class 3..8` → nos bandes `1..6`, `class 1`
  → inaccessible, `class 2` → inexploitable ; `hors_foret` n’a pas de
  code ACCESSFOR (ses polygones *sont* la forêt). Script reproductible :
  `data-raw/accessfor.R`.
- **\[classes_debardage()\] accepte désormais un objet
  `foretaccess_porteur`** en plus de `foretaccess_skidder` : même
  structure (`accessibilite` + `distance_debardage`), mêmes bandes.
  Prérequis à la comparaison du porteur contre `acces_porteur`
  d’ACCESSFOR.

## foretaccess 1.8.0 (2026-07-22)

### Nouveautés

- **`acquire_inputs(volume = )` — injection du volume sur pied dans le
  pipeline d’acquisition (spec 019).** Complète
  [`volume_depuis_p1()`](https://pobsteta.github.io/foretaccess/reference/volume_depuis_p1.md)
  (v1.7.0) :
  [`acquire_inputs()`](https://pobsteta.github.io/foretaccess/reference/acquire_inputs.md)
  gagne un argument `volume` (facultatif) qui **relaie** un volume sur
  pied jusque dans `out$volume`, prêt pour `preprocess(volume = )` puis
  le câble. Le volume est **injecté, jamais téléchargé** — sa source est
  l’indicateur **P1** de Nemeton (inventaire ou MNH LiDAR). Trois formes
  acceptées, via un unique argument polymorphe : un `SpatRaster` en
  m³/ha, un chemin de raster, ou un `sf` d’unités portant un champ m³/ha
  (`champ_volume`, défaut `"P1"`, rasterisé par
  [`volume_depuis_p1()`](https://pobsteta.github.io/foretaccess/reference/volume_depuis_p1.md)).
  Aligné sur la grille du **MNT bufferisé** : le câble somme le volume
  jusque dans le halo, un volume tronqué à l’AOI sous-estimerait l’IPC
  des lignes de bord. CRS différent du MNT → erreur (ADR-004) ; grille
  différente, même CRS → rééchantillonné (bilinéaire, densité) avec
  avertissement ; couverture partielle de l’emprise → avertissement
  chiffré. **Aucune dépendance à Nemeton** : le raccord (P1 → volume)
  vit dans l’orchestrateur (nemetonshiny). Voir
  `specs/019-acquisition-volume.md`.

## foretaccess 1.7.0 (2026-07-22)

### Nouveautés

- **[`volume_depuis_p1()`](https://pobsteta.github.io/foretaccess/reference/volume_depuis_p1.md)
  — pont entre l’indicateur P1 de Nemeton et le volume du câble.** Le
  moteur câble et la sélection (Lot 5) lisent un **raster de volume sur
  pied en m³/ha** (`pre$volume`) :
  [`potentiel_cable()`](https://pobsteta.github.io/foretaccess/reference/potentiel_cable.md)
  le somme sur les cellules forestières qu’une ligne couvre pour en
  tirer le volume de la ligne et l’**IPC** (indice de production câble =
  volume / longueur). ForêtAccess ne *calcule* pas ce volume — c’est une
  entrée. Sa source naturelle est l’indicateur **P1** de Nemeton
  (`nemeton::indicateur_p1_volume()`), qui rend un `sf` d’unités portant
  un volume en m³/ha (dérivable d’un inventaire **ou d’un MNH LiDAR**).
  `volume_depuis_p1(p1, mnt, champ = "P1")` projette ce champ sur la
  grille du MNT et rend un `SpatRaster` `volume` prêt pour
  `preprocess(volume = )`. Rasterisation par **centre de cellule** (le
  volume/ha est une densité, pas une quantité à étaler sur les bords) ;
  cellules hors unité à `NA` (pas de bois, pas zéro). **Aucune
  dépendance à Nemeton** : la fonction consomme l’`sf` déjà calculé,
  d’où qu’il vienne (P1, BD Forêt, relevé). Garde-fous : CRS identique
  au MNT sans reprojection implicite (ADR-004), champ m³/ha numérique et
  positif.

## foretaccess 1.6.1 (2026-07-21)

### Corrections

- **[`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)
  — l’heuristique de la 1.6.0 était contredite par l’oracle.**
  Confrontée au jeu ColduPre, dont la desserte porte l’attribut relevé
  `CABLE` (**2 places de dépôt sur 125 tronçons**), la version 1.6.0
  n’en retrouvait **aucune**, à tous les seuils. Trois erreurs de
  modèle, corrigées :

  - **La planéité mesurait le versant, pas la plateforme.** La pente
    était extraite du MNT au point candidat ; à 5 m de résolution, la
    banquette d’une route (4-5 m de large) n’est pas résolue, donc on
    mesurait le versant. Les deux vraies places sont sur des versants à
    **24 %** et **65 %** — la seconde est le tronçon le plus raide du
    réseau. Le critère éliminait donc systématiquement la montagne,
    c’est-à-dire le terrain où l’on câble. On mesure désormais la
    **pente en long** de la route (dénivelé le long de l’axe sur
    `fenetre_plateforme_m`, nouveau paramètre, défaut 50 m) : les deux
    vraies places y sont à **1,1 %** et **3,2 %**. Défaut
    `pente_max_pct` : 15 → **6 %**.
  - **L’accès rejetait sur `classe` et `dfci`.** Or l’une des deux
    vraies places est une *piste forestière* à `CL_DFCI = 0`. Ces
    attributs sont désormais **rapportés** dans la colonne `acces` mais
    ne rejettent plus ; seule une largeur **mesurée** et insuffisante
    rejette.
  - **L’éclaircissement inter-tronçons supprimait les vraies places.**
    Le glouton « la plus plate d’abord » évinçait les deux, chacune
    battue par un point plus plat à 18 m et 93 m sur une route voisine.
    L’espacement ne vaut plus que **le long d’un même tronçon**
    (l’échantillonnage le garantissait déjà) ; aucun tronçon retenu ne
    perd sa dernière place.

  Résultat sur l’oracle : **rappel 2/2** (contre 0/2), 54 tronçons
  retenus sur

  125. La **précision reste de l’ordre de 4 %** :
       [`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)
       est un **pré-filtre grossier**, ce que sa documentation, son
       message de sortie et sa nouvelle section *Validation* disent
       maintenant explicitement. Banc reproductible :
       `data-raw/oracle_places_depot.R` ; tests de non-régression opt-in
       sur ColduPre (`SYLVA=...`).

## foretaccess 1.6.0 (2026-07-21)

### Nouveautés

- **[`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)
  — candidates de places de dépôt pour le câble.** Le moteur câble
  attend une couche de départ dédiée (`potentiel_cable(departs = )`,
  l’équivalent du `c_file_departure` de Sylvaccess) : sans elle, le
  balayage part de **toute** la desserte, ce qui rend la couverture
  massivement optimiste (une piste n’accueille pas un câble-mât) et le
  calcul très long. Quand aucun relevé n’existe,
  [`places_depot()`](https://pobsteta.github.io/foretaccess/reference/places_depot.md)
  en dérive des **candidates** de la desserte, par quatre critères
  vérifiables sur la donnée : **accès camion** (largeur mesurée, puis
  flag `dfci` de
  [`flag_dfci()`](https://pobsteta.github.io/foretaccess/reference/flag_dfci.md),
  puis `classe` — le premier attribut disponible décide), **demi-tour**
  (traversante ou cul-de-sac muni d’une aire de retournement, appliqué
  *uniquement* si une couche `retournements` est fournie), **planéité**
  de la plateforme (pente `<= pente_max_pct`) et **proximité de la
  forêt**. Les points retenus sont **éclaircis** à `espacement_min_m`
  (la plus plate d’abord), le coût du balayage câble étant proportionnel
  au nombre de cellules de départ. Sortie : un `sf` portant le champ
  `cable`, à passer directement à `potentiel_cable(departs = )`, ou les
  tronçons porteurs (`sortie = "troncons"`). Le résultat est
  explicitement annoncé comme **heuristique** : une place de dépôt reste
  un fait de terrain.

## foretaccess 1.5.0 (2026-07-18)

### Nouveautés

- **MNT LIDAR HD téléchargé fin puis agrégé** —
  [`acquire_mnt()`](https://pobsteta.github.io/foretaccess/reference/acquire_mnt.md)
  récupère désormais la couche primaire (MNT LIDAR HD) à une résolution
  **fine** (`res_lidar_m`, défaut 1 m) sur l’emprise →
  `lidar_mnt_aoi_buffer.tif`, puis l’**agrège** (moyenne, facteur
  `res_m / res_lidar_m`) vers le MNT de travail à `res_m`. Le 5 m est
  ainsi dérivé proprement d’un MNT fin, au lieu d’être demandé
  directement au WMS (qui échantillonne depuis une pyramide plus
  grossière). Les couches de repli (HIGHRES / RGE ALTI, plus grossières)
  restent téléchargées en direct à `res_m`. Nouveau paramètre
  `res_lidar_m` sur
  [`acquire_mnt()`](https://pobsteta.github.io/foretaccess/reference/acquire_mnt.md)
  et
  [`acquire_inputs()`](https://pobsteta.github.io/foretaccess/reference/acquire_inputs.md)
  (passer `res_lidar_m >= res_m` désactive l’agrégation).

### Corrections

- **Build** — `R/dfci-source.R` contenait des caractères non-ASCII dans
  des littéraux de chaîne (messages `cli`), faisant échouer
  `R CMD check --as-cran` (`error_on = "warning"`) ; accents passés en
  `\uXXXX`.
  [`acquire_dfci()`](https://pobsteta.github.io/foretaccess/reference/acquire_dfci.md)
  et
  [`flag_dfci()`](https://pobsteta.github.io/foretaccess/reference/flag_dfci.md)
  sont ajoutés à l’index de référence pkgdown. (Ces deux checks n’étant
  pas requis par la protection de branche, la 1.4.0 avait été publiée
  malgré leur rouge.)

## foretaccess 1.4.0 (2026-07-18)

### Nouveautés

- **Source du réseau DFCI** — le flag `dfci` (`CL_DFCI`), source du
  camion DFCI (spec 006) laissé vide depuis la phase 1 « faute de source
  dédiée » (spec 010 §10.2), est désormais **alimenté automatiquement**
  par
  [`acquire_inputs()`](https://pobsteta.github.io/foretaccess/reference/acquire_inputs.md)
  (paramètre `dfci = TRUE`, défaut). Deux stratégies via la nouvelle
  fonction exportée
  [`flag_dfci()`](https://pobsteta.github.io/foretaccess/reference/flag_dfci.md)
  :
  - **Voie A — réseau DFCI OpenStreetMap** :
    [`acquire_dfci()`](https://pobsteta.github.io/foretaccess/reference/acquire_dfci.md)
    récupère les pistes taguées `ref:FR:DFCI` (+ alias
    `ref:dfci`/`dfci_ref`), l’identifiant officiel d’une piste DFCI
    (wiki OSM *FR:France/DFCI et DECI*). Les tronçons de desserte
    coïncidant (à tolérance près) sont flaggés.
  - **Voie B — repli géométrique** (si OSM ne couvre pas l’emprise) : on
    retient les pistes soit **traversantes** et d’emprise ≥ 10 m, soit
    en **cul-de-sac muni d’une aire de retournement**
    (`highway=turning_circle`/`turning_loop`, à portée du bout pendant).
    Heuristique explicitement signalée (faux positifs possibles).
- [`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md)
  conserve désormais la **largeur** (emprise) BD TOPO, requise par le
  critère d’emprise du repli.
- Les seuils DFCI d’acquisition sont **pilotables via
  [`foretaccess_config()`](https://pobsteta.github.io/foretaccess/reference/foretaccess_config.md)**
  (bloc `dfci` : `tol_appariement_m`, `emprise_min_m`,
  `rayon_retournement_m`) et transmis par
  `acquire_inputs(..., config = )` à
  [`flag_dfci()`](https://pobsteta.github.io/foretaccess/reference/flag_dfci.md).

## foretaccess 1.3.1 (2026-07-17)

### Corrections

- **MNT acquis via LIDAR HD** —
  [`acquire_mnt()`](https://pobsteta.github.io/foretaccess/reference/acquire_mnt.md)
  récupère désormais le modèle numérique de terrain depuis la couche
  **LIDAR HD** (`IGNF_LIDAR-HD_MNT`, Lambert-93 natif), avec repli
  automatique sur `HIGHRES` puis RGE ALTI si le LIDAR ne couvre pas
  l’emprise. Le WMS RGE ALTI servait sur certaines tuiles un MNT « en
  blocs » dont les marches fabriquaient de fausses pentes en grille
  (jusqu’à \> 350 %), faussant l’exclusion « pente d’abattage » (faux
  `inexploitable` en lignes) et, plus généralement, tous les résultats
  dépendant de la pente. Sur une AOI test, la forêt faussement exclue
  passe de ~33 % à ~0,2 % (conforme à Sylvaccess).

## foretaccess 1.3.0 (2026-07-17)

### Nouvelles fonctionnalités

- **Pondération du tracé par la surface de coût de construction** —
  option `pondere_cout` sur
  [`tracer_desserte()`](https://pobsteta.github.io/foretaccess/reference/tracer_desserte.md),
  [`reseau_desserte()`](https://pobsteta.github.io/foretaccess/reference/reseau_desserte.md)
  et
  [`optimiser_reseau()`](https://pobsteta.github.io/foretaccess/reference/optimiser_reseau.md).
  À `TRUE`, le solveur A\* minimise le **coût de construction €/m**
  (surface du Lot 14) au lieu de la seule distance géométrique, en
  contournant les cellules chères et en empruntant les corridors bon
  marché. L’admissibilité de l’heuristique est préservée (remise à
  l’échelle par le coût minimal de la zone franchissable), donc le tracé
  reste optimal. Défaut `FALSE` = comportement d’origine bit-pour-bit
  (SylvaRoad).
- **[`classes_debardage()`](https://pobsteta.github.io/foretaccess/reference/classes_debardage.md)**
  — expose le raster « classes de débardage » de Sylvaccess à partir de
  la sortie du skidder : bandes de distance
  (`config$skidder$classes_distance_m` : 0-250 … \> 2000 m) +
  `inaccessible` + `inexploitable` (pente d’abattage locale dépassée) +
  `hors_foret`. Raster catégoriel avec table de couleurs, directement
  cartographiable et compatible
  [`recapituler()`](https://pobsteta.github.io/foretaccess/reference/recapituler.md).

### Documentation

- Nouveaux articles pkgdown : *Conception d’un réseau de desserte*,
  *Architecture & feuille de route*, et *Choix de conception :
  ForêtAccess vs Sylvaccess* (analyse des choix d’ingénierie face à
  Sylvaccess).
- **Attribution complète** des travaux dérivés (Sylvaccess, SEILAPLAN,
  SylvaRoad, Forest Road Designer, ForestRoadNetwork) dans le README et
  `CITATION.cff` ; nouveau schéma d’architecture couvrant les deux épics
  (`man/figures/architecture.svg`).
- Note de performance dédiée `docs/performance-coldupre.md` : câble
  re-chronométré à isopérimètre `c_sup = 3` (~40 s, ~5× plus rapide que
  le Cython grâce à `rayon`).
- Référence exacte de la source Sylvaccess figée (forge INRAE, commit
  `372abaf`, ADR-006 et README).

## foretaccess 1.2.0 (2026-07-16)

### Conception de desserte forestière (épic Lots 14 → 18)

Nouvelle chaîne complète pour **concevoir** un réseau de desserte
forestière (et plus seulement cartographier l’accessibilité), portage
propre de **SylvaRoad** (Dupire/ONF), **Forest Road Designer**
(PANOimagen) et **ForestRoadNetwork** (Klemet), tous GPL v3. De la
surface de coût au réseau typé et optimisé :

- **Coût de construction (Lot 14)** —
  [`surface_cout_construction()`](https://pobsteta.github.io/foretaccess/reference/surface_cout_construction.md)
  produit un `foretaccess_cout_construction` (deux `SpatRaster` : `cout`
  €/m additif et `franchissable`), paramétré par `config$desserte$cout`.
- **Solveur de tracé A\* (Lot 15, noyau Rust)** —
  [`tracer_desserte()`](https://pobsteta.github.io/foretaccess/reference/tracer_desserte.md)
  trace une route de moindre coût sous contraintes de constructibilité
  (pente longitudinale, dévers, épingles, rayon de braquage, contrôle de
  profil), à voisinage disque, via le crate `cablehelp` ; sortie
  `foretaccess_trace` (`sf` LINESTRING). Paramètres dans
  `config$desserte$trace`.
- **Réseau multi-cibles (Lot 16)** — `reseau_desserte(..., mode =)`
  connecte N parcelles au réseau existant au moindre coût cumulé, en
  réutilisant les troncs (arborescence). Deux modes : `"glouton"`
  (MTAP→STAP séquentiel) et `"steiner"` (arbre couvrant de poids
  minimal). Sortie `foretaccess_reseau` (`sf` + raster), vérifiée
  connexe et desservant toutes les parcelles.
- **Flux de bois & typage (Lot 17)** —
  [`vectoriser_reseau()`](https://pobsteta.github.io/foretaccess/reference/vectoriser_reseau.md)
  transforme le réseau en graphe topologique
  (`foretaccess_reseau_graphe`) ;
  [`calculer_flux()`](https://pobsteta.github.io/foretaccess/reference/calculer_flux.md)
  sème des sources et accumule le volume vers les exutoires ;
  [`typer_desserte()`](https://pobsteta.github.io/foretaccess/reference/typer_desserte.md)
  classe les tronçons par seuils de flux (primaire/secondaire/tertiaire)
  avec conversion temporaire optionnelle. Sortie
  `foretaccess_desserte_typee`, persistable via le socle spatial
  (GeoPackage/PostGIS).
- **Optimisation du réseau (Lot 18, noyau Rust)** —
  `optimiser_reseau(..., strategie =)` explore l’espace des ordres
  d’insertion pour améliorer le glouton, sans jamais faire pire :
  `"multistart"` (K ordres perturbés en parallèle, `rayon`), `"recuit"`
  (recuit simulé, Akay 2004) et `"riprute"` (rip-up & reroute, avec
  garde-fou de connexité). Sortie `foretaccess_reseau` enrichie d’un
  journal de convergence.

Travail dérivé de Sylvaccess et des outils cités ci-dessus, distribué
sous GPL v3.

## foretaccess 1.1.0 (2026-07-16)

### Optimisation de la hauteur des supports câble façon SEILAPLAN (spec 013)

Nouvelle méthode de placement des supports du câble-mât, activable par
`cable$methode_supports = "seilaplan"` (défaut `"sylvaccess"`). Elle
transcrit l’algorithme de **Bont & Heinimann (2012)** du plugin QGIS
**SEILAPLAN** — un **graphe + plus court chemin (Dijkstra)** qui
optimise **position et hauteur** des supports — en réutilisant la
mécanique caténaire Newton/Irvine déjà validée (noyau Rust `cablehelp`),
et non la mécanique de Zweifel de SEILAPLAN.

- **Fidélité** : confrontée cellule à cellule à l’oracle Sylvaccess
  `c_option_h=true` sur ColduPre, la méthode monte l’accord de **93,2 %
  à 94,7 %**, récupère du trop-conservateur (faux-négatifs 1915 → 1465)
  sans excès d’optimisme (faux-positifs 25 → 29), pour un gain en
  fenêtre **+454 ≈ le +470** de l’oracle.
- **Perf** : ~**2,8×** le `_NoH` (pré-filtre géométrique des arêtes,
  amorçage Newton partagé par travée, portée prolongée au pas raster).
- **Défaut inchangé** : `"sylvaccess"` (variante `_NoH`, fidélité
  ColduPre garantie) reste le défaut, bit-pour-bit identique.

Le portage direct de `OptPyl_Up2` de Sylvaccess (tenté puis shelvé,
buggé et lent) et le flag expérimental `optimiser_hauteur_fixation` ont
été **retirés** au profit de cette voie. Voir
`specs/013-seilaplan-hauteur.md` et
`docs/comparaison-cable-seilaplan.md`.

## foretaccess 1.0.0 (2026-07-15)

Première version **majeure**. Le sens du bump est celui décidé au Lot 11
: `v1.0.0` signifie « **validée contre le vrai moteur Sylvaccess** »,
non « périmètre atteint ». Ce préalable est désormais tenu sur les
**quatre moteurs**, confrontés cellule à cellule au jeu officiel
ColduPre (sorties Sylvaccess v3.6 produites en propre, aucun oracle
n’étant livré avec le dépôt amont) :

| Moteur      | Accord      | Trop optimistes | Trop conservateurs |
|-------------|-------------|-----------------|--------------------|
| Skidder     | **99,95 %** | 0,04 %          | 0,01 %             |
| Porteur     | **99,72 %** | 0,22 %          | 0,06 %             |
| Câble       | **98,36 %** | 1,24 %          | 0,40 %             |
| Camion DFCI | **99,87 %** | 0,00 %          | 0,13 %             |

Et **toutes les distances collent**, décomposition comprise (débusquage,
traînage en forêt et sur piste, total) : écart médian à l’arrondi près,
la pondération de la piste dans l’arbitrage (`d_foret + 0,5·d_piste` en
propagation, `+ 0,1·d_piste` en arbitrage route/piste) comprise.

### Camion DFCI — moteur radial transcrit de Sylvaccess (Lot 12a.4)

La spec 006 reposait sur une hypothèse fausse (« Sylvaccess n’a pas de
module DFCI ») : le moteur beta a été **jeté et réécrit** en
transcription à la lettre de `debusq_dfci`. Ce n’est pas un plus court
chemin (le Dijkstra `calc_dist_dfci` existe dans le `.pyx` mais y est
désactivé) mais un **lancer de rayons radial** : depuis chaque pixel du
réseau DFCI (flag `CL_DFCI`), une lance est tirée dans les 360 azimuts
(pas 1°), épouse le relief (longueur 3D cumulée), plafonnée à
`dfci_lmax = 440 m`, arrêtée par la pente (\> `dfci_slope_max = 110 %`),
un obstacle ou le bord. Boucle chaude portée en **Rust** (`dfci_scan`),
comme le câble ; sortie à **6 classes** de défendabilité (`inaccessible`
/ `non_defendable_pente` / `defendable_c1/c2/c3` / `hors_foret`) plus
longueur de lance, dénivelé, lien forêt↔︎réseau et pente pompier. Accord
**99,87 %**, longueur de lance et dénivelé à 0,0 m d’écart médian.

### Périmètre

Les quatre moteurs terrestres et câble, la sélection de lignes câble, le
passage à l’échelle (tuilage), la base spatiale et l’agrégation,
l’acquisition depuis une AOI (IGN / OSM), la documentation et la
publication (pkgdown). Dettes assumées, sans effet sur ColduPre et
documentées dans `PLAN.md` : optimisation de la hauteur de fixation du
câble (`c_option_h = 1`, hors défaut v3.6) et sélection des lignes câble
tamponnées (corollaire du Lot 5).

## foretaccess 0.14.0 (2026-07-15)

### Lot 12a — affinage de fidélité (câble, porteur, skidder)

Sur le socle de confrontation à l’oracle du Lot 11, quatre écarts
résiduels traités, mesure à l’appui sur le jeu officiel ColduPre (411
309 cellules forestières). Principe directeur : **fidélité avant
optimisation** — chaque changement est mesuré sur l’oracle avant d’être
retenu.

Accord cellule à cellule après le lot :

| Moteur  | Accord      | Trop optimistes | Trop conservateurs |
|---------|-------------|-----------------|--------------------|
| Skidder | **99,95 %** | 0,04 %          | 0,01 %             |
| Porteur | **99,72 %** | 0,22 %          | 0,06 %             |
| Câble   | **98,36 %** | 1,24 %          | 0,40 %             |

#### Câble — pêchage latéral (`c_l_hor`) — 96,58 % → 98,36 %

La couverture d’une ligne faisable n’est plus son seul axe mais le
**rectangle** de demi-largeur `c_l_hor` (40 m) autour du segment
desserte → bout de ligne, comme `create_rast_couv` chez Sylvaccess : un
**tampon perpendiculaire inconditionnel** (la charge décrochée à côté de
la ligne, pas dessous). `build_lat_rays()` dans le noyau Rust ; ajouté à
la seule couverture, pas à la surface/volume de la ligne. Ferme ~86 % du
reliquat trop conservateur (2,79 % → 0,40 %). La contrepartie (trop
optimiste 0,63 % → 1,24 %) tient à ce qu’on tamponne *toute* ligne
candidate, là où Sylvaccess ne retient qu’une sélection (`Tab_result`) —
corollaire du Lot 5, pas du tampon.

#### Porteur — fusion plat/radial et héritage du grappin

Le porteur arbitre désormais entre propagation **sur terrain plat** et
desserte **radiale** comme Sylvaccess (radial l’emporte si
`Dforet_radial < Dforet_plat + 0,1·Dpiste_plat`, asymétrique et strict),
puis fait **hériter le grappin** de la rampe conduite
(`Dforet = Dbras + Dforet_rampe`). Les distances collent alors,
décomposition comprise : traînage sur piste −3,0 m, forêt +1,2 m, total
+0,5 m d’écart médian.

#### Skidder — pondération de la piste dans l’arbitrage (veto)

Transcription **à la lettre** du mécanisme de Sylvaccess : ce n’est pas
un moteur de coût mais un **veto** imbriqué (`pyx:3712`), avec deux
coefficients — `0,5` dans la propagation entre pistes, `0,1` dans
l’arbitrage piste/route. Propagation par **correction d’étiquettes** (le
veto brise la monotonie d’un Dijkstra). Accord skidder maintenu à 99,95
%.

#### Banc — angle mort des distances porteur fermé

`oracle_compare.R` compare désormais aussi les **distances** du porteur
(traînage piste, forêt, total), pas seulement la carte binaire
d’accessibilité : une carte peut coïncider alors que les distances
divergent. C’est ce banc élargi qui a révélé puis validé le correctif
12a.2b.

## foretaccess 0.13.0 (2026-07-14)

### Lot 11 — confrontation à l’oracle Sylvaccess réel

Sylvaccess v3.6 tourne désormais en local et produit son oracle sur son
propre jeu de test officiel (`test/ColduPre`, 411 309 cellules
forestières), qui ne livre aucune sortie de référence — il faut
l’exécuter. Banc : `data-raw/oracle_coldupre.R` (ForêtAccess sur les
mêmes entrées) et `data-raw/oracle_compare.R` (comparaison cellule à
cellule).

Accord cellule à cellule après correctifs :

| Moteur  | Accord      | Trop optimistes | Trop conservateurs |
|---------|-------------|-----------------|--------------------|
| Skidder | **99,95 %** | 0,04 %          | 0,01 %             |
| Porteur | **99,72 %** | 0,22 %          | 0,06 %             |
| Câble   | **96,58 %** | 0,63 %          | 2,79 %             |

Les distances collent, **décomposition comprise** : débusquage à 0,0 m
d’écart médian, traînage en forêt à 0,2 m, traînage sur piste à 0,4 m,
distance totale à 0,2 m. Le reliquat est l’arrondi (Sylvaccess stocke
ses distances en `int16`), borné par la demi-cellule.

#### Divergences corrigées (moteurs terrestres)

- **`.masque_vecteur()` perdait les géométries non-polygonales** :
  [`terra::vect()`](https://rspatial.github.io/terra/reference/vect.html)
  sur une couche `sf` hétérogène ne retient qu’un seul type et abandonne
  les autres sans erreur. Rasterisation par famille (surface / ligne /
  point) puis union.
- **Rasterisation `ALL_TOUCHED`** : Sylvaccess rasterise chacune de ses
  couches vectorielles avec `ALL_TOUCHED=TRUE` ; toute cellule effleurée
  compte. Aligné (`.masque_vecteur()`, `.rasteriser_desserte()`), avec
  priorité `route < piste < dfci < reseau_public`.
- **Nouvelle classe de desserte `reseau_public`** : la route ouverte à
  la circulation est le point de chargement du camion, pas une place de
  dépôt — et pour les engins de débardage, une barrière. Exclue des
  sources de balayage et de la zone roulable, versée aux obstacles du
  porteur.
- **Le traînage sur piste ne paie plus le surcoût d’obstacle** : une
  route n’est pas un obstacle à la circulation sur elle-même
  (`Pond_pente` réseau vs `Pond_pente2` forêt).
- **Le seuil d’abattage porte sur le maximum local 3 × 3 de la pente**,
  pas sur la pente de la cellule (`slopes_skid()`) : la zone d’exclusion
  est dilatée d’une cellule. `pre$slope_max_local` ajouté.
- **Troisième passe de treuillage du skidder** (`skid_debusq_contour`) :
  la machine entre en forêt, s’arrête au bord du terrain roulable et
  treuille **de là**, en emportant sa distance déjà parcourue.
  `treuiller(depart_cout = )`.
- **Porteur** : grappin depuis la seule forêt conduite (`Dforet > 0`),
  propagation **Dijkstra sur terrain plat** qui manquait entièrement
  ([`terrain_plat()`](https://pobsteta.github.io/foretaccess/reference/terrain_plat.md),
  [`zone_plate_connectee()`](https://pobsteta.github.io/foretaccess/reference/zone_plate_connectee.md)),
  et passe contour symétrique (`conduire(sources=, depart_cout=)`).

#### Câble

- **`potentiel_cable(departs = )`** : les lignes ne partent plus de
  toute cellule de desserte mais d’une couche de **places de dépôt**
  (attribut `cable`) — 2 tronçons sur 125 à ColduPre.

### Lot 4 — clôture du noyau câble (supports intermédiaires)

- **Placement des supports intermédiaires** (`OptPyl_Up_NoH`, recherche
  en faisceau `get_Tabis`, jusqu’à `c_sup = 3`), avec coupe de la ligne
  au point le plus lointain atteint. La dette « zéro support » du Lot 4
  est soldée.
- **`check_line()`** — validité géométrique de la ligne : elle finit en
  forêt, ne traverse pas plus de 75 m de non-forêt d’affilée, et ne
  court pas en travers d’un versant raide.
- **Ligne « machine en bas »** (`OptPyl_Down_init_NoH` /
  `OptPyl_Down_NoH`) : le balayage traite désormais les deux sens de
  débardage et choisit par dominance mât / ancrage.

Balayage câble : **79 s** contre 198 s à Sylvaccess, à périmètre
désormais égal (3 supports).

### Défauts de configuration alignés sur Sylvaccess

Audit complet de
[`foretaccess_config()`](https://pobsteta.github.io/foretaccess/reference/foretaccess_config.md)
contre `dic_AllParam.json` (règle : Sylvaccess fait foi).

- Câble : `c_E` 160 000 → **100 000**, `c_q2`/`c_q3` 0,9 → **0,5**,
  `c_angle` 20 → **30°**, `c_safe` 2 → **2,5** (il divise `Tmax`).
- Porteur : `pente_descente_max_pct` 25 → **40**.
- DFCI : `distance_defense_max_m` 100 → **440**, `pente_defense_max_pct`
  40 → **110**, classes `0;120;280;440`. `Sylvaccess_5_dfci.py` existe —
  `specs/006` supposait l’inverse.
- Bornes de pente du câble **dérivées** du type de chariot/câble et du
  sens de débardage
  ([`bornes_pente_cable()`](https://pobsteta.github.io/foretaccess/reference/bornes_pente_cable.md)),
  et précision du balayage gouvernée par `c_precision`
  ([`precision_cable()`](https://pobsteta.github.io/foretaccess/reference/precision_cable.md)).

## foretaccess 0.12.0 (2026-07-13)

### Portage Rust du balayage câble (point chaud)

- **[`potentiel_cable()`](https://pobsteta.github.io/foretaccess/reference/potentiel_cable.md)
  porté dans le noyau Rust** (`cablehelp`, `cable_scan`) :
  l’orchestration 360°/pixel — extraction du profil, recherche de la
  plus longue travée faisable, accumulation couverture/lignes — vit
  désormais dans le crate, parallélisée sur les cellules de desserte via
  **`rayon`**. R prépare les entrées et réassemble les sorties SIG ; la
  frontière reste minimale et typée (ADR-001).
- **Non-régression bit-pour-bit** vis-à-vis de l’ancienne double boucle
  R (accessibilité, longueur/azimut, table des lignes candidates) :
  arrondi demi-au-pair ([`round()`](https://rdrr.io/r/base/Round.html) R
  / IEC 60559) et séquences [`seq()`](https://rdrr.io/r/base/seq.html)
  reproduits à l’identique. Gain mesuré **~5×** (grille 60 × 60, 60
  départs : 36 s → 6 s), avec passage à l’échelle sur les grandes
  emprises grâce au parallélisme.

### Article « Cartes de sortie sur une AOI réelle » (site pkgdown)

- Le pipeline complet exécuté sur `data-raw/aoi.gpkg` (massif des
  Cévennes), chaque sortie cartographiée sur **fond OpenStreetMap**
  (entrées MNT/desserte/forêt, sorties skidder/porteur/DFCI en raster,
  câble et agrégation zonale en vecteur). Cartes pré-rendues par
  `data-raw/cartes.R` (acquisition IGN + tuiles OSM via `maptiles`),
  embarquées en images (aucun calcul ni réseau à la construction).

## foretaccess 0.11.0 (2026-07-12)

### Lot 10 — Acquisition des entrées depuis une AOI

Télécharge automatiquement les couches du pipeline à partir d’un simple
polygone d’emprise (AOI), au lieu de les fournir à la main (étend EF-1).
Approche **config-driven** (patron nemeton) : endpoints et couches
déclarés dans `inst/datasources/FR.json`, jamais codés en dur.

- **`acquire_inputs(aoi, sources, cache_dir, res_m, crs, buffer_m, ...)`**
  : orchestre l’acquisition de MNT (RGE ALTI), desserte (BD TOPO), forêt
  (BD Forêt v2), obstacles (OpenStreetMap) et parcellaire cadastral
  (optionnel). Sortie `foretaccess_inputs` **directement consommable par
  [`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md)**.
- **Fonctions par source** :
  [`acquire_mnt()`](https://pobsteta.github.io/foretaccess/reference/acquire_mnt.md),
  [`acquire_desserte()`](https://pobsteta.github.io/foretaccess/reference/acquire_desserte.md)
  (dérive le champ `classe` route/piste depuis BD TOPO),
  [`acquire_foret()`](https://pobsteta.github.io/foretaccess/reference/acquire_foret.md),
  [`acquire_cadastre()`](https://pobsteta.github.io/foretaccess/reference/acquire_cadastre.md)
  (IGN via `happign`),
  [`acquire_obstacles()`](https://pobsteta.github.io/foretaccess/reference/acquire_obstacles.md)
  (bâti / eau / voies ferrées / falaises via `osmdata`).
- **Résolveur config-driven** :
  [`get_country_config()`](https://pobsteta.github.io/foretaccess/reference/get_country_config.md),
  [`get_data_source()`](https://pobsteta.github.io/foretaccess/reference/get_data_source.md),
  [`get_layer_service()`](https://pobsteta.github.io/foretaccess/reference/get_layer_service.md),
  [`get_national_crs()`](https://pobsteta.github.io/foretaccess/reference/get_national_crs.md),
  [`list_countries()`](https://pobsteta.github.io/foretaccess/reference/list_countries.md)
  lisent le JSON par pays. Changer un endpoint ne touche pas au code.
- **Robustesse** : cache idempotent (`cache_dir/layers/<couche>/`,
  réutilisé sauf `overwrite`) ; `happign`/`osmdata` en **Suggests** avec
  message d’installation ciblé ; **verrou CRS** strict sur l’AOI ;
  buffer 100 m par défaut pour capter la desserte hors emprise. Les
  appels réseau sont isolés (wrappers mockables) : les tests unitaires
  tournent **hors-ligne** ; un test d’intégration réseau est **opt-in**
  (`FORETACCESS_RUN_ONLINE_TESTS=TRUE`).
- **Vignette** « Acquérir les entrées depuis une AOI » + `specs/010`.

## foretaccess 0.10.0 (2026-07-12)

### Lot 9 — Documentation & publication

Rend le paquet utilisable par un tiers (DoD produit). Clôt le périmètre
v1 fonctionnel (Lots 0–5, 7–9 ; DFCI Lot 6 en beta).

- **Vignette `foretaccess`** : le **pipeline complet** de bout en bout
  sur le jeu jouet — prétraitement, moteurs skidder / porteur, camion
  DFCI, câble (potentiel
  - sélection), agrégation zonale, persistance GeoPackage. **Exécutée**
    à la compilation : elle documente *et* teste le pipeline
    ([`vignette("foretaccess")`](https://pobsteta.github.io/foretaccess/articles/foretaccess.md)).
- **README** à jour : section *Démarrage rapide*, statut réel des lots,
  renvoi à la vignette et à la roadmap, attribution Sylvaccess (GPL v3)
  conservée.
- **Site pkgdown** : index de référence groupé par thème/lot + article,
  listant tous les exports.
- `DESCRIPTION` : `knitr` / `rmarkdown` en `Suggests`,
  `VignetteBuilder: knitr`.
- `specs/009-publication.md` fige les décisions (vignette exécutée, pas
  de CLI shell, `NEWS.md` tient lieu de changelog).

## foretaccess 0.9.0 (2026-07-12)

### Lot 8 — Base spatiale & agrégation zonale

Rend les sorties **exploitables en base** (EF-9, EF-12) : écriture
indexée et agrégation par entité de gestion. Complète le socle
`StorageBackend` du Lot 0.

- **`agreger_zones(classes, zones, volume, id)`** : agrège n’importe
  quel raster catégoriel d’accessibilité (skidder, porteur, DFCI,
  couverture câble) en **surfaces** (ha) et **volumes** (m³) **par
  zone** (massif / parcelle / commune) et par classe. Pendant zonal de
  [`recapituler()`](https://pobsteta.github.io/foretaccess/reference/recapituler.md).
  Sortie `sf` à colonnes larges `surface_<classe>_ha` (+
  `volume_<classe>_m3`), directement persistable et requêtable.
  Croisement raster **vectorisé** ; verrou CRS strict ; propriété de
  **partition** (somme zonale = récap global) vérifiée en test.
- **Index spatial PostGIS** :
  [`sb_write_layer()`](https://pobsteta.github.io/foretaccess/reference/sb_write_layer.md)
  crée désormais un **index GiST** sur la géométrie après l’écriture
  idempotente (idempotent lui-même, `spatial_index = TRUE` par défaut).
  Côté GeoPackage, le R-tree est créé automatiquement — équivalence
  acquise.
- **`specs/008-base-spatiale.md`** fige les décisions ; l’agrégation est
  en R/terra, backend-agnostique (testable sans base, persistable dans
  les deux backends).

## foretaccess 0.8.0 (2026-07-12)

### Lot 6 — Camion DFCI (beta) : zone défendable

Sortie **beta** de défense de la forêt contre les incendies (EF-8).
Cartographie la **zone défendable** — la forêt qu’un camion peut
atteindre et défendre depuis les dessertes DFCI. Conception propre (le
module DFCI n’est pas dans les sources Sylvaccess de référence),
cohérente avec l’architecture des moteurs terrestres.

- **`camion_dfci(pre, config, write_dir, bord)`** : signature identique
  à
  [`skidder()`](https://pobsteta.github.io/foretaccess/reference/skidder.md)
  /
  [`porteur()`](https://pobsteta.github.io/foretaccess/reference/porteur.md),
  directement branchable sur
  [`traiter_par_tuiles()`](https://pobsteta.github.io/foretaccess/reference/traiter_par_tuiles.md).
  La zone défendable est un **tampon au terrain** — un plus court chemin
  pondéré par la pente
  ([`propager_cout()`](https://pobsteta.github.io/foretaccess/reference/propager_cout.md) +
  [`surface_cout_skidder()`](https://pobsteta.github.io/foretaccess/reference/surface_cout_skidder.md))
  depuis les dessertes DFCI, plafonné à la portée de défense et coupé
  au-delà de la pente d’intervention. Aucun nouveau noyau : réutilise le
  service partagé du Lot 2.
- **Sorties** : raster catégoriel `accessibilite` (`defendable` /
  `non_defendable` / `hors_foret`), `distance_defense` (m),
  `allocation`, `recap` surfaces/volumes, écriture COG optionnelle.
- **Configuration `config$dfci`** : portée de défense (100 m), pente
  d’intervention max (40 %), classes de desserte-source (`"dfci"`).
  Hypothèses de travail explicites, non Sylvaccess (surchargeables,
  validées au chargement).
- **Tuilage** : sortie certifiée, identique au mono-bloc sur les
  cellules certifiées. Le réseau DFCI étant clairsemé, une tuile sans
  source reste indéterminée (le halo grandit) ; l’absence de source au
  niveau top-level lève une erreur ciblée.
- **Limites (beta)** documentées (`specs/006-dfci.md`, roxygen) : ni
  combustible, ni vent, ni physique de lance ; carrossabilité des
  dessertes non qualifiée (QUALIROAD). Sortie de **première
  hiérarchisation**, pas de dimensionnement.

## foretaccess 0.7.0 (2026-07-12)

### Lot 5 — Sélection multicritère des lignes câble

Sortie **décisionnelle** du volet câble (EF-7). Parmi les lignes
faisables du balayage 360°/pixel (Lot 4), on sélectionne un
sous-ensemble non redondant maximisant la couverture selon des critères
pondérés. Porté de `select_best_lines` / `create_best_table` (Sylvaccess
v3.6, GPL v3).

- **Table des lignes candidates** :
  [`potentiel_cable()`](https://pobsteta.github.io/foretaccess/reference/potentiel_cable.md)
  émet désormais `$lignes`, une candidate par couple (départ, azimut)
  faisable, avec surface forêt couverte, longueur, sens (amont/aval),
  nombre de supports, et — si un raster de volume est fourni — volume
  total et **IPC** (= volume / longueur).
- **[`selectionner_lignes()`](https://pobsteta.github.io/foretaccess/reference/selectionner_lignes.md)**
  : filtrage par limites min/max, score pondéré normalisé (maximiser →
  `valeur / p98` ; minimiser → `1 − valeur / max`), classement
  déterministe, **sélection gloutonne** (une ligne retenue apporte au
  moins 60 % de surface nouvelle). Sortie **`sf`** des lignes
  (LINESTRING, CRS strict) et **raster de couverture**.
- **Configuration** de la sélection dans `config$cable$selection`
  (poids, limites, sens préféré, contribution minimale). Les critères
  volume/IPC sont neutralisés automatiquement en l’absence de donnée de
  volume.

Six critères MVP (surface, supports, sens, longueur, volume, IPC) ;
VAM×10 et coût €/m³ de v3.6 repoussés. La reproductibilité vis-à-vis de
v3.6 sur le jeu test reste à confronter à un oracle réel ; le
déterminisme est verrouillé.

## foretaccess 0.6.0 (2026-07-12)

### Lot 4 — Noyau câble (Rust, CableHelp)

Premier moteur **non terrestre**, et point où le portage
`extendr`/`rextendr` prend son sens. La mécanique de câble-mât
(caténaire élastique) est portée depuis le code source Sylvaccess v3.6
(`sylvaccess_cython3.pyx`, GPL v3) dans le crate Rust `cablehelp`,
exposée via `extendr` ; l’orchestration SIG reste en R.

- **Caténaire élastique + Newton-Raphson** (`cable_f_x`, `cable_f_z`,
  `cable_calcul_xs`, `cable_calcul_zs`, `cable_newton_thtv`,
  `cable_find_thtv_tmax`). Le terme `Lo/EAo` (allongement sous tension)
  distingue le modèle d’une caténaire idéale. Résolution par Jacobien
  analytique, repli sur grille.
- **Faisabilité d’une travée** (`cable_check_droite`,
  `cable_check_hlinemin`) : la charge balaie la travée, on résout les
  tensions à chaque position et on vérifie la garde au sol dans
  `[hauteur_cable_min_m, hauteur_cable_max_m]` et la tension sous la
  limite admissible.
- **Optimisation de travée** (`cable_find_lomin`, `cable_test_span`) :
  longueur à vide minimale à tension = Tmax, pente bornée, contrainte
  d’angle au support intermédiaire. Amorçage par grille grossière
  (substitut aux tables `Tabmesh`).
- **Orchestration**
  ([`potentiel_cable()`](https://pobsteta.github.io/foretaccess/reference/potentiel_cable.md))
  : balayage 360°/pixel depuis la desserte, extraction du profil MNT,
  test d’une ligne **0 support** jusqu’à la longueur maximale,
  couverture des cellules forestières. Sortie `foretaccess_cable`.
- **Configuration câble** complétée avec les matériels v3.6
  (`config$cable`).

Extensions prévues (voir `specs/004-cable.md`) : placement de supports
intermédiaires (`OptPyl_Up`, avec oracle réel), pêchage latéral, portage
Rust de l’orchestration.

## foretaccess 0.5.1 (2026-07-12)

### Conformité du porteur — zone de conduite

Relecture de `Sylvaccess_3_forwarder.py` (construction de `Zone_OK` /
`Pente_ok_forwarder`). Deux corrections à `.zone_conduite()` :

- **Bug de borne de pente.** La zone bornait la pente par
  `min(travers, montée, descente)` = 15 %, alors que Sylvaccess la borne
  par le **maximum** = 30 %, le balayage affinant ensuite par le sens et
  le dévers. Le `min` excluait à tort les cellules roulables en montée
  dans le sens de la pente.
- **Saut hors forêt** (`distance_hors_desserte_max_m`, 200 m). Le
  porteur peut couper par un terrain récoltable non forestier, depuis le
  contour de la forêt, pour rejoindre un massif isolé — l’analogue de
  [`zone_roulable_connectee()`](https://pobsteta.github.io/foretaccess/reference/zone_roulable_connectee.md)
  du skidder. Le halo suffisant du tuilage intègre désormais ce saut.

La **double passe** réseau/contour reste une dette assumée : sans sortie
Sylvaccess de référence, son modèle de distance en composantes séparées
ne peut être validé sur les fixtures synthétiques. Voir
`specs/003-porteur.md`.

## foretaccess 0.5.0 (2026-07-11)

### Lot 3 — Moteur Porteur (forwarder)

Deuxième moteur terrestre,
[`porteur()`](https://pobsteta.github.io/foretaccess/reference/porteur.md).
Rédigé sur le code source Sylvaccess v3.6 (`Sylvaccess_3_forwarder.py`,
`sylvaccess_cython3.pyx`), qui renverse l’hypothèse « porteur = skidder
aux seuils différents ».

- La conduite est un **balayage radial** depuis le réseau de desserte
  (`fwd_azimuts_forest_roadnet`), non un plus court chemin. Nouvelle
  fonction exportée
  [`conduire()`](https://pobsteta.github.io/foretaccess/reference/conduire.md),
  qui partage la géométrie de rayons du treuillage mais s’en distingue
  par trois filtres, tous sur la pente du terrain **en degrés** :
  - **pente en long signée par l’altitude** : une cellule plus haute que
    la route relève de la descente (le porteur y ramène le bois chargé
    en descendant), plus basse de la montée ;
  - **dévers dépendant de l’azimut** : `pente_travers / cos(90 - Δ)`,
    nul dans le sens de la pente, maximal en travers — le basculement
    latéral de la machine ;
  - **accumulateur de distance en pente forte**, plafonné à
    `distance_pente_forte_max_m`.
- Pas de treuil, mais un **grappin** de `portee_grue_m` (8 m) : une
  extension géométrique bornée du terrain récoltable, reproduisant
  `fwd_add_hoist`.
- La distance retenue est **3D**.

Le porteur se tuile mieux que le skidder : sa portée étant bornée
(conduite 300 m, grappin 8 m), le halo suffisant est petit et connu.
`traiter_par_tuiles(moteur = porteur)` donne un résultat identique au
mono-bloc.

### Généralisation du tuilage

[`traiter_par_tuiles()`](https://pobsteta.github.io/foretaccess/reference/traiter_par_tuiles.md)
accepte un argument `couches` : il n’est plus lié aux couches du skidder
et sert n’importe quel moteur.

### Dette assumée

Le saut hors forêt du porteur (`f_dmax_outfor`, l’équivalent de
[`zone_roulable_connectee()`](https://pobsteta.github.io/foretaccess/reference/zone_roulable_connectee.md)
du skidder) et la double passe réseau/contour ne sont pas encore
implémentés. Voir `specs/003-porteur.md`.

## foretaccess 0.4.0 (2026-07-10)

### Lot 7 — Passage à l’échelle (tuilage, certificat, parallélisme)

Le brief exige un résultat tuilé **identique** au traitement mono-bloc.
Un halo fixe ne le donne pas : le traînage est un plus court chemin sans
portée bornée, et la connexité d’un massif à la desserte peut passer par
un détour arbitrairement long. Un halo trop court produit des artefacts
de bordure — distances trop grandes, cellules faussement inaccessibles —
que rien ne signale.

- [`certifier_propagation()`](https://pobsteta.github.io/foretaccess/reference/certifier_propagation.md)
  **prouve** l’exactitude cellule par cellule. Deux propagations sur la
  fenêtre : `d_R` depuis les sources, `d_∂` depuis le bord ouvert pris à
  coût nul. Si `d_R(v) ≤ d_∂(v)`, aucun chemin extérieur ne peut faire
  mieux. L’allocation est exacte si l’inégalité est stricte ; `∞ ≤ ∞`
  certifie l’inaccessibilité ; la connexité n’est que le cas `coût ≡ 0`.
- [`decouper_emprise()`](https://pobsteta.github.io/foretaccess/reference/decouper_emprise.md)
  découpe en fenêtres d’écriture **disjointes** avec halo. Le halo ne
  sert qu’au calcul : la recomposition est une mosaïque, sans règle de
  fusion.
- [`traiter_par_tuiles()`](https://pobsteta.github.io/foretaccess/reference/traiter_par_tuiles.md)
  double le halo tant que des cellules restent non certifiées. Au
  plafond, elles sortent en `indetermine` avec un avertissement — jamais
  rangées dans `non_accessible`, jamais tronquées en silence. Une
  cellule non certifiée ne publie rien : ni classe, ni distance, ni
  allocation.
- Parallélisme par tuile via **`mirai`** (nouvelle dépendance).
  `workers = 1` s’exécute sans démon. Le résultat ne dépend pas du
  nombre de workers.
- Sorties en COG recomposé.

#### Le halo, et ce qu’il coûte

Le certificat n’est satisfait que si le halo dépasse la plus longue
distance qui peut entrer dans la tuile, et le surcoût surfacique croît
comme `(1 + 2·halo/tuile)²`. Mesuré : 2,5× le mono-bloc avec
`tuile = 4 × halo`, mais **27×** quand le halo dépasse la tuile.

`distance_trainage_piste` atteint 4 km sur données réelles et aurait
imposé des tuiles de 16 km. Elle vit pourtant sur le réseau de desserte
— unidimensionnel et creux : une seule propagation globale la donne
exactement.
[`traiter_par_tuiles()`](https://pobsteta.github.io/foretaccess/reference/traiter_par_tuiles.md)
la précalcule, et elle cesse d’être un moteur de halo.

### Nouvelles fonctions

[`decouper_emprise()`](https://pobsteta.github.io/foretaccess/reference/decouper_emprise.md),
[`fenetre_tuile()`](https://pobsteta.github.io/foretaccess/reference/fenetre_tuile.md),
[`certifier_propagation()`](https://pobsteta.github.io/foretaccess/reference/certifier_propagation.md),
[`traiter_par_tuiles()`](https://pobsteta.github.io/foretaccess/reference/traiter_par_tuiles.md).
[`skidder()`](https://pobsteta.github.io/foretaccess/reference/skidder.md)
accepte `bord` et certifie alors ses sorties.

## foretaccess 0.3.1 (2026-07-10)

### Conformité à Sylvaccess v3.6

Première exécution sur données réelles (AOI de 7,2 km², RGE ALTI + BD
TOPO). Elle a révélé deux écarts au code source que le jeu jouet ne
pouvait pas exposer.

- `distance_hors_desserte_max_m` **ne plafonne pas la distance de
  débardage**. C’est la distance maximale que le skidder peut parcourir
  **hors forêt**, sur du terrain roulable, pour rejoindre un massif
  qu’aucune desserte ne touche. Nouvelle fonction exportée
  [`zone_roulable_connectee()`](https://pobsteta.github.io/foretaccess/reference/zone_roulable_connectee.md),
  qui reproduit la construction en trois temps de `Pente_ok_skidder`
  (connexité depuis la desserte, saut borné hors forêt, recollement), et
  [`terrain_roulable()`](https://pobsteta.github.io/foretaccess/reference/terrain_roulable.md),
  son critère de pente sans le critère forêt.
- La `distance_trainage_piste` est désormais pondérée par la pente,
  comme le traînage en forêt
  (`Dfwd_flat_forest_tracks(f, Lien_Piste, Pond_pente, …)`), et non
  propagée à coût uniforme.

Sur l’AOI de test, la surface parcourable augmente de 1,9 ha.

### Performance

- Le tas binaire du Dijkstra était recopié à chaque opération
  (sémantique de copie de R sur un vecteur porté par une liste) :
  **357×** sur une sonde de 200 000 insertions.
- Le balayage radial de treuillage portait des vecteurs pleine longueur
  sous un masque de rayons vivants : compacter les survivants le rend
  **2,2×** plus rapide, à sortie identique bit à bit.

[`skidder()`](https://pobsteta.github.io/foretaccess/reference/skidder.md)
traite désormais 7,2 km² en 22 s CPU (3,05 s/km²) sur un cœur.

## foretaccess 0.3.0 (2026-07-10)

### Lot 2 — Moteur Skidder (+ service least-cost partagé)

Les règles sont **dérivées du code source Sylvaccess v3.6** (GPL v3,
`forge.inrae.fr/sylvain.dupire/sylvaccess`), et non de l’article — qui
n’en donne pas les équations. Trois d’entre elles contredisaient nos
hypothèses initiales.

- **[`propager_cout()`](https://pobsteta.github.io/foretaccess/reference/propager_cout.md)**
  et
  **[`chemin_optimal()`](https://pobsteta.github.io/foretaccess/reference/chemin_optimal.md)**
  : service de plus court chemin sur grille, partagé avec le porteur
  (Lot 3) et le camion DFCI (Lot 6). Dijkstra 8-connexe, coût porté par
  la **cellule d’arrivée** (et non la moyenne des deux cellules, comme
  [`terra::costDist()`](https://rspatial.github.io/terra/reference/costDist.html)),
  diagonale × `sqrt(2)`, plafond de coût, et raster d’**allocation**
  identifiant la source atteinte. Aucune dépendance nouvelle. Le tas
  binaire vit dans des vecteurs mutés en place : le passer en liste
  ferait recopier le vecteur à chaque opération (sémantique de copie de
  R), rendant le Dijkstra quadratique — mesuré à 357× plus lent sur 200
  000 insertions.
- **[`surface_cout_skidder()`](https://pobsteta.github.io/foretaccess/reference/surface_cout_skidder.md)**,
  **[`ponderation_pente()`](https://pobsteta.github.io/foretaccess/reference/ponderation_pente.md)**
  : la fonction de coût est `sqrt(1 + (p/100)^2)`, le facteur
  d’allongement 3D de la traversée d’une cellule. Elle ne dépend que de
  la pente **absolue** : la propagation est **isotrope**.
- **[`treuiller()`](https://pobsteta.github.io/foretaccess/reference/treuiller.md)**
  : le treuillage n’est **pas** un plus court chemin, mais un balayage
  radial 360° au pas de 1°, en ligne droite, avec une distance **3D** et
  une contrainte de dégagement du câble (la corde reste entre le sol et
  `hauteur_degagement_max_m`, attachée à `hauteur_attache_treuil_m`).
  Les rayons vivants sont compactés à chaque pas : la plupart meurent en
  quelques cellules, et le travail s’effondre (2,2× sur terrain réel).
- **[`distance_treuillage_max()`](https://pobsteta.github.io/foretaccess/reference/distance_treuillage_max.md)**,
  **[`coefficients_bascule()`](https://pobsteta.github.io/foretaccess/reference/coefficients_bascule.md)**
  : la loi de bascule est affine en **dénivelé**, pas en pente. À plat,
  la distance admissible vaut **80,23 m** — ni 50 (plafond amont), ni
  100 (plafond aval).
- **[`skidder()`](https://pobsteta.github.io/foretaccess/reference/skidder.md)**
  : orchestrateur. Classes d’accessibilité, distances de treuillage, de
  traînage (forêt et piste) et de débardage, allocation, trajets
  optionnels, écriture GeoTIFF/COG.
- **[`recapituler()`](https://pobsteta.github.io/foretaccess/reference/recapituler.md)**
  : surfaces et volumes par classe, avec une ligne `indetermine`
  explicite — les bordures ne sont jamais rangées silencieusement dans
  une classe métier.
- **[`zone_roulage()`](https://pobsteta.github.io/foretaccess/reference/zone_roulage.md)**,
  **[`zone_treuillable()`](https://pobsteta.github.io/foretaccess/reference/zone_treuillable.md)**
  : les obstacles **partiels** bloquent le roulage mais pas le
  treuillage ; les obstacles **complets** reçoivent un surcoût additif
  prohibitif mais **fini** (1000), et ne sont pas `NA`.

### Changements

- [`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md)
  conserve désormais le **MNT** dans son résultat (`$mnt`) : les moteurs
  en ont besoin, le treuillage raisonnant sur les altitudes. Ajout
  additif.
- Nouveaux paramètres `config$skidder`, aux défauts v3.6 lus dans le
  `.pyx` : `hauteur_attache_treuil_m`, `hauteur_degagement_max_m`,
  `surcout_obstacle_complet`, `option_modelisation`,
  `classes_distance_m`.

### Limites connues

- Seule l’**option de modélisation 1** (privilégier le treuillage) est
  implémentée ; l’option 2 lève une erreur explicite.
- Le plafond `distance_hors_desserte_max_m` n’est pas appliqué, et la
  hiérarchie route / piste est réduite à deux niveaux. Voir
  `specs/002-skidder.md`.

## foretaccess 0.2.0 (2026-07-09)

### Lot 1 — I/O & prétraitement

- **[`preprocess()`](https://pobsteta.github.io/foretaccess/reference/preprocess.md)**
  : socle commun aux quatre moteurs. Produit un objet
  `foretaccess_preprocessing` dont tous les rasters partagent exactement
  la grille du MNT (pente, exposition, masque forêt, desserte
  catégorielle, masques d’obstacles, masque d’exclusion de pente, volume
  aligné).
- **[`valider_entrees()`](https://pobsteta.github.io/foretaccess/reference/valider_entrees.md)**
  : validation **stricte** des entrées — CRS commun, alignement de
  grille, champ `classe` de la desserte, géométries non vides et
  valides, emprises se recouvrant. Aucune reprojection ni
  rééchantillonnage silencieux ; chaque manquement lève une erreur
  ciblée.
- **[`calculer_terrain()`](https://pobsteta.github.io/foretaccess/reference/calculer_terrain.md)**
  : pente en pourcentage et exposition en degrés depuis le nord (plat =
  `NA`), via `terra`. Méthode configurable
  (`config$general$methode_pente` : `"Horn"` par défaut, ou `"Evans"`).
- Écriture GeoTIFF/**COG** optionnelle (`preprocess(write_dir = )`) et
  relecture par
  **[`lire_rasters()`](https://pobsteta.github.io/foretaccess/reference/lire_rasters.md)**.
- Chaque entrée est acceptée comme **chemin de fichier** ou comme objet
  déjà chargé (`SpatRaster` / `sf`), conformément à l’ADR-004.
- Non-régression sur oracle **analytique** : le MNT jouet (plan incliné
  à 20 %) valide pente, exposition et masques via
  [`compare_to_oracle()`](https://pobsteta.github.io/foretaccess/reference/compare_to_oracle.md).

### Divers

- Ajout des badges README (R-CMD-check, version, pkgdown, couverture
  Codecov, lifecycle, licence) et du site pkgdown + job de couverture en
  CI.

## foretaccess 0.1.0 (2026-07-09)

### Lot 0 — Fondations

- Squelette de **package R** + **crate Rust `cablehelp`** liée par
  `extendr`
  ([`cablehelp_version()`](https://pobsteta.github.io/foretaccess/reference/cablehelp_version.md)
  comme preuve de chaîne R ↔︎ Rust).
- **Configuration** métier validée (`checkmate`), défauts **Sylvaccess
  v3.6**, chargement/écriture YAML.
- Interface **`StorageBackend`** : implémentations **PostGIS** et
  **GeoPackage**, sans backend par défaut (ADR-002).
- **Jeu de données jouet** (`inst/extdata/toy/`) + **harnais de
  non-régression**
  ([`compare_to_oracle()`](https://pobsteta.github.io/foretaccess/reference/compare_to_oracle.md)).
- **CI** (lint/tests/`R CMD check`/`cargo test`/`clippy`) et
  **infrastructure de versionnage** (`release.yml`, garde-fou
  `version-consistency`).

## foretaccess 0.0.1 (2026-07-08)

- Jalon **documentaire** d’amorçage : PRD, backlog, roadmap (§10),
  ADR-001…007. Aucun code (voir `docs/`).
