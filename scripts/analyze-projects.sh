#!/usr/bin/env bash

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
GRAY='\033[0;37m'
NC='\033[0m' # No Color

# Répertoire de base et répertoires sources à analyser
BASE_DIR="${PROJECTS_BASE_DIR:-$HOME/gr}"
SOURCE_DIRS=("github" "gitlab" "bitbucket" "bitbucket_oloodi" "cloud-source")

# Fonction pour obtenir la dernière activité Git
get_last_activity() {
    local project_dir="$1"
    if [ -d "$project_dir/.git" ]; then
        cd "$project_dir" 2>/dev/null || return
        # Dernière date de commit
        last_commit=$(git log -1 --format="%ci" 2>/dev/null | cut -d' ' -f1)
        # Dernière date de modification des fichiers trackés
        if command -v gstat >/dev/null 2>&1; then
            # GNU stat (via brew install coreutils)
            last_modified=$(git ls-files -z | xargs -0 gstat -c %Y 2>/dev/null | sort -nr | head -1)
        else
            # BSD stat (macOS par défaut)
            last_modified=$(git ls-files -z | xargs -0 stat -f %m 2>/dev/null | sort -nr | head -1)
        fi
        
        if [ -n "$last_modified" ]; then
            if command -v gdate >/dev/null 2>&1; then
                # GNU date (via brew install coreutils)
                last_modified_date=$(gdate -d "@$last_modified" +%Y-%m-%d 2>/dev/null)
            else
                # BSD date (macOS par défaut)
                last_modified_date=$(date -r "$last_modified" +%Y-%m-%d 2>/dev/null)
            fi
        fi
        
        cd - >/dev/null 2>&1
        
        # Retourner la date la plus récente
        if [ -n "$last_commit" ] && [ -n "$last_modified_date" ]; then
            if [[ "$last_commit" > "$last_modified_date" ]]; then
                echo "$last_commit"
            else
                echo "$last_modified_date"
            fi
        elif [ -n "$last_commit" ]; then
            echo "$last_commit"
        elif [ -n "$last_modified_date" ]; then
            echo "$last_modified_date"
        else
            echo "inconnue"
        fi
    else
        echo "non-git"
    fi
}

# Fonction pour obtenir le statut Git
get_git_status() {
    local project_dir="$1"
    if [ -d "$project_dir/.git" ]; then
        cd "$project_dir" 2>/dev/null || return
        
        # Vérifier s'il y a des modifications non commitées
        if ! git diff-index --quiet HEAD -- 2>/dev/null; then
            echo "modifié"
        else
            echo "propre"
        fi
        
        cd - >/dev/null 2>&1
    else
        echo "non-git"
    fi
}

# Fonction pour obtenir la branche courante
get_current_branch() {
    local project_dir="$1"
    if [ -d "$project_dir/.git" ]; then
        cd "$project_dir" 2>/dev/null || return
        branch=$(git branch --show-current 2>/dev/null)
        cd - >/dev/null 2>&1
        echo "${branch:-inconnue}"
    else
        echo "non-git"
    fi
}

# Fonction pour détecter si un dossier contient des sous-projets Git
has_git_subdirectories() {
    local dir="$1"
    find "$dir" -maxdepth 2 -name ".git" -type d 2>/dev/null | head -1 | grep -q ".git"
}

