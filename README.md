# Gestionnaire de tâches et de processus (Bash)

Mini-projet 3 : Système d'exploitation Linux (CI GBM2-TIS).
Script Bash interactif permettant de lancer des tâches de test, de suivre leurs processus et de contrôler leur exécution.

---

## Sommaire

1. [Présentation](#1-présentation)
2. [Prérequis et exécution](#2-prérequis-et-exécution)
3. [Structure du projet](#3-structure-du-projet)
4. [Fonctionnement général](#4-fonctionnement-général)
5. [Variables globales](#5-variables-globales)
6. [Description détaillée des fonctions](#6-description-détaillée-des-fonctions)
7. [Programme principal](#7-programme-principal)
8. [Gestion des erreurs](#8-gestion-des-erreurs)
9. [Format du fichier historique.txt](#9-format-du-fichier-historiquetxt)
10. [Guide de la syntaxe Bash utilisée](#10-guide-de-la-syntaxe-bash-utilisée)
11. [Scénario de test](#11-scénario-de-test)
12. [Limites connues](#12-limites-connues)
13. [Équipe](#13-équipe)

---

## 1. Présentation

### Contexte
Un utilisateur travaille sur plusieurs tâches simultanément (traitement de fichiers, génération de rapports, analyse de données). Un outil est nécessaire pour lancer ces tâches, suivre leur état et gérer leur exécution.

### Objectif
Développer un gestionnaire de tâches en Shell permettant de :
- lancer des tâches au premier plan et en arrière-plan ;
- afficher leur PID et leur état ;
- demander leur arrêt avec confirmation ;
- conserver un historique horodaté ;
- signaler automatiquement la fin d'une tâche.

### Notions de cours mobilisées
- Processus, PID, arrière-plan et premier plan.
- Variables, saisie (`read`), affichage (`echo`, `printf`).
- Structures de contrôle : `case`, `if`, `while`, `for`.
- Fonctions et codes de retour.
- Redirections et journalisation.

---

## 2. Prérequis et exécution

### Prérequis
- Système Linux (Ubuntu) avec le shell Bash (version 4 ou supérieure).
- Aucune installation supplémentaire : seules des commandes standard sont utilisées (`kill`, `ps`, `grep`, `cut`, `awk`, `date`, `sleep`).

### Récupération du projet
```bash
git clone https://github.com/mayssaferjani29/mini-projet-linux-gestion-taches.git
cd mini-projet-linux-gestion-taches
```

### Exécution
```bash
chmod +x gestion_taches.sh     # donner le droit d'exécution (x minuscule)
./gestion_taches.sh            # lancer le script
```

Variante sans modifier les droits :
```bash
bash gestion_taches.sh
```

### Vérification de la syntaxe (sans exécuter)
```bash
bash -n gestion_taches.sh
```

---

## 3. Structure du projet

```
mini-projet-linux-gestion-taches/
├── gestion_taches.sh    # script principal
├── README.md            # documentation
├── .gitignore           # exclut historique.txt du dépôt
└── historique.txt       # généré à l'exécution (non versionné)
```

---

## 4. Fonctionnement général

Le script suit cette logique :

1. Affichage du menu (8 choix).
2. Attente de la saisie de l'utilisateur pendant 1 seconde au maximum.
3. Si une saisie a lieu : exécution de la fonction correspondante via `case`.
4. À chaque seconde : vérification de la fin des tâches lancées pendant la session.
5. Répétition jusqu'au choix 8 (Quitter).

### Menu

| Choix | Fonctionnalité | Fonction appelée |
|---|---|---|
| 1 | Lancer une tâche de test (premier plan) | `lancer_tache` |
| 2 | Lancer une tâche en arrière-plan | `lancer_arriere_plan` |
| 3 | Afficher les tâches lancées par le script | `afficher_taches` |
| 4 | Consulter l'état d'une tâche | `etat_tache` |
| 5 | Afficher le PID d'une tâche | `afficher_pid` |
| 6 | Demander l'arrêt d'une tâche | `arreter_tache` |
| 7 | Afficher l'historique des tâches | `afficher_historique` |
| 8 | Quitter | (message de sortie) |

---

## 5. Variables globales

```bash
HISTORIQUE="historique.txt"
LANCEES=""
NOTIFIEES=""
```

| Variable | Rôle |
|---|---|
| `HISTORIQUE` | Nom du fichier journal. Le placer dans une variable permet de le modifier à un seul endroit. |
| `LANCEES` | Liste des PID des tâches lancées pendant la session en cours (séparés par des espaces). |
| `NOTIFIEES` | Liste des PID dont la fin a déjà été signalée, afin d'éviter les messages répétés. |

**Syntaxe** : une variable se déclare sans espace autour du `=` (`VAR="valeur"`) et se lit avec `$VAR` ou `"$VAR"`. Les guillemets protègent la valeur en cas d'espaces ou de valeur vide.

---

## 6. Description détaillée des fonctions

### 6.1 `tache_active`

```bash
tache_active() {
    kill -0 "$1" 2>/dev/null
}
```

**Rôle** : tester si un processus existe.

**Explication ligne par ligne**
- `tache_active() { ... }` : définition de la fonction.
- `"$1"` : premier argument passé à la fonction (le PID).
- `kill -0 PID` : n'envoie aucun signal réel, vérifie seulement l'existence du processus.
  - Code de retour `0` : le processus existe.
  - Code de retour différent de `0` : il n'existe pas (ou n'est pas accessible).
- `2>/dev/null` : redirige les messages d'erreur vers `/dev/null` (poubelle) pour ne rien afficher.

**Valeur de retour** : le code de retour de `kill -0`, directement exploitable dans un `if`.

**Utilisation** : `if tache_active "$pid"; then ...`

---

### 6.2 `verifier_terminees`

```bash
verifier_terminees() {
    for pid in $LANCEES; do
        if ! tache_active "$pid" && [[ " $NOTIFIEES " != *" $pid "* ]]; then
            echo ""
            echo ">>> La tâche PID $pid est terminée."
            printf "Votre choix : "
            NOTIFIEES="$NOTIFIEES $pid"
        fi
    done
}
```

**Rôle** : signaler automatiquement qu'une tâche lancée pendant la session est terminée (Partie D du sujet). Le message n'est affiché qu'une seule fois par tâche.

**Explication**
- `for pid in $LANCEES; do ... done` : boucle sur chaque PID de la liste.
- `! tache_active "$pid"` : le `!` inverse le résultat : condition vraie si le processus n'existe plus.
- `&&` : opérateur ET ; la condition suivante n'est évaluée que si la première est vraie.
- `[[ " $NOTIFIEES " != *" $pid "* ]]` : vrai si le PID **n'est pas déjà** dans `NOTIFIEES`.
  - Les espaces autour des valeurs évitent de confondre `12` avec `123`.
  - `*...*` : motif joker (n'importe quels caractères avant et après).
  - `!=` : différent de.
- `echo ""` : saute une ligne pour ne pas coller le message à la saisie en cours.
- `printf "Votre choix : "` : réaffiche l'invite après le message.
- `NOTIFIEES="$NOTIFIEES $pid"` : ajoute le PID à la liste des tâches déjà signalées.

---

### 6.3 `lancer_tache` (choix 1)

```bash
lancer_tache() {
    read -p "Nom de la tâche : " nom
    if [ -z "$nom" ]; then
        echo "Erreur : le nom de la tâche est vide."
        return 1
    fi
    echo "Tâche '$nom' lancée au premier plan (5 secondes)..."
    sleep 5
    echo "Tâche '$nom' terminée."
    echo "$nom | terminée (premier plan) | $(date '+%Y-%m-%d %H:%M:%S')" >> "$HISTORIQUE"
}
```

**Rôle** : exécuter une tâche de test au **premier plan** : le menu est bloqué pendant 5 secondes.

**Explication**
- `read -p "Nom de la tâche : " nom` : affiche l'invite (`-p`) et stocke la saisie dans la variable `nom`.
- `[ -z "$nom" ]` : vrai si la chaîne est vide (`-z` = zero length).
- `return 1` : quitte la fonction avec le code d'erreur `1`.
- `sleep 5` : simule une tâche de 5 secondes (premier plan : le script attend).
- `$(date '+%Y-%m-%d %H:%M:%S')` : substitution de commande, insère la date et l'heure (ex. `2026-11-29 14:30:05`).
- `>> "$HISTORIQUE"` : **ajoute** la ligne à la fin du fichier (sans écraser).

**Remarque** : cette tâche est terminée au moment de son enregistrement. Aucun PID n'est conservé (`$!` n'existe que pour un processus lancé avec `&`).

---

### 6.4 `lancer_arriere_plan` (choix 2)

```bash
lancer_arriere_plan() {
    read -p "Nom de la tâche : " nom
    if [ -z "$nom" ]; then
        echo "Erreur : le nom de la tâche est vide."
        return 1
    fi
    sleep 60 &
    pid=$!
    LANCEES="$LANCEES $pid"
    echo "Tâche '$nom' lancée en arrière-plan, PID = $pid"
    echo "$nom | PID $pid | $(date '+%Y-%m-%d %H:%M:%S')" >> "$HISTORIQUE"
}
```

**Rôle** : lancer une tâche de test de 60 secondes **en arrière-plan** et enregistrer son PID.

**Explication**
- `sleep 60 &` : le `&` lance la commande en arrière-plan ; le script continue immédiatement.
- `pid=$!` : `$!` contient le PID du dernier processus lancé en arrière-plan.
- `LANCEES="$LANCEES $pid"` : ajoute le PID à la liste surveillée par `verifier_terminees`.
- La ligne d'historique contient le motif `| PID <numéro> |`, utilisé ensuite par les autres fonctions pour retrouver les tâches.

---

### 6.5 `afficher_taches` (choix 3)

```bash
afficher_taches() {
    echo "--- Tâches lancées en arrière-plan ---"
    if ! grep -q "| PID " "$HISTORIQUE" 2>/dev/null; then
        echo "Aucune tâche lancée."
        return 1
    fi
    grep "| PID " "$HISTORIQUE" | while read -r ligne; do
        nom=$(echo "$ligne" | cut -d'|' -f1)
        pid=$(echo "$ligne" | cut -d'|' -f2 | awk '{print $2}')
        if tache_active "$pid"; then
            echo "$nom (PID $pid) : EN COURS"
        else
            echo "$nom (PID $pid) : TERMINÉE"
        fi
    done
}
```

**Rôle** : lister toutes les tâches en arrière-plan de l'historique avec leur état (EN COURS ou TERMINÉE).

**Explication**
- `grep -q "| PID " fichier` : cherche le motif en mode silencieux (`-q`) ; seul le code de retour est utilisé.
- `if ! grep -q ...` : si aucune ligne ne correspond (ou si le fichier n'existe pas), message « Aucune tâche lancée ».
- `grep "| PID " "$HISTORIQUE" | while read -r ligne; do ... done` :
  - `grep` sélectionne les lignes de tâches en arrière-plan ;
  - le **tube** `|` envoie ce résultat à la boucle ;
  - `while read -r ligne` lit une ligne à la fois (`-r` : ne pas interpréter les `\`).
- `cut -d'|' -f1` : découpe la ligne avec le séparateur `|` et garde le champ 1 (le nom).
- `cut -d'|' -f2 | awk '{print $2}'` : le champ 2 vaut ` PID 1234 ` ; `awk '{print $2}'` affiche le deuxième mot, soit le numéro.
- `tache_active "$pid"` : détermine l'état à afficher.

---

### 6.6 `etat_tache` (choix 4)

```bash
etat_tache() {
    read -p "PID de la tâche : " pid
    if ! [[ "$pid" =~ ^[0-9]+$ ]]; then
        echo "Erreur : PID invalide (entrez un nombre)."
        return 1
    fi
    if tache_active "$pid"; then
        echo "La tâche $pid est EN COURS :"
        ps -p "$pid" -o pid,stat,etime,cmd
    elif grep -q "| PID $pid |" "$HISTORIQUE" 2>/dev/null; then
        echo "La tâche $pid est déjà TERMINÉE."
    else
        echo "Erreur : aucun processus avec le PID $pid."
        return 1
    fi
}
```

**Rôle** : afficher l'état d'une tâche à partir de son PID.

**Explication**
- `[[ "$pid" =~ ^[0-9]+$ ]]` : test par expression régulière.
  - `=~` : correspond au motif ;
  - `^` début, `$` fin, `[0-9]+` un ou plusieurs chiffres.
  - Vrai uniquement si la saisie ne contient que des chiffres.
- `ps -p "$pid" -o pid,stat,etime,cmd` : affiche le PID, l'état (`stat`), la durée écoulée (`etime`) et la commande.
- `elif` : si le processus n'existe plus mais figure dans l'historique, la tâche est terminée.
- `else` : PID inconnu du script et du système.

**Codes d'état courants (`stat`)** : `S` en sommeil, `R` en cours d'exécution, `T` suspendu, `Z` zombie.

---

### 6.7 `afficher_pid` (choix 5)

```bash
afficher_pid() {
    read -p "Nom de la tâche : " nom
    if [ -z "$nom" ]; then
        echo "Erreur : le nom de la tâche est vide."
        return 1
    fi
    resultat=$(grep "^$nom | PID " "$HISTORIQUE" 2>/dev/null)
    if [ -z "$resultat" ]; then
        echo "Erreur : aucune tâche en arrière-plan nommée '$nom'."
        return 1
    fi
    echo "$resultat" | while read -r ligne; do
        pid=$(echo "$ligne" | cut -d'|' -f2 | awk '{print $2}')
        echo "Tâche '$nom' : PID = $pid"
    done
}
```

**Rôle** : retrouver le ou les PID associés à un nom de tâche.

**Explication**
- `resultat=$(grep "^$nom | PID " ...)` : stocke dans une variable les lignes dont le début (`^`) correspond au nom suivi de `| PID `.
- `[ -z "$resultat" ]` : aucune ligne trouvée, donc le nom est inconnu.
- La boucle `while read` extrait le PID de chaque ligne (plusieurs tâches peuvent porter le même nom).

---

### 6.8 `arreter_tache` (choix 6)

```bash
arreter_tache() {
    read -p "PID de la tâche à arrêter : " pid
    if ! [[ "$pid" =~ ^[0-9]+$ ]]; then
        echo "Erreur : PID invalide (entrez un nombre)."
        return 1
    fi
    if ! grep -q "| PID $pid |" "$HISTORIQUE" 2>/dev/null; then
        echo "Erreur : ce PID n'a pas été lancé par ce script."
        return 1
    fi
    if ! tache_active "$pid"; then
        echo "La tâche $pid est déjà terminée."
        return 1
    fi
    read -p "Confirmer l'arrêt de la tâche $pid ? (o/n) : " reponse
    if [ "$reponse" = "o" ]; then
        kill "$pid"
        sleep 1
        if tache_active "$pid"; then
            echo "La tâche $pid tourne encore."
            return 1
        else
            echo "Tâche $pid arrêtée."
            echo "ARRÊT | arrêt demandé pour le PID $pid | $(date '+%Y-%m-%d %H:%M:%S')" >> "$HISTORIQUE"
        fi
    else
        echo "Arrêt annulé."
    fi
}
```

**Rôle** : arrêter une tâche en toute sécurité, par étapes de contrôle successives.

**Contrôles effectués (dans l'ordre)**
1. Le PID est un nombre.
2. Le PID figure dans l'historique : seules les tâches lancées par le script peuvent être arrêtées (aucun processus système n'est visé).
3. Le processus existe encore.
4. L'utilisateur confirme (`o`).

**Explication**
- `kill "$pid"` : envoie le signal `SIGTERM` (15), demande d'arrêt propre.
- `sleep 1` : laisse le temps au processus de se terminer avant la nouvelle vérification.
- `[ "$reponse" = "o" ]` : comparaison de chaînes (espaces obligatoires autour de `=`).
- La ligne `ARRÊT | ...` ne contient volontairement pas le motif `| PID `, afin de ne pas être confondue avec une tâche dans le choix 3.

---

### 6.9 `afficher_historique` (choix 7)

```bash
afficher_historique() {
    echo "--- Historique des tâches ---"
    if [ ! -s "$HISTORIQUE" ]; then
        echo "Historique vide."
        return 1
    fi
    cat "$HISTORIQUE"
}
```

**Rôle** : afficher le contenu du fichier `historique.txt`.

**Explication**
- `[ -s fichier ]` : vrai si le fichier existe **et** n'est pas vide ; `!` inverse la condition.
- `cat fichier` : affiche le contenu du fichier.

---

### 6.10 `afficher_menu`

```bash
afficher_menu() {
    echo ""
    echo "===== GESTIONNAIRE DE TÂCHES ====="
    echo "1. Lancer une tâche de test"
    ...
    echo "8. Quitter"
    echo "=================================="
}
```

**Rôle** : afficher le menu. Isolé dans une fonction, il peut être rappelé à plusieurs endroits du programme principal sans duplication de code.

---

## 7. Programme principal

```bash
choix=0
afficher_menu
printf "Votre choix : "
while [ "$choix" != "8" ]; do
    verifier_terminees
    if read -t 1 choix; then
        case $choix in
            1) lancer_tache ;;
            2) lancer_arriere_plan ;;
            3) afficher_taches ;;
            4) etat_tache ;;
            5) afficher_pid ;;
            6) arreter_tache ;;
            7) afficher_historique ;;
            8) echo "Au revoir !" ;;
            *) echo "Choix incorrect, entrez un nombre de 1 à 8." ;;
        esac
        if [ "$choix" != "8" ]; then
            afficher_menu
            printf "Votre choix : "
        fi
    else
        choix=""
    fi
done
```

**Explication**
- `choix=0` : valeur initiale quelconque (différente de `8`) pour entrer dans la boucle.
- `while [ "$choix" != "8" ]; do ... done` : répète tant que l'utilisateur n'a pas choisi Quitter.
- `verifier_terminees` : appelée à chaque tour (toutes les secondes), ce qui permet la notification automatique sans action de l'utilisateur.
- `read -t 1 choix` : attend une saisie pendant 1 seconde au maximum.
  - Saisie effectuée : code de retour `0`, le `case` s'exécute.
  - Délai dépassé : code de retour supérieur à `128`, le bloc `else` remet `choix` à vide.
- `case $choix in ... esac` : sélection multiple. Chaque motif se termine par `)` et chaque bloc par `;;`. Le motif `*)` capte tout choix non prévu (choix incorrect).
- Le menu et l'invite sont réaffichés **uniquement après une action**, pour éviter la répétition de « Votre choix : » à chaque seconde.

---

## 8. Gestion des erreurs

| Situation (Partie E) | Traitement | Fonction |
|---|---|---|
| Choix de menu incorrect | Cas `*)` du `case` | programme principal |
| Nom de tâche vide | Test `[ -z "$nom" ]` | `lancer_tache`, `lancer_arriere_plan`, `afficher_pid` |
| Processus recherché inexistant | `grep` sans résultat ou `kill -0` en échec | `afficher_pid`, `etat_tache` |
| PID invalide | Expression régulière `^[0-9]+$` | `etat_tache`, `arreter_tache` |
| Tâche déjà terminée | `tache_active` renvoie un échec | `etat_tache`, `arreter_tache` |
| Arrêt d'un processus inexistant | PID absent de l'historique ou processus disparu | `arreter_tache` |

### Codes de retour
- `return 0` (ou fin normale) : succès.
- `return 1` : erreur.
- `$?` contient le code de retour de la dernière commande. Un `if` teste directement ce code.

---

## 9. Format du fichier historique.txt

Une ligne par événement :

```
rapport | PID 4821 | 2026-11-29 14:30:05          <- tâche en arrière-plan
test | terminée (premier plan) | 2026-11-29 14:31:10   <- tâche au premier plan
ARRÊT | arrêt demandé pour le PID 4821 | 2026-11-29 14:32:00
```

Chaque ligne contient : le nom, le PID (ou l'état) et la date et l'heure. Le séparateur est le caractère `|`.

Ce fichier est généré à l'exécution et exclu de GitHub via `.gitignore`.

---

## 10. Guide de la syntaxe Bash utilisée

### Variables et arguments

| Syntaxe | Signification |
|---|---|
| `VAR="valeur"` | Affectation (sans espace autour de `=`) |
| `$VAR` ou `"$VAR"` | Lecture de la variable (guillemets recommandés) |
| `$1`, `$2` | Premier, deuxième argument d'une fonction ou d'un script |
| `$!` | PID du dernier processus lancé en arrière-plan |
| `$?` | Code de retour de la dernière commande |
| `$(commande)` | Substitution : remplace l'expression par le résultat de la commande |

### Saisie et affichage

| Commande | Rôle |
|---|---|
| `read variable` | Lit la saisie clavier |
| `read -p "texte" variable` | Affiche une invite puis lit |
| `read -t 1 variable` | Attend au plus 1 seconde |
| `read -r` | Ne traite pas les `\` comme caractères d'échappement |
| `echo "texte"` | Affiche une ligne |
| `printf "texte"` | Affiche sans saut de ligne final |

### Tests

| Test | Vrai si |
|---|---|
| `[ -z "$x" ]` | la chaîne est vide |
| `[ -s fichier ]` | le fichier existe et n'est pas vide |
| `[ "$a" = "$b" ]` | les chaînes sont égales |
| `[ "$a" != "$b" ]` | les chaînes sont différentes |
| `[[ "$x" =~ ^[0-9]+$ ]]` | `x` correspond à l'expression régulière |
| `[[ "$x" == *motif* ]]` | `x` contient le motif |
| `! condition` | inverse la condition |
| `A && B` | `B` s'exécute seulement si `A` réussit |

Note : `[ ]` est le test classique ; `[[ ]]` est la version Bash, plus puissante (expressions régulières, motifs).

### Structures de contrôle

```bash
if condition; then ... elif condition; then ... else ... fi
while condition; do ... done
for variable in liste; do ... done
case valeur in motif) commandes ;; *) défaut ;; esac
nom_fonction() { ... }
```

### Redirections et tubes

| Syntaxe | Effet |
|---|---|
| `>` | Écrit dans un fichier (écrase) |
| `>>` | Ajoute à la fin du fichier |
| `2>/dev/null` | Supprime les messages d'erreur |
| `cmd1 \| cmd2` | Envoie la sortie de `cmd1` à `cmd2` (tube) |

### Processus

| Commande | Rôle |
|---|---|
| `commande &` | Lance en arrière-plan |
| `kill PID` | Demande l'arrêt (SIGTERM) |
| `kill -0 PID` | Teste l'existence sans envoyer de signal |
| `ps -p PID -o pid,stat,etime,cmd` | Affiche des informations sur un processus |
| `sleep N` | Attend N secondes |
| `jobs`, `bg`, `fg` | Gestion des tâches du terminal (Partie A) |
| `Ctrl+Z` | Suspend le processus au premier plan |

### Commandes de traitement de texte

| Commande | Rôle |
|---|---|
| `grep motif fichier` | Affiche les lignes contenant le motif |
| `grep -q` | Mode silencieux (code de retour uniquement) |
| `cut -d'\|' -f2` | Découpe selon un séparateur et garde le champ 2 |
| `awk '{print $2}'` | Affiche le deuxième mot de chaque ligne |
| `date '+%Y-%m-%d %H:%M:%S'` | Date et heure formatées |

### Droits d'exécution
`chmod +x fichier` donne le droit d'exécution (`x` minuscule). Le `X` majuscule n'a pas le même effet.

---

## 11. Scénario de test

| Étape | Action | Résultat attendu |
|---|---|---|
| 1 | Saisir `9` | « Choix incorrect… » |
| 2 | Choix `2`, nom vide | « Erreur : le nom de la tâche est vide. » |
| 3 | Choix `2`, nom `rapport` | PID affiché |
| 4 | Choix `3` | `rapport (PID …) : EN COURS` |
| 5 | Choix `4` avec ce PID | Détails via `ps` |
| 6 | Choix `4` avec `abc` | « PID invalide » |
| 7 | Choix `5`, nom `rapport` | PID affiché |
| 8 | Choix `6`, ce PID, réponse `n` | « Arrêt annulé. » |
| 9 | Choix `6`, ce PID, réponse `o` | « Tâche … arrêtée. » puis message de fin automatique |
| 10 | Choix `6` avec `99999` | « ce PID n'a pas été lancé par ce script » |
| 11 | Choix `7` | Contenu de l'historique |
| 12 | Choix `2`, attendre 60 s sans rien faire | Message « tâche terminée » affiché automatiquement |
| 13 | Choix `8` | « Au revoir ! » et fin du script |

---

## 12. Limites connues

- Les tâches de test sont des commandes `sleep` simulant un travail réel.
- Les tâches du choix 1 (premier plan) n'ont pas de PID enregistré : elles figurent uniquement dans l'historique (choix 7).
- La notification automatique ne concerne que les tâches lancées pendant la session en cours.
- Avec `read -t 1`, une saisie en cours au moment où le délai expire peut être perdue.
- Au redémarrage de l'environnement, les anciens PID de l'historique n'existent plus et apparaissent comme terminés.

---

## 13. Équipe

| Nom | Rôle |
|---|---|
| ... | ... |
| ... | ... |

Encadrante : Mme Jlassi Hager
