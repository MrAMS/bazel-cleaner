#!/bin/bash

# ==============================================================================
# Bazel Cache Cleaner
# 
# A utility to identify and clean up "Zombie" Bazel caches (caches pointing to
# non-existent workspaces) and visualize disk usage.
#
# License: MIT
# ==============================================================================

# Configuration
BAZEL_CACHE_ROOT="$HOME/.cache/bazel/_bazel_$USER"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Arrays to store data
declare -a zombie_hashes
declare -a zombie_paths
declare -a zombie_sizes
total_zombie_size_kb=0

# Header
echo -e "${BLUE}======================================================${NC}"
echo -e "${BLUE}            Bazel Cache Analyzer & Cleaner            ${NC}"
echo -e "${BLUE}======================================================${NC}"
echo -e "Scanning cache root: ${YELLOW}$BAZEL_CACHE_ROOT${NC}"

if [ ! -d "$BAZEL_CACHE_ROOT" ]; then
    echo -e "${RED}Error: Bazel cache directory not found.${NC}"
    exit 1
fi

echo -e "\n${GREEN}[ ACTIVE PROJECTS ]${NC} (Source code exists)"
printf "%-10s %-34s %s\n" "SIZE" "HASH" "WORKSPACE PATH"
echo "--------------------------------------------------------------------------------"

# Main Loop
for hash_dir in "$BAZEL_CACHE_ROOT"/*/; do
    dir_name=$(basename "$hash_dir")
    
    # Skip the global 'cache' (repository cache) and 'install' directories
    if [[ "$dir_name" == "cache" ]] || [[ "$dir_name" == "install" ]]; then
        continue
    fi

    marker_file="${hash_dir}DO_NOT_BUILD_HERE"
    
    # Check if it's a valid workspace cache
    if [ -f "$marker_file" ]; then
        workspace_path=$(cat "$marker_file")
        
        # Calculate size (human readable for display, KB for math)
        size_human=$(du -sh "$hash_dir" 2>/dev/null | cut -f1)
        size_kb=$(du -sk "$hash_dir" 2>/dev/null | cut -f1)

        if [ -d "$workspace_path" ]; then
            # Valid (Active) Cache
            printf "%-10s %-34s %s\n" "$size_human" "$dir_name" "$workspace_path"
        else
            # Zombie Cache
            zombie_hashes+=("$dir_name")
            zombie_paths+=("$workspace_path")
            zombie_sizes+=("$size_human")
            total_zombie_size_kb=$((total_zombie_size_kb + size_kb))
        fi
    fi
done

# Zombie Report
echo -e "\n${RED}[ ZOMBIE CACHES ]${NC} (Source code deleted/moved)"
if [ ${#zombie_hashes[@]} -eq 0 ]; then
    echo "No zombie caches found. Your system is clean!"
    exit 0
else
    printf "%-10s %-34s %s\n" "SIZE" "HASH" "MISSING PATH"
    echo "--------------------------------------------------------------------------------"
    for i in "${!zombie_hashes[@]}"; do
        printf "${RED}%-10s${NC} %-34s %s\n" "${zombie_sizes[$i]}" "${zombie_hashes[$i]}" "${zombie_paths[$i]}"
    done
fi

# Summary & Confirmation
total_zombie_gb=$(echo "scale=2; $total_zombie_size_kb / 1024 / 1024" | bc)
echo -e "\n--------------------------------------------------------------------------------"
echo -e "Found ${RED}${#zombie_hashes[@]}${NC} zombie caches occupying approx ${RED}${total_zombie_gb} GB${NC}."
echo -e "These caches correspond to projects that no longer exist at their original path."

read -p "Do you want to delete these zombie caches? [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "\nCleaning up..."
    for i in "${!zombie_hashes[@]}"; do
        target_dir="$BAZEL_CACHE_ROOT/${zombie_hashes[$i]}"
        echo -n "Deleting ${zombie_hashes[$i]}... "
        sudo rm -rf "$target_dir"
        echo "Done."
    done
    echo -e "\n${GREEN}Cleanup complete! Reclaimed ${total_zombie_gb} GB.${NC}"
else
    echo -e "\nOperation cancelled."
fi
