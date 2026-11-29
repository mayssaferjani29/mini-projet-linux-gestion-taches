#!/bin/bash

# ===== Variables =====
HISTORIQUE="historique.txt"
LANCEES=""      # PID des tâches lancées pendant cette session
NOTIFIEES=""    # PID dont la fin a déjà été signalée

# ===== Fonctions utilitaires =====

# Retourne 0 si le processus existe, 1 sinon
tache_active() {
    kill -0 "$1" 2>/dev/null
}

# Signale les tâches de cette session qui viennent de se terminer
verifier_terminees() {
    for pid in $LANCEES; do
        if ! tache_active "$pid" && [[ " $NOTIFIEES " != *" $pid "* ]]; then
            echo ">>> La tâche PID $pid est terminée."
            NOTIFIEES="$NOTIFIEES $pid"
        fi
    done
}

# ===== Fonctionnalités du menu =====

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

lancer_arriere_plan() {
    read -p "Nom de la tâche : " nom
    if [ -z "$nom" ]; then
        echo "Erreur : le nom de la tâche est vide."
        return 1
    fi
    sleep 30 &
    pid=$!
    LANCEES="$LANCEES $pid"
    echo "Tâche '$nom' lancée en arrière-plan, PID = $pid"
    echo "$nom | PID $pid | $(date '+%Y-%m-%d %H:%M:%S')" >> "$HISTORIQUE"
}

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

afficher_historique() {
    echo "--- Historique des tâches ---"
    if [ ! -s "$HISTORIQUE" ]; then
        echo "Historique vide."
        return 1
    fi
    cat "$HISTORIQUE"
}

afficher_menu() {
    echo ""
    echo "===== GESTIONNAIRE DE TÂCHES ====="
    echo "1. Lancer une tâche de test"
    echo "2. Lancer une tâche en arrière-plan"
    echo "3. Afficher les tâches lancées par le script"
    echo "4. Consulter l'état d'une tâche"
    echo "5. Afficher le PID d'une tâche"
    echo "6. Demander l'arrêt d'une tâche"
    echo "7. Afficher l'historique des tâches"
    echo "8. Quitter"
    echo "=================================="
}

# ===== Programme principal =====
# ===== Programme principal =====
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