# Fonction pour analyser les sous-projets d'un dossier organisationnel
# Affiche le tableau des sous-projets sur stdout et renvoie ses statistiques
# via les variables globales ORG_COUNT / ORG_OLD / ORG_MODIFIED (et non via
# stdout, qui est déjà utilisé par l'affichage).
analyze_organizational_dir() {
    local org_dir="$1"
    local indent="$2"

    echo -e "${indent}${CYAN}[+] Sous-projets dans $(basename "$org_dir"):${NC}"
    
    local sub_count=0
    local sub_old=0
    local sub_modified=0
    
    # Date limite pour considérer un projet comme "ancien" (6 mois)
    if command -v gdate >/dev/null 2>&1; then
        local six_months_ago=$(gdate -d "6 months ago" +%Y-%m-%d)
    else
        local six_months_ago=$(date -v-6m +%Y-%m-%d)
    fi
    
    for sub_project in "$org_dir"/*; do
        if [ -d "$sub_project" ] && [ -d "$sub_project/.git" ]; then
            sub_count=$((sub_count + 1))
            sub_name=$(basename "$sub_project")
            
            # Calculer la taille
            size_mb=$(du -sm "$sub_project" 2>/dev/null | cut -f1)
            size_mb=${size_mb:-0}

            if [ "$size_mb" -gt 1024 ]; then
                size_color="$RED"
            elif [ "$size_mb" -gt 100 ]; then
                size_color="$YELLOW"
            else
                size_color="$GREEN"
            fi
            
            # Obtenir les informations Git
            last_activity=$(get_last_activity "$sub_project")
            git_status=$(get_git_status "$sub_project")
            current_branch=$(get_current_branch "$sub_project")
            
            # Colorier selon l'activité
            if [[ "$last_activity" != "inconnue" && "$last_activity" != "non-git" && "$last_activity" < "$six_months_ago" ]]; then
                activity_color="$GRAY"
                sub_old=$((sub_old + 1))
            else
                activity_color="$GREEN"
            fi
            
            # Colorier selon le statut
            if [ "$git_status" = "modifié" ]; then
                status_color="$YELLOW"
                sub_modified=$((sub_modified + 1))
            else
                status_color="$GREEN"
            fi
            
            # Afficher la ligne du sous-projet avec indentation
            printf "${indent}  ${size_color}[%4sM]${NC} %-45s ${activity_color}%s${NC} | ${status_color}%s${NC} | ${CYAN}%s${NC}\n" \
                "$size_mb" "$sub_name" "$last_activity" "$git_status" "$current_branch"
        fi
    done
    
    echo -e "${indent}  ${GRAY}→ $sub_count sous-projets, $sub_old anciens, $sub_modified modifiés${NC}"

    # Retourner les stats via des globales : stdout sert déjà à l'affichage.
    ORG_COUNT=$sub_count
    ORG_OLD=$sub_old
    ORG_MODIFIED=$sub_modified
}

# Fonction pour analyser un répertoire source
analyze_source_dir() {
    local source_dir="$1"
    
    if [ ! -d "$source_dir" ]; then
        echo -e "${RED}Répertoire $source_dir non trouvé${NC}"
        return
    fi
    
    echo -e "\n${BLUE}=== Analyse de $source_dir ===${NC}"
    echo -e "${GRAY}Format: [Taille] Nom - Dernière activité | Statut | Branche${NC}"
    echo ""
    
    # Variables pour les statistiques
    local total_size=0
    local project_count=0
    local old_projects=0
    local modified_projects=0
    
    # Date limite pour considérer un projet comme "ancien" (6 mois)
    if command -v gdate >/dev/null 2>&1; then
        # GNU date (via brew install coreutils)
        local six_months_ago=$(gdate -d "6 months ago" +%Y-%m-%d)
    else
        # BSD date (macOS par défaut) - calculer 6 mois en arrière
        local six_months_ago=$(date -v-6m +%Y-%m-%d)
    fi
    
    # Parcourir tous les sous-dossiers
    for project_path in "$source_dir"/*; do
        if [ -d "$project_path" ]; then
            project_name=$(basename "$project_path")
            project_count=$((project_count + 1))
            
            # Calculer la taille
            size_mb=$(du -sm "$project_path" 2>/dev/null | cut -f1)
            size_mb=${size_mb:-0}
            total_size=$((total_size + size_mb))
            
            if [ "$size_mb" -gt 1024 ]; then
                size_display="${size_mb}M"
                size_color="$RED"
            elif [ "$size_mb" -gt 100 ]; then
                size_display="${size_mb}M"
                size_color="$YELLOW"
            else
                size_display="${size_mb}M"
                size_color="$GREEN"
            fi
            
            # Vérifier s'il s'agit d'un projet Git ou d'un dossier organisationnel
            if [ -d "$project_path/.git" ]; then
                # C'est un projet Git normal
                last_activity=$(get_last_activity "$project_path")
                git_status=$(get_git_status "$project_path")
                current_branch=$(get_current_branch "$project_path")
                
                # Colorier selon l'activité
                if [[ "$last_activity" != "inconnue" && "$last_activity" != "non-git" && "$last_activity" < "$six_months_ago" ]]; then
                    activity_color="$GRAY"
                    old_projects=$((old_projects + 1))
                else
                    activity_color="$GREEN"
                fi
                
                # Colorier selon le statut
                if [ "$git_status" = "modifié" ]; then
                    status_color="$YELLOW"
                    modified_projects=$((modified_projects + 1))
                elif [ "$git_status" = "propre" ]; then
                    status_color="$GREEN"
                else
                    status_color="$GRAY"
                fi
                
                # Afficher la ligne du projet
                printf "${size_color}[%4s]${NC} %-50s ${activity_color}%s${NC} | ${status_color}%s${NC} | ${CYAN}%s${NC}\n" \
                    "$size_display" "$project_name" "$last_activity" "$git_status" "$current_branch"
                    
            elif has_git_subdirectories "$project_path"; then
                # C'est un dossier organisationnel contenant des projets Git
                printf "${size_color}[%4s]${NC} %-50s ${BLUE}%s${NC} | ${BLUE}%s${NC} | ${BLUE}%s${NC}\n" \
                    "$size_display" "$project_name" "dossier-org" "multiple" "multiple"
                
                # Analyser les sous-projets : appel direct (pas de $(...)), sinon
                # l'affichage serait capturé au lieu d'être imprimé.
                analyze_organizational_dir "$project_path" "  "
                sub_count=$ORG_COUNT
                sub_old=$ORG_OLD
                sub_modified=$ORG_MODIFIED
                
                # Ajouter aux statistiques globales
                old_projects=$((old_projects + sub_old))
                modified_projects=$((modified_projects + sub_modified))
                
            else
                # Dossier sans Git
                printf "${size_color}[%4s]${NC} %-50s ${GRAY}%s${NC} | ${GRAY}%s${NC} | ${GRAY}%s${NC}\n" \
                    "$size_display" "$project_name" "non-git" "non-git" "non-git"
            fi
        fi
    done
    
    # Statistiques du répertoire
    total_size_gb=$(echo "scale=1; $total_size/1024" | bc -l 2>/dev/null || echo "$((total_size/1024))")
    
    echo ""
    echo -e "${BLUE}Statistiques pour $source_dir:${NC}"
    echo -e "  📁 Projets total: $project_count"
    echo -e "  💾 Taille totale: ${total_size}M (${total_size_gb}G)"
    echo -e "  ⏰ Projets anciens (>6 mois): ${old_projects}"
    echo -e "  ✏️  Projets avec modifications: ${modified_projects}"
    echo -e "  🧹 Projets candidats au nettoyage: ${old_projects}"
}

# Fonction pour afficher le résumé global
show_global_summary() {
    echo -e "\n${BLUE}=== RÉSUMÉ GLOBAL ===${NC}"
    
    local total_projects=0
    local total_size=0
    local total_old=0
    
    for source_dir in "${SOURCE_DIRS[@]}"; do
        if [ -d "$source_dir" ]; then
            local dir_projects=$(find "$source_dir" -maxdepth 1 -type d | wc -l)
            dir_projects=$((dir_projects - 1)) # Exclure le répertoire lui-même
            
            local dir_size=$(du -sm "$source_dir" 2>/dev/null | cut -f1)
            
            local dir_old=0
            if command -v gdate >/dev/null 2>&1; then
                # GNU date (via brew install coreutils)
                local six_months_ago=$(gdate -d "6 months ago" +%Y-%m-%d)
            else
                # BSD date (macOS par défaut)
                local six_months_ago=$(date -v-6m +%Y-%m-%d)
            fi
            
            for project_path in "$source_dir"/*; do
                if [ -d "$project_path" ]; then
                    last_activity=$(get_last_activity "$project_path")
                    if [[ "$last_activity" != "inconnue" && "$last_activity" != "non-git" && "$last_activity" < "$six_months_ago" ]]; then
                        dir_old=$((dir_old + 1))
                    fi
                fi
            done
            
            total_projects=$((total_projects + dir_projects))
            total_size=$((total_size + dir_size))
            total_old=$((total_old + dir_old))
            
            echo -e "  ${CYAN}$source_dir${NC}: $dir_projects projets, ${dir_size}M, $dir_old anciens"
        fi
    done
    
    local total_size_gb=$(echo "scale=1; $total_size/1024" | bc -l 2>/dev/null || echo "$((total_size/1024))")
    
    echo ""
    echo -e "${YELLOW}TOTAL:${NC}"
    echo -e "  📁 ${total_projects} projets"
    echo -e "  💾 ${total_size}M (${total_size_gb}G)"
    echo -e "  🧹 ${total_old} projets candidats au nettoyage"
    
    echo ""
    echo -e "${BLUE}💡 CONSEILS:${NC}"
    echo -e "  ${GRAY}• Projets en gris = dernière activité > 6 mois${NC}"
    echo -e "  ${YELLOW}• Projets jaunes = modifications non commitées${NC}"
    echo -e "  ${RED}• Taille rouge = > 1GB${NC}, ${YELLOW}jaune = > 100MB${NC}"
    echo -e "  ${BLUE}• [+] = dossier organisationnel avec sous-projets${NC}"
    echo ""
    echo -e "Pour supprimer un projet: ${GREEN}rm -rf chemin/vers/projet${NC}"
    echo -e "Pour archiver: ${GREEN}tar -czf projet.tar.gz chemin/vers/projet && rm -rf chemin/vers/projet${NC}"
}

# Fonction pour lister seulement les projets anciens
list_old_projects() {
    echo -e "${BLUE}=== PROJETS CANDIDATS AU NETTOYAGE (> 6 mois) ===${NC}"
    echo ""
    
    if command -v gdate >/dev/null 2>&1; then
        # GNU date (via brew install coreutils)
        local six_months_ago=$(gdate -d "6 months ago" +%Y-%m-%d)
    else
        # BSD date (macOS par défaut)
        local six_months_ago=$(date -v-6m +%Y-%m-%d)
    fi
    local total_old_size=0
    
    for source_dir in "${SOURCE_DIRS[@]}"; do
        if [ -d "$source_dir" ]; then
            local found_old=false
            
            for project_path in "$source_dir"/*; do
                if [ -d "$project_path" ]; then
                    project_name=$(basename "$project_path")
                    
                    if [ -d "$project_path/.git" ]; then
                        # Projet Git normal
                        last_activity=$(get_last_activity "$project_path")
                        
                        if [[ "$last_activity" != "inconnue" && "$last_activity" != "non-git" && "$last_activity" < "$six_months_ago" ]]; then
                            if [ "$found_old" = false ]; then
                                echo -e "\n${CYAN}$source_dir:${NC}"
                                found_old=true
                            fi
                            
                            size_mb=$(du -sm "$project_path" 2>/dev/null | cut -f1)
                            total_old_size=$((total_old_size + size_mb))
                            git_status=$(get_git_status "$project_path")
                            
                            if [ "$git_status" = "modifié" ]; then
                                status_indicator="${YELLOW}[!]${NC}"
                            else
                                status_indicator="${GREEN}[✓]${NC}"
                            fi
                            
                            printf "  $status_indicator ${GRAY}[%4sM] %-40s %s${NC}\n" "$size_mb" "$project_name" "$last_activity"
                        fi
                        
                    elif has_git_subdirectories "$project_path"; then
                        # Dossier organisationnel - analyser les sous-projets
                        local org_has_old=false
                        
                        for sub_project in "$project_path"/*; do
                            if [ -d "$sub_project" ] && [ -d "$sub_project/.git" ]; then
                                last_activity=$(get_last_activity "$sub_project")
                                
                                if [[ "$last_activity" != "inconnue" && "$last_activity" != "non-git" && "$last_activity" < "$six_months_ago" ]]; then
                                    if [ "$found_old" = false ]; then
                                        echo -e "\n${CYAN}$source_dir:${NC}"
                                        found_old=true
                                    fi
                                    if [ "$org_has_old" = false ]; then
                                        echo -e "  ${BLUE}[+] $project_name/${NC}"
                                        org_has_old=true
                                    fi
                                    
                                    sub_name=$(basename "$sub_project")
                                    size_mb=$(du -sm "$sub_project" 2>/dev/null | cut -f1)
                                    total_old_size=$((total_old_size + size_mb))
                                    git_status=$(get_git_status "$sub_project")
                                    
                                    if [ "$git_status" = "modifié" ]; then
                                        status_indicator="${YELLOW}[!]${NC}"
                                    else
                                        status_indicator="${GREEN}[✓]${NC}"
                                    fi
                                    
                                    printf "    $status_indicator ${GRAY}[%4sM] %-35s %s${NC}\n" "$size_mb" "$sub_name" "$last_activity"
                                fi
                            fi
                        done
                    fi
                fi
            done
        fi
    done
    
    local total_old_gb=$(echo "scale=1; $total_old_size/1024" | bc -l 2>/dev/null || echo "$((total_old_size/1024))")
    echo ""
    echo -e "${YELLOW}Espace libérable potentiel: ${total_old_size}M (${total_old_gb}G)${NC}"
    echo -e "${GRAY}[!] = modifications non commitées${NC}"
    echo -e "${BLUE}[+] = dossier organisationnel${NC}"
}

# Fonction d'aide
show_help() {
    echo -e "${BLUE}Analyseur de projets Git${NC}"
    echo "Usage: $0 [OPTIONS] [SOURCE_DIR]"
    echo ""
    echo "Options:"
    echo "  -a, --all       Analyse tous les répertoires sources (défaut)"
    echo "  -o, --old       Liste seulement les projets anciens (> 6 mois)"
    echo "  -s, --summary   Affiche seulement le résumé global"
    echo "  -h, --help      Affiche cette aide"
    echo ""
    echo "SOURCE_DIR peut être: ${SOURCE_DIRS[*]}"
    echo ""
    echo "Exemples:"
    echo "  $0                 # Analyse complète"
    echo "  $0 github          # Analyse seulement github"
    echo "  $0 -o              # Liste les projets anciens"
    echo ""
}

# Point d'entrée principal
main() {
    case "${1:-}" in
        -h|--help)
            show_help
            return 0
            ;;
    esac

    if [ ! -d "$BASE_DIR" ]; then
        echo -e "${RED}Répertoire de base introuvable: $BASE_DIR${NC}" >&2
        exit 1
    fi
    cd "$BASE_DIR" || exit 1

    case "${1:-}" in
        -o|--old)
            list_old_projects
            ;;
        -s|--summary)
            show_global_summary
            ;;
        -a|--all|"")
            # Analyse complète
            for source_dir in "${SOURCE_DIRS[@]}"; do
                analyze_source_dir "$source_dir"
            done
            show_global_summary
            ;;
        *)
            # Vérifier si c'est un répertoire source spécifique
            if [[ " ${SOURCE_DIRS[*]} " == *" $1 "* ]]; then
                analyze_source_dir "$1"
            else
                echo -e "${RED}Option ou répertoire inconnu: $1${NC}"
                show_help
                exit 1
            fi
            ;;
    esac
}

main "$@"
